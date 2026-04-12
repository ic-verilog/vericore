/*
 * File: verim_lsu_stage.v
 * Purpose: Load/Store Unit (LSU) Stage with load formatting and store BE.
 *          Added support for Atomic Instructions (A extension).
 * Note: Only Instruction Pipe 0 (i0) is allowed to perform load/store operations.
 *       Instruction Pipe 1 (i1) bypasses this module.
 */

`include "verim_riscv_defines.v"

module verim_lsu_stage (
  input  wire              clk,
  input  wire              rst_n,
  
  input  wire              stall,
  input  wire              flush,
  
  // Pipeline input (Instruction 0)
  input  wire [`XLEN-1:0]  ex1_in_pc_0,
  input  wire [31:0]       ex1_in_inst_0,
  input  wire [`XLEN-1:0]  ex1_in_mem_addr_0,
  input  wire [`XLEN-1:0]  ex1_in_store_data_0,
  input  wire [`XLEN-1:0]  ex1_in_alu_result_0,
  input  wire [`XLEN-1:0]  ex1_in_rs1_data_0,
  input  wire [4:0]        ex1_in_rd_addr_0,
  input  wire              ex1_in_reg_wen_0,
  input  wire              ex1_in_is_load_0,
  input  wire              ex1_in_is_store_0,
  input  wire              ex1_in_is_ebreak_0,
  input  wire              ex1_in_is_csr_0,
  input  wire              ex1_in_is_mret_0,
  input  wire              ex1_in_is_dret_0,
  input  wire              ex1_in_is_ecall_0,
  input  wire              ex1_in_is_amo_0,
  input  wire              ex1_in_is_m_ext_0,
  input  wire [4:0]        ex1_in_amo_op_0,
  input  wire              ex1_in_valid_0,

  // D-Cache / Memory Interface
  output wire              dmem_req_valid,
  output wire              dmem_req_we,
  output wire [7:0]        dmem_req_be,
  output wire [`XLEN-1:0]  dmem_req_addr,
  output wire [`XLEN-1:0]  dmem_req_wdata,
  input  wire [`XLEN-1:0]  dmem_rdata,
  input  wire              dmem_rvalid,
  
  // Pipeline output (Instruction 0)
  output reg  [`XLEN-1:0]  lsu_out_pc_0,
  output reg  [31:0]       lsu_out_inst_0,
  output reg  [`XLEN-1:0]  lsu_out_lsu_data_0,
  output reg  [`XLEN-1:0]  lsu_out_alu_result_0,
  output reg  [`XLEN-1:0]  lsu_out_rs1_data_0,
  output reg  [4:0]        lsu_out_rd_addr_0,
  output reg               lsu_out_reg_wen_0,
  output reg               lsu_out_is_load_0,
  output reg               lsu_out_is_csr_0,
  output reg               lsu_out_is_mret_0,
  output reg               lsu_out_is_dret_0,
  output reg               lsu_out_is_ecall_0,
  output reg               lsu_out_is_m_ext_0,
  output reg               lsu_out_valid_0,
  output reg               lsu_out_is_ebreak_0,
  
  output wire              lsu_stall
);

  // LSU Stall Logic for external accesses
  wire addr_in_dccm = (ex1_in_mem_addr_0 >= `DCCM_BASE) && (ex1_in_mem_addr_0 < (`DCCM_BASE + `DCCM_SIZE));
  wire is_external_access = ex1_in_valid_0 && (ex1_in_is_load_0 || ex1_in_is_store_0) && !addr_in_dccm;
  
  reg lsu_stall_pending;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      lsu_stall_pending <= 1'b0;
    end else if (is_external_access && !dmem_rvalid) begin
      lsu_stall_pending <= 1'b1;
    end else if (dmem_rvalid) begin
      lsu_stall_pending <= 1'b0;
    end
  end
  
  assign lsu_stall = (is_external_access || lsu_stall_pending) && !dmem_rvalid;

  // Reservation Set Logic (One address for entire core)
  reg [`XLEN-1:0] reservation_addr;
  reg             reservation_valid;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      reservation_valid <= 1'b0;
      reservation_addr  <= 64'b0;
    end else if (ex1_in_valid_0 && ex1_in_is_amo_0 && ex1_in_amo_op_0 == `AMO_LR) begin
      reservation_valid <= 1'b1;
      reservation_addr  <= ex1_in_mem_addr_0;
    end else if (ex1_in_valid_0 && ex1_in_is_store_0) begin
      // Any store to the reserved address clears it (Simplified)
      if (ex1_in_mem_addr_0 == reservation_addr) reservation_valid <= 1'b0;
    end else if (ex1_in_valid_0 && ex1_in_is_amo_0 && ex1_in_amo_op_0 == `AMO_SC) begin
      reservation_valid <= 1'b0;
    end
  end

  // AMO State Machine for Multi-cycle RMW
  localparam IDLE      = 2'd0;
  localparam AMO_READ  = 2'd1;
  localparam AMO_WRITE = 2'd2;
  reg [1:0] amo_state;
  reg [`XLEN-1:0] amo_rdata_q;

  wire is_amo_rmw   = ex1_in_valid_0 && ex1_in_is_amo_0 && 
                      (ex1_in_amo_op_0 != `AMO_LR) && (ex1_in_amo_op_0 != `AMO_SC);
  wire is_lr_instr  = ex1_in_valid_0 && ex1_in_is_amo_0 && (ex1_in_amo_op_0 == `AMO_LR);
  wire is_sc_instr  = ex1_in_valid_0 && ex1_in_is_amo_0 && (ex1_in_amo_op_0 == `AMO_SC);
  wire sc_success   = is_sc_instr && reservation_valid && (reservation_addr == ex1_in_mem_addr_0);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      amo_state <= IDLE;
      amo_rdata_q <= 64'b0;
    end else begin
      case (amo_state)
        IDLE: if (is_amo_rmw) begin
          amo_state <= AMO_READ;
`ifdef SIM_PRINT
          $display("Time %t: [LSU] AMO started, entering AMO_READ", $time);
`endif
        end
        AMO_READ: if (dmem_rvalid) begin
          amo_state <= AMO_WRITE;
          amo_rdata_q <= dmem_rdata;
`ifdef SIM_PRINT
          $display("Time %t: [LSU] AMO read done, data=%h, entering AMO_WRITE", $time, dmem_rdata);
`endif
        end
        AMO_WRITE: if (dmem_rvalid) begin
          amo_state <= IDLE;
`ifdef SIM_PRINT
          $display("Time %t: [LSU] AMO write done, completing instruction", $time);
`endif
        end
        default: amo_state <= IDLE;
      endcase
    end
  end

  // AMO Operation Logic
  reg [`XLEN-1:0] amo_res;
  wire is_word = (ex1_in_inst_0[14:12] == 3'b010);
  wire [`XLEN-1:0] amo_op_a = is_word ? {{32{amo_rdata_q[31]}}, amo_rdata_q[31:0]} : amo_rdata_q;
  wire [`XLEN-1:0] amo_op_b = is_word ? {{32{ex1_in_store_data_0[31]}}, ex1_in_store_data_0[31:0]} : ex1_in_store_data_0;

  always @(*) begin
    case (ex1_in_amo_op_0)
      `AMO_SWAP: amo_res = amo_op_b;
      `AMO_ADD:  amo_res = amo_op_a + amo_op_b;
      `AMO_XOR:  amo_res = amo_op_a ^ amo_op_b;
      `AMO_AND:  amo_res = amo_op_a & amo_op_b;
      `AMO_OR:   amo_res = amo_op_a | amo_op_b;
      `AMO_MIN:  amo_res = ($signed(amo_op_a) < $signed(amo_op_b)) ? amo_op_a : amo_op_b;
      `AMO_MAX:  amo_res = ($signed(amo_op_a) > $signed(amo_op_b)) ? amo_op_a : amo_op_b;
      `AMO_MINU: amo_res = (amo_op_a < amo_op_b) ? amo_op_a : amo_op_b;
      `AMO_MAXU: amo_res = (amo_op_a > amo_op_b) ? amo_op_a : amo_op_b;
      default:   amo_res = amo_op_b;
    endcase
  end

  // Store Byte Enable Logic
  reg [7:0] store_be;
  always @(*) begin
    if (is_amo_rmw || is_sc_instr) begin
      store_be = is_word ? (8'h0F << ex1_in_mem_addr_0[2:0]) : 8'hFF;
    end else begin
      case (ex1_in_inst_0[14:12])
        3'b000: store_be = 8'h01 << ex1_in_mem_addr_0[2:0]; // SB
        3'b001: store_be = 8'h03 << ex1_in_mem_addr_0[2:0]; // SH
        3'b010: store_be = 8'h0F << ex1_in_mem_addr_0[2:0]; // SW
        3'b011: store_be = 8'hFF;                          // SD
        default: store_be = 8'h00;
      endcase
    end
  end

  assign dmem_req_valid = (ex1_in_valid_0 & (ex1_in_is_load_0 | ex1_in_is_store_0)) ||
                          (is_lr_instr) || (is_sc_instr && sc_success) ||
                          (amo_state == AMO_READ) || (amo_state == AMO_WRITE);

  assign dmem_req_we    = ex1_in_is_store_0 || (is_sc_instr && sc_success) || (amo_state == AMO_WRITE);
  assign dmem_req_be    = store_be;
  assign dmem_req_addr  = ex1_in_mem_addr_0;
  
  assign dmem_req_wdata = (amo_state == AMO_WRITE) ? (is_word ? {32'b0, amo_res[31:0]} : amo_res) :
                          (is_sc_instr) ? (is_word ? {32'b0, ex1_in_store_data_0[31:0]} : ex1_in_store_data_0) :
                          (ex1_in_store_data_0 << (8 * ex1_in_mem_addr_0[2:0]));

`ifdef SIM_PRINT
  always @(posedge clk) begin
    if (dmem_req_valid)
      $display("Time %t: [LSU_REQ] addr=%h, we=%b, be=%h, wdata=%h", $time, dmem_req_addr, dmem_req_we, dmem_req_be, dmem_req_wdata);
    if (dmem_rvalid)
      $display("Time %t: [LSU_RSP] rdata=%h", $time, dmem_rdata);
  end
`endif

  // Registration of request control signals for response formatting
  reg [2:0] req_funct3_q;
  reg [2:0] req_offset_q;
  reg       req_is_load_q;
  reg       req_is_lr_q;
  reg       req_is_sc_q;
  reg       req_is_amo_q;
  reg       req_is_word_q;
  reg       req_sc_success_q;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      req_funct3_q <= 3'b0;
      req_offset_q <= 3'b0;
      req_is_load_q <= 1'b0;
      req_is_lr_q <= 1'b0;
      req_is_sc_q <= 1'b0;
      req_is_amo_q <= 1'b0;
      req_is_word_q <= 1'b0;
      req_sc_success_q <= 1'b0;
    end else if (!stall) begin
      req_funct3_q <= ex1_in_inst_0[14:12];
      req_offset_q <= ex1_in_mem_addr_0[2:0];
      req_is_load_q <= ex1_in_is_load_0;
      req_is_lr_q <= is_lr_instr;
      req_is_sc_q <= is_sc_instr;
      req_is_amo_q <= ex1_in_is_amo_0;
      req_is_word_q <= is_word;
      req_sc_success_q <= sc_success;
    end
  end

  // Load Data Formatting
  reg [`XLEN-1:0] formatted_load_data;
  wire [2:0] shift_amt = req_offset_q;
  wire [63:0] shifted_data = dmem_rdata >> (8 * shift_amt);

  always @(*) begin
    if (req_is_lr_q) begin
      formatted_load_data = req_is_word_q ? {{32{shifted_data[31]}}, shifted_data[31:0]} : shifted_data;
    end else if (req_is_sc_q) begin
      formatted_load_data = req_sc_success_q ? 64'd0 : 64'd1;
    end else if (req_is_amo_q) begin
      formatted_load_data = req_is_word_q ? {{32{shifted_data[31]}}, shifted_data[31:0]} : shifted_data;
    end else begin
      case (req_funct3_q)
        3'b000: formatted_load_data = {{56{shifted_data[7]}},  shifted_data[7:0]};   // LB
        3'b001: formatted_load_data = {{48{shifted_data[15]}}, shifted_data[15:0]};  // LH
        3'b010: formatted_load_data = {{32{shifted_data[31]}}, shifted_data[31:0]};  // LW
        3'b011: formatted_load_data = shifted_data;                                  // LD
        3'b100: formatted_load_data = {56'b0, shifted_data[7:0]};                    // LBU
        3'b101: formatted_load_data = {48'b0, shifted_data[15:0]};                   // LHU
        3'b110: formatted_load_data = {32'b0, shifted_data[31:0]};                   // LWU
        default: formatted_load_data = shifted_data;
      endcase
    end
  end

  // Pipeline Registers
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n || flush) begin
      lsu_out_pc_0        <= 64'b0;
      lsu_out_inst_0      <= 32'b0;
      lsu_out_lsu_data_0  <= 64'b0;
      lsu_out_alu_result_0 <= 64'b0;
      lsu_out_rs1_data_0   <= 64'b0;
      lsu_out_rd_addr_0 <= 5'b0;
      lsu_out_reg_wen_0 <= 1'b0;
      lsu_out_is_load_0  <= 1'b0;
      lsu_out_is_csr_0   <= 1'b0;
      lsu_out_is_mret_0   <= 1'b0;
      lsu_out_is_dret_0   <= 1'b0;
      lsu_out_is_ecall_0 <= 1'b0;
      lsu_out_is_m_ext_0 <= 1'b0;
      lsu_out_valid_0   <= 1'b0;
      lsu_out_is_ebreak_0 <= 1'b0;
    end else if (!stall) begin
      lsu_out_pc_0        <= ex1_in_pc_0;
      lsu_out_inst_0      <= ex1_in_inst_0;

      lsu_out_lsu_data_0  <= (req_is_load_q || req_is_lr_q || req_is_sc_q || req_is_amo_q) ? formatted_load_data : 64'b0;
      lsu_out_alu_result_0 <= ex1_in_alu_result_0;
      lsu_out_rs1_data_0   <= ex1_in_rs1_data_0;
      lsu_out_rd_addr_0 <= ex1_in_rd_addr_0;
      lsu_out_reg_wen_0 <= ex1_in_reg_wen_0;
      lsu_out_is_load_0  <= ex1_in_is_load_0 || ex1_in_is_amo_0;
      lsu_out_is_csr_0   <= ex1_in_is_csr_0;
      lsu_out_is_mret_0   <= ex1_in_is_mret_0;
      lsu_out_is_dret_0   <= ex1_in_is_dret_0;
      lsu_out_is_ecall_0 <= ex1_in_is_ecall_0;
      lsu_out_is_m_ext_0 <= ex1_in_is_m_ext_0;
      lsu_out_valid_0   <= ex1_in_valid_0;
      lsu_out_is_ebreak_0 <= ex1_in_is_ebreak_0;
    end
  end

endmodule
