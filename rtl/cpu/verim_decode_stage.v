/*
 * File: verim_decode_stage.v
 * Purpose: Pipeline decode stage with improved hazard detection.
 */

`include "verim_riscv_defines.v"

module verim_decode_stage (
  input  wire              clk,
  input  wire              rst_n,
  input  wire              stall,
  input  wire              flush,
  
  // From Aligner
  input  wire [`XLEN-1:0]  if2_in_pc_0,
  input  wire [`XLEN-1:0]  if2_in_pc_1,
  input  wire [31:0]       dec_inst_0,
  input  wire [31:0]       dec_inst_1,
  input  wire              if2_in_valid,
  input  wire              dec_valid_1,
  output wire [1:0]        dec_pop_count,

  // RF Interface
  output wire [4:0]        rf_rs1_addr_0,
  output wire [4:0]        rf_rs2_addr_0,
  output wire [4:0]        rf_rs1_addr_1,
  output wire [4:0]        rf_rs2_addr_1,
  input  wire [`XLEN-1:0]  rf_rs1_data_0,
  input  wire [`XLEN-1:0]  rf_rs2_data_0,
  input  wire [`XLEN-1:0]  rf_rs1_data_1,
  input  wire [`XLEN-1:0]  rf_rs2_data_1,

  // Scoreboard Status
  input  wire [31:0]       scoreboard_busy_mask,
  input  wire [31:0]       load_busy_mask,
  input  wire [31:0]       long_busy_mask,

  // Debug Interface
  input  wire [31:0]       dbg_cmd_addr,
  input  wire [31:0]       dbg_cmd_wrdata,
  input  wire              dbg_cmd_valid,
  input  wire              dbg_cmd_write,
  input  wire [1:0]        dbg_cmd_type,
  input  wire [1:0]        dbg_cmd_size,
  output wire [31:0]       core_dbg_rddata,
  output wire              core_dbg_cmd_done,
  output wire              core_dbg_cmd_fail,

  // To EX1
  output reg  [`XLEN-1:0]  id_out_pc_0,
  output reg  [31:0]       id_out_inst_0,
  output reg  [`XLEN-1:0]  id_out_rs1_data_0,
  output reg  [`XLEN-1:0]  id_out_rs2_data_0,
  output reg  [4:0]        id_out_rd_addr_0,
  output reg  [4:0]        id_out_rs1_addr_0,
  output reg  [4:0]        id_out_rs2_addr_0,
  output reg               id_out_reg_wen_0,
  output reg               id_out_is_alu_0,
  output reg               id_out_is_load_0,
  output reg               id_out_is_store_0,
  output reg               id_out_is_late_alu_0,
  output reg               id_out_op_b_sel_0,
  output reg               id_out_is_ebreak_0,
  output reg               id_out_is_csr_0,
  output reg               id_out_is_mret_0,
  output reg               id_out_is_dret_0,
  output reg               id_out_is_ecall_0,
  output reg               id_out_is_amo_0,
  output reg               id_out_is_vec_0,
  output reg               id_out_is_vset_0,
  output reg               id_out_is_m_ext_0,
  output reg               id_out_is_fence_0,
  output reg  [4:0]        id_out_amo_op_0,
  output reg  [4:0]        id_out_alu_op_0,
  output reg  [`XLEN-1:0]  id_out_imm_0,
  output reg               id_out_valid_0,

  output reg  [`XLEN-1:0]  id_out_pc_1,
  output reg  [31:0]       id_out_inst_1,
  output reg  [`XLEN-1:0]  id_out_rs1_data_1,
  output reg  [`XLEN-1:0]  id_out_rs2_data_1,
  output reg  [4:0]        id_out_rd_addr_1,
  output reg  [4:0]        id_out_rs1_addr_1,
  output reg  [4:0]        id_out_rs2_addr_1,
  output reg               id_out_reg_wen_1,
  output reg               id_out_is_alu_1,
  output reg               id_out_is_load_1,
  output reg               id_out_is_store_1,
  output reg               id_out_is_late_alu_1,
  output reg               id_out_op_b_sel_1,
  output reg               id_out_is_ebreak_1,
  output reg               id_out_is_csr_1,
  output reg               id_out_is_mret_1,
  output reg               id_out_is_dret_1,
  output reg               id_out_is_ecall_1,
  output reg               id_out_is_amo_1,
  output reg               id_out_is_vec_1,
  output reg               id_out_is_vset_1,
  output reg               id_out_is_m_ext_1,
  output reg               id_out_is_fence_1,
  output reg  [4:0]        id_out_amo_op_1,
  output reg  [4:0]        id_out_alu_op_1,
  output reg  [`XLEN-1:0]  id_out_imm_1,
  output reg               id_out_valid_1
);

  wire [4:0] rs1_addr_0, rs2_addr_0, rd_addr_0;
  wire [4:0] rs1_addr_1, rs2_addr_1, rd_addr_1;
  wire reg_wen_0, is_alu_0, is_load_0, is_store_0, is_complex_0, op_b_sel_0, is_ebreak_0, is_csr_0, is_mret_0, is_dret_0, is_ecall_0, is_amo_0, is_vec_0, is_vset_0, is_m_ext_0, is_fence_0;
  wire reg_wen_1, is_alu_1, is_load_1, is_store_1, is_complex_1, op_b_sel_1, is_ebreak_1, is_csr_1, is_mret_1, is_dret_1, is_ecall_1, is_amo_1, is_vec_1, is_vset_1, is_m_ext_1, is_fence_1;
  wire [4:0] alu_op_0, alu_op_1;
  wire [4:0] amo_op_0, amo_op_1;
  wire [`XLEN-1:0] imm_0, imm_1;

  verim_decode_unit u_decode_0 (.clk(clk), .inst(dec_inst_0), .rs1_addr(rs1_addr_0), .rs2_addr(rs2_addr_0), .rd_addr(rd_addr_0), .reg_wen(reg_wen_0), .is_alu(is_alu_0), .is_load(is_load_0), .is_store(is_store_0), .is_complex(is_complex_0), .op_b_sel(op_b_sel_0), .is_ebreak(is_ebreak_0), .is_csr(is_csr_0), .is_mret(is_mret_0), .is_dret(is_dret_0), .is_ecall(is_ecall_0), .is_amo(is_amo_0), .is_vec(is_vec_0), .is_vset(is_vset_0), .is_m_ext(is_m_ext_0), .is_fence(is_fence_0), .amo_op(amo_op_0), .alu_op(alu_op_0), .imm(imm_0));
  verim_decode_unit u_decode_1 (.clk(clk), .inst(dec_inst_1), .rs1_addr(rs1_addr_1), .rs2_addr(rs2_addr_1), .rd_addr(rd_addr_1), .reg_wen(reg_wen_1), .is_alu(is_alu_1), .is_load(is_load_1), .is_store(is_store_1), .is_complex(is_complex_1), .op_b_sel(op_b_sel_1), .is_ebreak(is_ebreak_1), .is_csr(is_csr_1), .is_mret(is_mret_1), .is_dret(is_dret_1), .is_ecall(is_ecall_1), .is_amo(is_amo_1), .is_vec(is_vec_1), .is_vset(is_vset_1), .is_m_ext(is_m_ext_1), .is_fence(is_fence_1), .amo_op(amo_op_1), .alu_op(alu_op_1), .imm(imm_1));

  
  // Late ALU logic: only if it's an ALU/CSR instruction and one of its sources
  // is a Load instruction that hasn't finished yet.
  wire rs1_load_busy_0 = (rs1_addr_0 != 5'd0) && load_busy_mask[rs1_addr_0];
  wire rs2_load_busy_0 = (rs2_addr_0 != 5'd0) && load_busy_mask[rs2_addr_0];
  wire is_late_alu_0 = (is_alu_0 || is_csr_0) && (rs1_load_busy_0 || rs2_load_busy_0);

  // Hazard Detection Logic
  wire rs1_long_busy_0 = (rs1_addr_0 != 5'd0) && long_busy_mask[rs1_addr_0];
  wire rs2_long_busy_0 = (rs2_addr_0 != 5'd0) && long_busy_mask[rs2_addr_0];
  
  // Stall if dependency is on a multi-cycle op (Mul/Div)
  // or if it's a load but we can't use late ALU (consumer is not ALU/CSR)
  wire raw_hazard_0 = rs1_long_busy_0 || rs2_long_busy_0 ||
                      ((rs1_load_busy_0 || rs2_load_busy_0) && !(is_alu_0 || is_csr_0));

  // Debug Command Execution
  // Type 0: GPR access, Type 1: CSR access
  wire is_dbg_gpr = dbg_cmd_valid && (dbg_cmd_type == 2'b00);
  wire is_dbg_csr = dbg_cmd_valid && (dbg_cmd_type == 2'b01);

  assign rf_rs1_addr_0 = is_dbg_gpr ? dbg_cmd_addr[4:0] : rs1_addr_0;
  assign rf_rs2_addr_0 = rs2_addr_0;
  assign rf_rs1_addr_1 = rs1_addr_1;
  assign rf_rs2_addr_1 = rs2_addr_1;

  assign core_dbg_rddata = is_dbg_gpr ? rf_rs1_data_0[31:0] : 
                           is_dbg_csr ? 32'hdeadbeef : 32'b0; // CSR read logic would be more complex
  assign core_dbg_cmd_done = dbg_cmd_valid;
  assign core_dbg_cmd_fail = 1'b0;

  // Modify can_issue to block everything except debug commands if in debug mode
  // (Simplified: TOP handles this by fetch_stall)

  wire rs1_long_busy_1 = (rs1_addr_1 != 5'd0) && (long_busy_mask[rs1_addr_1] || (is_m_ext_0 && rd_addr_0 == rs1_addr_1));
  wire rs2_long_busy_1 = (rs2_addr_1 != 5'd0) && (long_busy_mask[rs2_addr_1] || (is_m_ext_0 && rd_addr_0 == rs2_addr_1));

  wire internal_raw = (reg_wen_0 && rd_addr_0 != 5'd0 && (rd_addr_0 == rs1_addr_1 || rd_addr_0 == rs2_addr_1 || (reg_wen_1 && rd_addr_0 == rd_addr_1)));
  // Lane 1 stalls if:
  // - It depends on a long-latency Lane 0 or in-flight instruction (Mul/Div)
  // - It depends on a Load/AMO but can't use late ALU.
  wire rs1_load_busy_1 = (rs1_addr_1 != 5'd0) && (load_busy_mask[rs1_addr_1] || (is_load_0 && rd_addr_0 == rs1_addr_1));
  wire rs2_load_busy_1 = (rs2_addr_1 != 5'd0) && (load_busy_mask[rs2_addr_1] || (is_load_0 && rd_addr_0 == rs2_addr_1));
  wire is_late_alu_1 = (is_alu_1 || is_csr_1) && (rs1_load_busy_1 || rs2_load_busy_1);

  wire raw_hazard_1 = rs1_long_busy_1 || rs2_long_busy_1 ||
                      (internal_raw && (is_load_0 || is_amo_0) && !(is_alu_1 || is_csr_1)) ||
                      ((rs1_load_busy_1 || rs2_load_busy_1) && !(is_alu_1 || is_csr_1));

  wire can_issue_0 = if2_in_valid && !raw_hazard_0;
  wire can_issue_1 = can_issue_0 && dec_valid_1 && !raw_hazard_1 && !is_complex_1 && !is_complex_0 && !(internal_raw );

  assign dec_pop_count = (stall) ? 2'd0 : (can_issue_1 ? 2'd2 : (can_issue_0 ? 2'd1 : 2'd0));

`ifdef SIM_PRINT
  always @(posedge clk) begin
    if (if2_in_valid || dec_pop_count > 0)
      $display("Time %t: [DEC] PC0=%h, can0=%b, haz0=%b, long_mask=%h, is_alu0=%b, is_csr0=%b, rs1_0=%d, rs2_0=%d, PC1=%h, can1=%b, haz1=%b, pop=%d, stall=%b",
               $time, if2_in_pc_0, can_issue_0, raw_hazard_0, long_busy_mask, is_alu_0, is_csr_0, rs1_addr_0, rs2_addr_0, if2_in_pc_1, can_issue_1, raw_hazard_1, dec_pop_count, stall);
  end
`endif

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n || flush) begin
      id_out_pc_0 <= 64'b0; id_out_inst_0 <= 32'b0;
      id_out_rs1_data_0 <= 64'b0; id_out_rs2_data_0 <= 64'b0;
      id_out_rd_addr_0 <= 5'b0; id_out_rs1_addr_0 <= 5'b0; id_out_rs2_addr_0 <= 5'b0; id_out_reg_wen_0 <= 1'b0; id_out_is_alu_0 <= 1'b0; id_out_is_load_0 <= 1'b0; id_out_is_store_0 <= 1'b0;
      id_out_is_late_alu_0 <= 1'b0; id_out_op_b_sel_0 <= 1'b0; id_out_is_ebreak_0 <= 1'b0; 
      id_out_is_csr_0 <= 1'b0; id_out_is_mret_0 <= 1'b0; id_out_is_dret_0 <= 1'b0; id_out_is_ecall_0 <= 1'b0;
      id_out_is_amo_0 <= 1'b0; id_out_is_vec_0 <= 1'b0; id_out_is_vset_0 <= 1'b0; id_out_is_m_ext_0 <= 1'b0; id_out_is_fence_0 <= 1'b0; id_out_amo_op_0 <= 5'b0;
      id_out_alu_op_0 <= 5'b0; id_out_imm_0 <= 64'b0; id_out_valid_0 <= 1'b0;

      id_out_pc_1 <= 64'b0; id_out_inst_1 <= 32'b0;
      id_out_rs1_data_1 <= 64'b0; id_out_rs2_data_1 <= 64'b0;
      id_out_rd_addr_1 <= 5'b0; id_out_rs1_addr_1 <= 5'b0; id_out_rs2_addr_1 <= 5'b0; id_out_reg_wen_1 <= 1'b0; id_out_is_alu_1 <= 1'b0; id_out_is_load_1 <= 1'b0; id_out_is_store_1 <= 1'b0;
      id_out_is_late_alu_1 <= 1'b0; id_out_op_b_sel_1 <= 1'b0; id_out_is_ebreak_1 <= 1'b0; 
      id_out_is_csr_1 <= 1'b0; id_out_is_mret_1 <= 1'b0; id_out_is_dret_1 <= 1'b0; id_out_is_ecall_1 <= 1'b0;
      id_out_is_amo_1 <= 1'b0; id_out_is_vec_1 <= 1'b0; id_out_is_vset_1 <= 1'b0; id_out_is_m_ext_1 <= 1'b0; id_out_is_fence_1 <= 1'b0; id_out_amo_op_1 <= 5'b0;
      id_out_alu_op_1 <= 5'b0; id_out_imm_1 <= 64'b0; id_out_valid_1 <= 1'b0;
    end else if (!stall) begin
      id_out_pc_0 <= if2_in_pc_0; id_out_inst_0 <= dec_inst_0;
      id_out_rs1_data_0 <= rf_rs1_data_0; id_out_rs2_data_0 <= rf_rs2_data_0;
      id_out_rd_addr_0 <= rd_addr_0; id_out_rs1_addr_0 <= rs1_addr_0; id_out_rs2_addr_0 <= rs2_addr_0; id_out_reg_wen_0 <= reg_wen_0;
      id_out_is_alu_0 <= is_alu_0; id_out_is_load_0 <= is_load_0; id_out_is_store_0 <= is_store_0;
      id_out_is_late_alu_0 <= is_late_alu_0; id_out_op_b_sel_0 <= op_b_sel_0; id_out_is_ebreak_0 <= is_ebreak_0;
      id_out_is_csr_0 <= is_csr_0; id_out_is_mret_0 <= is_mret_0; id_out_is_dret_0 <= is_dret_0; id_out_is_ecall_0 <= is_ecall_0;
      id_out_is_amo_0 <= is_amo_0; id_out_is_vec_0 <= is_vec_0; id_out_is_vset_0 <= is_vset_0; id_out_is_m_ext_0 <= is_m_ext_0; id_out_is_fence_0 <= is_fence_0; id_out_amo_op_0 <= amo_op_0;
      id_out_alu_op_0 <= alu_op_0; id_out_imm_0 <= imm_0;
      id_out_valid_0 <= can_issue_0 &   !is_fence_0 ;

      id_out_pc_1 <= if2_in_pc_1; id_out_inst_1 <= dec_inst_1;
      id_out_rs1_data_1 <= rf_rs1_data_1; id_out_rs2_data_1 <= rf_rs2_data_1;
      id_out_rd_addr_1 <= rd_addr_1; id_out_rs1_addr_1 <= rs1_addr_1; id_out_rs2_addr_1 <= rs2_addr_1; id_out_reg_wen_1 <= reg_wen_1;
      id_out_is_alu_1 <= is_alu_1; id_out_is_load_1 <= is_load_1; id_out_is_store_1 <= is_store_1;
      id_out_is_late_alu_1 <= is_late_alu_1; id_out_op_b_sel_1 <= op_b_sel_1; id_out_is_ebreak_1 <= is_ebreak_1;
      id_out_is_csr_1 <= is_csr_1; id_out_is_mret_1 <= is_mret_1; id_out_is_dret_1 <= is_dret_1; id_out_is_ecall_1 <= is_ecall_1;
      id_out_is_amo_1 <= is_amo_1; id_out_is_vec_1 <= is_vec_1; id_out_is_vset_1 <= is_vset_1; id_out_is_m_ext_1 <= is_m_ext_1; id_out_is_fence_1 <= is_fence_1; id_out_amo_op_1 <= amo_op_1;
      id_out_alu_op_1 <= alu_op_1; id_out_imm_1 <= imm_1;
      id_out_valid_1 <= can_issue_1  &  !is_fence_1;
    end
  end

endmodule
