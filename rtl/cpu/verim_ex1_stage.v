// -----------------------------------------------------------------------------
// Purpose: Pipeline execution stage 1 with strictly prioritized forwarding.
//          Bypasses from EX2(E1), EX3(E2), EX4(E3), LSU(E4), and WB(E5).
// -----------------------------------------------------------------------------

`include "verim_riscv_defines.v"

module verim_ex1_stage (
  input  wire              clk,
  input  wire              rst_n,
  input  wire              stall,
  input  wire              flush,
  
  // Pipeline input
  input  wire [`XLEN-1:0]  id_in_pc_0,
  input  wire [31:0]       id_in_inst_0,
  input  wire [4:0]        id_in_rs1_addr_0,
  input  wire [4:0]        id_in_rs2_addr_0,
  input  wire [`XLEN-1:0]  id_in_rs1_data_0,
  input  wire [`XLEN-1:0]  id_in_rs2_data_0,
  input  wire [4:0]        id_in_rd_addr_0,
  input  wire              id_in_reg_wen_0,
  input  wire              id_in_is_load_0,
  input  wire              id_in_is_store_0,
  input  wire              id_in_is_late_alu_0,
  input  wire              id_in_op_b_sel_0,
  input  wire              id_in_is_ebreak_0,
  input  wire              id_in_is_csr_0,
  input  wire              id_in_is_mret_0,
  input  wire              id_in_is_dret_0,
  input  wire              id_in_is_ecall_0,
  input  wire              id_in_is_amo_0,
  input  wire              id_in_is_m_ext_0,
  input  wire [4:0]        id_in_amo_op_0,
  input  wire [4:0]        id_in_alu_op_0,
  input  wire [`XLEN-1:0]  id_in_imm_0,
  input  wire              id_in_valid_0,

  input  wire [`XLEN-1:0]  id_in_pc_1,
  input  wire [31:0]       id_in_inst_1,
  input  wire [4:0]        id_in_rs1_addr_1,
  input  wire [4:0]        id_in_rs2_addr_1,
  input  wire [`XLEN-1:0]  id_in_rs1_data_1,
  input  wire [`XLEN-1:0]  id_in_rs2_data_1,
  input  wire [4:0]        id_in_rd_addr_1,
  input  wire              id_in_reg_wen_1,
  input  wire              id_in_is_load_1,
  input  wire              id_in_is_store_1,
  input  wire              id_in_is_late_alu_1,
  input  wire              id_in_op_b_sel_1,
  input  wire              id_in_is_ebreak_1,
  input  wire              id_in_is_csr_1,
  input  wire              id_in_is_mret_1,
  input  wire              id_in_is_dret_1,
  input  wire              id_in_is_ecall_1,
  input  wire              id_in_is_amo_1,
  input  wire              id_in_is_m_ext_1,
  input  wire [4:0]        id_in_amo_op_1,
  input  wire [4:0]        id_in_alu_op_1,
  input  wire [`XLEN-1:0]  id_in_imm_1,
  input  wire              id_in_valid_1,

  // Bypass Sources (E1-E5)
  // E1: EX1 Output registers (Instruction from last cycle)
  input  wire [4:0]        i0_e1_rd,   input  wire [`XLEN-1:0] i0_e1_data,  input  wire i0_e1_wen,
  input  wire [4:0]        i1_e1_rd,   input  wire [`XLEN-1:0] i1_e1_data,  input  wire i1_e1_wen,
  // E2: EX2 Output registers
  input  wire [4:0]        i0_e2_rd,   input  wire [`XLEN-1:0] i0_e2_data,  input  wire i0_e2_wen,
  input  wire [4:0]        i1_e2_rd,   input  wire [`XLEN-1:0] i1_e2_data,  input  wire i1_e2_wen,
  // E3: EX3 Output registers
  input  wire [4:0]        i0_e3_rd,   input  wire [`XLEN-1:0] i0_e3_data,  input  wire i0_e3_wen,
  input  wire [4:0]        i1_e3_rd,   input  wire [`XLEN-1:0] i1_e3_data,  input  wire i1_e3_wen,
  // E4: EX4 Output registers
  input  wire [4:0]        i0_e4_rd,   input  wire [`XLEN-1:0] i0_e4_data,  input  wire i0_e4_wen,
  input  wire [4:0]        i1_e4_rd,   input  wire [`XLEN-1:0] i1_e4_data,  input  wire i1_e4_wen,
  // E5: LSU Output registers
  input  wire [4:0]        i0_e5_rd,   input  wire [`XLEN-1:0] i0_e5_data,  input  wire i0_e5_wen,
  input  wire [4:0]        i1_e5_rd,   input  wire [`XLEN-1:0] i1_e5_data,  input  wire i1_e5_wen,
  
  // Pipeline output
  output reg  [`XLEN-1:0]  ex1_out_pc_0,
  output reg  [31:0]       ex1_out_inst_0,
  output reg  [`XLEN-1:0]  ex1_out_alu_result_0,
  output reg  [`XLEN-1:0]  ex1_out_rs2_data_0,
  output reg  [4:0]        ex1_out_rd_addr_0,
  output reg               ex1_out_reg_wen_0,
  output reg               ex1_out_is_load_0,
  output reg               ex1_out_is_store_0,
  output reg               ex1_out_is_late_alu_0,
  output reg               ex1_out_op_b_sel_0,
  output reg               ex1_out_is_ebreak_0,
  output reg               ex1_out_is_csr_0,
  output reg               ex1_out_is_mret_0,
  output reg               ex1_out_is_dret_0,
  output reg               ex1_out_is_ecall_0,
  output reg               ex1_out_is_amo_0,
  output reg               ex1_out_is_m_ext_0,
  output reg  [4:0]        ex1_out_amo_op_0,
  output reg  [4:0]        ex1_out_alu_op_0,
  output reg  [`XLEN-1:0]  ex1_out_imm_0,
  output reg  [4:0]        ex1_out_rs1_addr_0,
  output reg  [4:0]        ex1_out_rs2_addr_0,
  output reg  [`XLEN-1:0]  ex1_out_rs1_data_0,
  output reg               ex1_out_valid_0,

  output reg  [`XLEN-1:0]  ex1_out_pc_1,
  output reg  [31:0]       ex1_out_inst_1,
  output reg  [`XLEN-1:0]  ex1_out_alu_result_1,
  output reg  [`XLEN-1:0]  ex1_out_rs2_data_1,
  output reg  [4:0]        ex1_out_rd_addr_1,
  output reg               ex1_out_reg_wen_1,
  output reg               ex1_out_is_load_1,
  output reg               ex1_out_is_store_1,
  output reg               ex1_out_is_late_alu_1,
  output reg               ex1_out_op_b_sel_1,
  output reg               ex1_out_is_ebreak_1,
  output reg               ex1_out_is_csr_1,
  output reg               ex1_out_is_mret_1,
  output reg               ex1_out_is_dret_1,
  output reg               ex1_out_is_ecall_1,
  output reg               ex1_out_is_amo_1,
  output reg               ex1_out_is_m_ext_1,
  output reg  [4:0]        ex1_out_amo_op_1,
  output reg  [4:0]        ex1_out_alu_op_1,
  output reg  [`XLEN-1:0]  ex1_out_imm_1,
  output reg  [4:0]        ex1_out_rs1_addr_1,
  output reg  [4:0]        ex1_out_rs2_addr_1,
  output reg  [`XLEN-1:0]  ex1_out_rs1_data_1,
  output reg               ex1_out_valid_1,

  // Branch/Jump resolution
  output wire              ex1_out_branch_taken,
  output wire [`XLEN-1:0]  ex1_out_branch_target,

  // CSR Interface (Combinational outputs to CSR module)
  output wire [11:0]       csr_addr_i0,
  output wire [`XLEN-1:0]  csr_rs1_data_i0,
  output wire [2:0]        csr_op_i0,
  output wire              csr_ren_i0,
  output wire              csr_wen_i0,
  input  wire [`XLEN-1:0]  csr_rdata_i0
);

  wire [4:0] rs1_addr_0 = id_in_inst_0[19:15];
  wire [4:0] rs2_addr_0 = id_in_inst_0[24:20];
  wire [4:0] rs1_addr_1 = id_in_inst_1[19:15];
  wire [4:0] rs2_addr_1 = id_in_inst_1[24:20];

  // --- Priority Selection Macro/Logic ---
  // Using prioritized casez as requested: I0_E1 > I0_E2 > I0_E3 > I0_E4 > I0_E5 > I1_E1 > I1_E2 > I1_E3 > I1_E4 > I1_E5 > RF

  function [`XLEN-1:0] fwd_mux (
    input [4:0] rs_addr,
    input [`XLEN-1:0] rf_data,
    input [4:0] i0e1_r, input [`XLEN-1:0] i0e1_d, input i0e1_w,
    input [4:0] i0e2_r, input [`XLEN-1:0] i0e2_d, input i0e2_w,
    input [4:0] i0e3_r, input [`XLEN-1:0] i0e3_d, input i0e3_w,
    input [4:0] i0e4_r, input [`XLEN-1:0] i0e4_d, input i0e4_w,
    input [4:0] i0e5_r, input [`XLEN-1:0] i0e5_d, input i0e5_w,
    input [4:0] i1e1_r, input [`XLEN-1:0] i1e1_d, input i1e1_w,
    input [4:0] i1e2_r, input [`XLEN-1:0] i1e2_d, input i1e2_w,
    input [4:0] i1e3_r, input [`XLEN-1:0] i1e3_d, input i1e3_w,
    input [4:0] i1e4_r, input [`XLEN-1:0] i1e4_d, input i1e4_w,
    input [4:0] i1e5_r, input [`XLEN-1:0] i1e5_d, input i1e5_w
  );
    begin
      if      (i0e1_w && i0e1_r != 0 && i0e1_r == rs_addr) fwd_mux = i0e1_d;
      else if (i1e1_w && i1e1_r != 0 && i1e1_r == rs_addr) fwd_mux = i1e1_d;
      else if (i0e2_w && i0e2_r != 0 && i0e2_r == rs_addr) fwd_mux = i0e2_d;
      else if (i1e2_w && i1e2_r != 0 && i1e2_r == rs_addr) fwd_mux = i1e2_d;
      else if (i0e3_w && i0e3_r != 0 && i0e3_r == rs_addr) fwd_mux = i0e3_d;
      else if (i1e3_w && i1e3_r != 0 && i1e3_r == rs_addr) fwd_mux = i1e3_d;
      else if (i0e4_w && i0e4_r != 0 && i0e4_r == rs_addr) fwd_mux = i0e4_d;
      else if (i1e4_w && i1e4_r != 0 && i1e4_r == rs_addr) fwd_mux = i1e4_d;
      else if (i0e5_w && i0e5_r != 0 && i0e5_r == rs_addr) fwd_mux = i0e5_d;
      else if (i1e5_w && i1e5_r != 0 && i1e5_r == rs_addr) fwd_mux = i1e5_d;
      else                                                 fwd_mux = rf_data;
    end
  endfunction

  // ALU Operations
  wire [`XLEN-1:0] res0, res1;
  wire cmp_eq0, cmp_lt0, cmp_ltu0;
  wire cmp_eq1, cmp_lt1, cmp_ltu1;

  wire [`XLEN-1:0] fwd_rs1_0 = fwd_mux(id_in_rs1_addr_0, id_in_rs1_data_0, i0_e1_rd, i0_e1_data, i0_e1_wen, i0_e2_rd, i0_e2_data, i0_e2_wen, i0_e3_rd, i0_e3_data, i0_e3_wen, i0_e4_rd, i0_e4_data, i0_e4_wen, i0_e5_rd, i0_e5_data, i0_e5_wen, i1_e1_rd, i1_e1_data, i1_e1_wen, i1_e2_rd, i1_e2_data, i1_e2_wen, i1_e3_rd, i1_e3_data, i1_e3_wen, i1_e4_rd, i1_e4_data, i1_e4_wen, i1_e5_rd, i1_e5_data, i1_e5_wen);
  wire [`XLEN-1:0] fwd_rs2_0 = fwd_mux(id_in_rs2_addr_0, id_in_rs2_data_0, i0_e1_rd, i0_e1_data, i0_e1_wen, i0_e2_rd, i0_e2_data, i0_e2_wen, i0_e3_rd, i0_e3_data, i0_e3_wen, i0_e4_rd, i0_e4_data, i0_e4_wen, i0_e5_rd, i0_e5_data, i0_e5_wen, i1_e1_rd, i1_e1_data, i1_e1_wen, i1_e2_rd, i1_e2_data, i1_e2_wen, i1_e3_rd, i1_e3_data, i1_e3_wen, i1_e4_rd, i1_e4_data, i1_e4_wen, i1_e5_rd, i1_e5_data, i1_e5_wen);

  // CSR Combinational Logic
  assign csr_addr_i0     = id_in_inst_0[31:20];
  assign csr_rs1_data_i0 = id_in_inst_0[14] ? {59'b0, id_in_inst_0[19:15]} : fwd_rs1_0; // zimm for CSRxI, else rs1
  assign csr_op_i0       = id_in_inst_0[14:12];
  assign csr_ren_i0       = id_in_valid_0 && id_in_is_csr_0;
  // According to RISC-V spec, CSRRS/RC with rs1=x0 does not write.
  wire csr_wen_instr_0 = id_in_is_csr_0 && !((id_in_inst_0[14:12] == 3'b010 || id_in_inst_0[14:12] == 3'b011) && id_in_inst_0[19:15] == 5'd0);
  assign csr_wen_i0       = id_in_valid_0 && csr_wen_instr_0;

  wire [`XLEN-1:0] res0_with_csr = id_in_is_csr_0 ? csr_rdata_i0 : res0;

  wire [`XLEN-1:0] fwd_rs1_1_pre = fwd_mux(id_in_rs1_addr_1, id_in_rs1_data_1, i0_e1_rd, i0_e1_data, i0_e1_wen, i0_e2_rd, i0_e2_data, i0_e2_wen, i0_e3_rd, i0_e3_data, i0_e3_wen, i0_e4_rd, i0_e4_data, i0_e4_wen, i0_e5_rd, i0_e5_data, i0_e5_wen, i1_e1_rd, i1_e1_data, i1_e1_wen, i1_e2_rd, i1_e2_data, i1_e2_wen, i1_e3_rd, i1_e3_data, i1_e3_wen, i1_e4_rd, i1_e4_data, i1_e4_wen, i1_e5_rd, i1_e5_data, i1_e5_wen);
  wire [`XLEN-1:0] fwd_rs2_1_pre = fwd_mux(id_in_rs2_addr_1, id_in_rs2_data_1, i0_e1_rd, i0_e1_data, i0_e1_wen, i0_e2_rd, i0_e2_data, i0_e2_wen, i0_e3_rd, i0_e3_data, i0_e3_wen, i0_e4_rd, i0_e4_data, i0_e4_wen, i0_e5_rd, i0_e5_data, i0_e5_wen, i1_e1_rd, i1_e1_data, i1_e1_wen, i1_e2_rd, i1_e2_data, i1_e2_wen, i1_e3_rd, i1_e3_data, i1_e3_wen, i1_e4_rd, i1_e4_data, i1_e4_wen, i1_e5_rd, i1_e5_data, i1_e5_wen);

// wire [`XLEN-1:0] fwd_rs1_1 = (id_in_rs1_addr_1 != 5'd0 && id_in_rs1_addr_1 == id_in_rd_addr_0 && id_in_reg_wen_0 && id_in_valid_0 && !id_in_is_load_0 && !id_in_is_amo_0) ? res0_with_csr : fwd_rs1_1_pre;
//  wire [`XLEN-1:0] fwd_rs2_1 = (id_in_rs2_addr_1 != 5'd0 && id_in_rs2_addr_1 == id_in_rd_addr_0 && id_in_reg_wen_0 && id_in_valid_0 && !id_in_is_load_0 && !id_in_is_amo_0) ? res0_with_csr : fwd_rs2_1_pre;
  wire [`XLEN-1:0] fwd_rs1_1 = fwd_rs1_1_pre;
  wire [`XLEN-1:0] fwd_rs2_1 = fwd_rs2_1_pre;

  wire [`XLEN-1:0] opa0 = (id_in_inst_0[6:0] == 7'h17 || id_in_inst_0[6:0] == 7'h6f || id_in_inst_0[6:0] == 7'h67) ? id_in_pc_0 :
                          (id_in_inst_0[6:0] == 7'h37) ? 64'b0 : fwd_rs1_0;
  wire [`XLEN-1:0] opb0 = (id_in_inst_0[6:0] == 7'h6f || id_in_inst_0[6:0] == 7'h67) ? ((id_in_inst_0[1:0] == 2'b11) ? 64'd4 : 64'd2) :
                          (id_in_inst_0[6:0] == 7'h13 || id_in_inst_0[6:0] == 7'h1b || id_in_inst_0[6:0] == 7'h37 || id_in_inst_0[6:0] == 7'h17 || id_in_is_load_0 || id_in_is_store_0) ? id_in_imm_0 : fwd_rs2_0;

  
  verim_alu_64bit u_alu_0 (
    .alu_op(id_in_alu_op_0), .op_a(opa0), .op_b(opb0), .result(res0),
    .cmp_eq(cmp_eq0), .cmp_lt(cmp_lt0), .cmp_ltu(cmp_ltu0)
  );

  wire [`XLEN-1:0] opa1 = (id_in_inst_1[6:0] == 7'h17 || id_in_inst_1[6:0] == 7'h6f || id_in_inst_1[6:0] == 7'h67) ? id_in_pc_1 :
                          (id_in_inst_1[6:0] == 7'h37) ? 64'b0 : fwd_rs1_1;
  wire [`XLEN-1:0] opb1 = (id_in_inst_1[6:0] == 7'h6f || id_in_inst_1[6:0] == 7'h67) ? ((id_in_inst_1[1:0] == 2'b11) ? 64'd4 : 64'd2) :
                          (id_in_inst_1[6:0] == 7'h13 || id_in_inst_1[6:0] == 7'h1b || id_in_inst_1[6:0] == 7'h37 || id_in_inst_1[6:0] == 7'h17 || id_in_is_load_1 || id_in_is_store_1) ? id_in_imm_1 : fwd_rs2_1;
  
  verim_alu_64bit u_alu_1 (
    .alu_op(id_in_alu_op_1), .op_a(opa1), .op_b(opb1), .result(res1),
    .cmp_eq(cmp_eq1), .cmp_lt(cmp_lt1), .cmp_ltu(cmp_ltu1)
  );

  // --- Branch/Jump Resolution ---
  wire is_branch0 = (id_in_inst_0[6:0] == 7'h63);
  wire is_jal0    = (id_in_inst_0[6:0] == 7'h6f);
  wire is_jalr0   = (id_in_inst_0[6:0] == 7'h67);
  
  reg br_cond0;
  always @(*) begin
    case (id_in_inst_0[14:12])
      3'b000: br_cond0 = cmp_eq0;  // BEQ
      3'b001: br_cond0 = !cmp_eq0; // BNE
      3'b100: br_cond0 = cmp_lt0;  // BLT
      3'b101: br_cond0 = !cmp_lt0; // BGE
      3'b110: br_cond0 = cmp_ltu0; // BLTU
      3'b111: br_cond0 = !cmp_ltu0;// BGEU
      default: br_cond0 = 1'b0;
    endcase
  end
  
  wire taken0 = id_in_valid_0 && (is_jal0 || is_jalr0 || (is_branch0 && br_cond0));
  wire [`XLEN-1:0] target0 = is_jalr0 ? (fwd_rs1_0 + id_in_imm_0) & ~64'h1 : (id_in_pc_0 + id_in_imm_0);

  wire is_branch1 = (id_in_inst_1[6:0] == 7'h63);
  wire is_jal1    = (id_in_inst_1[6:0] == 7'h6f);
  wire is_jalr1   = (id_in_inst_1[6:0] == 7'h67);
  
  reg br_cond1;
  always @(*) begin
    case (id_in_inst_1[14:12])
      3'b000: br_cond1 = cmp_eq1;  // BEQ
      3'b001: br_cond1 = !cmp_eq1; // BNE
      3'b100: br_cond1 = cmp_lt1;  // BLT
      3'b101: br_cond1 = !cmp_lt1; // BGE
      3'b110: br_cond1 = cmp_ltu1; // BLTU
      3'b111: br_cond1 = !cmp_ltu1;// BGEU
      default: br_cond1 = 1'b0;
    endcase
  end
  
  wire taken1 = id_in_valid_1 && (is_jal1 || is_jalr1 || (is_branch1 && br_cond1));
  wire [`XLEN-1:0] target1 = is_jalr1 ? (fwd_rs1_1 + id_in_imm_1) & ~64'h1 : (id_in_pc_1 + id_in_imm_1);

  assign ex1_out_branch_taken = taken0 || taken1;
  assign ex1_out_branch_target = taken0 ? target0 : target1;

  // Pipeline registers
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n || flush) begin
      ex1_out_pc_0 <= 64'b0;
      ex1_out_inst_0 <= 32'b0;
      ex1_out_alu_result_0 <= 64'b0;
      ex1_out_rs2_data_0 <= 64'b0;
      ex1_out_rd_addr_0 <= 5'b0;
      ex1_out_reg_wen_0 <= 1'b0;
      ex1_out_is_load_0 <= 1'b0;
      ex1_out_is_store_0 <= 1'b0;
      ex1_out_is_late_alu_0 <= 1'b0;
      ex1_out_op_b_sel_0 <= 1'b0;
      ex1_out_is_ebreak_0 <= 1'b0;
      ex1_out_is_csr_0 <= 1'b0;
      ex1_out_is_mret_0 <= 1'b0;
      ex1_out_is_dret_0 <= 1'b0;
      ex1_out_is_ecall_0 <= 1'b0;
      ex1_out_is_amo_0 <= 1'b0;
      ex1_out_is_m_ext_0 <= 1'b0;
      ex1_out_amo_op_0 <= 5'b0;
      ex1_out_alu_op_0 <= 5'b0;
      ex1_out_imm_0 <= 64'b0;
      ex1_out_rs1_addr_0 <= 5'b0;
      ex1_out_rs2_addr_0 <= 5'b0;
      ex1_out_rs1_data_0 <= 64'b0;
      ex1_out_valid_0 <= 1'b0;
      ex1_out_pc_1 <= 64'b0;
      ex1_out_inst_1 <= 32'b0;
      ex1_out_alu_result_1 <= 64'b0;
      ex1_out_rs2_data_1 <= 64'b0;
      ex1_out_rd_addr_1 <= 5'b0;
      ex1_out_reg_wen_1 <= 1'b0;
      ex1_out_is_load_1 <= 1'b0;
      ex1_out_is_store_1 <= 1'b0;
      ex1_out_is_late_alu_1 <= 1'b0;
      ex1_out_op_b_sel_1 <= 1'b0;
      ex1_out_is_ebreak_1 <= 1'b0;
      ex1_out_is_csr_1 <= 1'b0;
      ex1_out_is_mret_1 <= 1'b0;
      ex1_out_is_dret_1 <= 1'b0;
      ex1_out_is_ecall_1 <= 1'b0;
      ex1_out_is_amo_1 <= 1'b0;
      ex1_out_is_m_ext_1 <= 1'b0;
      ex1_out_amo_op_1 <= 5'b0;
      ex1_out_alu_op_1 <= 5'b0;
      ex1_out_imm_1 <= 64'b0;
      ex1_out_rs1_addr_1 <= 5'b0;
      ex1_out_rs2_addr_1 <= 5'b0;
      ex1_out_rs1_data_1 <= 64'b0;
      ex1_out_valid_1 <= 1'b0;
    end else if (!stall) begin
      ex1_out_pc_0 <= id_in_pc_0; ex1_out_inst_0 <= id_in_inst_0;
      ex1_out_alu_result_0 <= res0_with_csr; ex1_out_rs2_data_0 <= fwd_rs2_0;
      ex1_out_rd_addr_0 <= id_in_rd_addr_0; ex1_out_reg_wen_0 <= id_in_reg_wen_0;
      ex1_out_is_load_0 <= id_in_is_load_0; ex1_out_is_store_0 <= id_in_is_store_0;
      ex1_out_is_late_alu_0 <= id_in_is_late_alu_0; ex1_out_op_b_sel_0 <= id_in_op_b_sel_0; ex1_out_is_ebreak_0 <= id_in_is_ebreak_0;
      ex1_out_is_csr_0 <= id_in_is_csr_0; ex1_out_is_mret_0 <= id_in_is_mret_0; ex1_out_is_dret_0 <= id_in_is_dret_0; ex1_out_is_ecall_0 <= id_in_is_ecall_0;
      ex1_out_is_amo_0 <= id_in_is_amo_0;
      ex1_out_is_m_ext_0 <= id_in_is_m_ext_0;
      ex1_out_amo_op_0 <= id_in_amo_op_0;
      ex1_out_alu_op_0 <= id_in_alu_op_0;
      ex1_out_imm_0 <= id_in_imm_0; 
      ex1_out_rs1_addr_0 <= id_in_rs1_addr_0;
      ex1_out_rs2_addr_0 <= id_in_rs2_addr_0; 
      ex1_out_rs1_data_0 <= fwd_rs1_0;
      ex1_out_valid_0 <= id_in_valid_0;

      ex1_out_pc_1 <= id_in_pc_1; ex1_out_inst_1 <= id_in_inst_1; ex1_out_alu_result_1 <= res1; ex1_out_rs2_data_1 <= fwd_rs2_1;

      ex1_out_rd_addr_1 <= id_in_rd_addr_1; ex1_out_reg_wen_1 <= id_in_reg_wen_1;
      ex1_out_is_load_1 <= id_in_is_load_1; ex1_out_is_store_1 <= id_in_is_store_1;
      ex1_out_is_late_alu_1 <= id_in_is_late_alu_1; ex1_out_op_b_sel_1 <= id_in_op_b_sel_1; ex1_out_is_ebreak_1 <= id_in_is_ebreak_1;
      ex1_out_is_csr_1 <= id_in_is_csr_1; ex1_out_is_mret_1 <= id_in_is_mret_1; ex1_out_is_dret_1 <= id_in_is_dret_1; ex1_out_is_ecall_1 <= id_in_is_ecall_1;
      ex1_out_is_amo_1 <= id_in_is_amo_1;
      ex1_out_is_m_ext_1 <= id_in_is_m_ext_1;
      ex1_out_amo_op_1 <= id_in_amo_op_1;
      ex1_out_alu_op_1 <= id_in_alu_op_1;
      ex1_out_imm_1 <= id_in_imm_1; 
      ex1_out_rs1_addr_1 <= id_in_rs1_addr_1;
      ex1_out_rs2_addr_1 <= id_in_rs2_addr_1; 
      ex1_out_rs1_data_1 <= fwd_rs1_1;
      ex1_out_valid_1 <= id_in_valid_1 && !taken0;
    end

  end
`ifdef SIM_PRINT
  always @(posedge clk) begin
    if (ex1_out_valid_0) begin
      $display("Time %t: [EX1] I0: PC=%h, inst=%h, alu_res=%h, rs2_data=%h, rd=%d, wen=%d, is_load=%d, is_store=%d, late_alu=%d, op_b_sel=%d, ebreak=%d, csr=%d, mret=%d, dret=%d, ecall=%d, amo=%d, amo_op=%h, alu_op=%h, imm=%h, rs1_addr=%d, rs2_addr=%d, rs1_data=%h",
               $time, ex1_out_pc_0, ex1_out_inst_0, ex1_out_alu_result_0, ex1_out_rs2_data_0, ex1_out_rd_addr_0, ex1_out_reg_wen_0, ex1_out_is_load_0, ex1_out_is_store_0, ex1_out_is_late_alu_0, ex1_out_op_b_sel_0, ex1_out_is_ebreak_0, ex1_out_is_csr_0, ex1_out_is_mret_0, ex1_out_is_dret_0, ex1_out_is_ecall_0, ex1_out_is_amo_0, ex1_out_amo_op_0, ex1_out_alu_op_0, ex1_out_imm_0, ex1_out_rs1_addr_0, ex1_out_rs2_addr_0, ex1_out_rs1_data_0);
    end
    if (ex1_out_valid_1) begin
      $display("Time %t: [EX1] I1: PC=%h, inst=%h, alu_res=%h, rs2_data=%h, rd=%d, wen=%d, is_load=%d, is_store=%d, late_alu=%d, op_b_sel=%d, ebreak=%d, csr=%d, mret=%d, dret=%d, ecall=%d, amo=%d, amo_op=%h, alu_op=%h, imm=%h, rs1_addr=%d, rs2_addr=%d, rs1_data=%h",
               $time, ex1_out_pc_1, ex1_out_inst_1, ex1_out_alu_result_1, ex1_out_rs2_data_1, ex1_out_rd_addr_1, ex1_out_reg_wen_1, ex1_out_is_load_1, ex1_out_is_store_1, ex1_out_is_late_alu_1, ex1_out_op_b_sel_1, ex1_out_is_ebreak_1, ex1_out_is_csr_1, ex1_out_is_mret_1, ex1_out_is_dret_1, ex1_out_is_ecall_1, ex1_out_is_amo_1, ex1_out_amo_op_1, ex1_out_alu_op_1, ex1_out_imm_1, ex1_out_rs1_addr_1, ex1_out_rs2_addr_1, ex1_out_rs1_data_1);
    end
  end
`endif

endmodule
