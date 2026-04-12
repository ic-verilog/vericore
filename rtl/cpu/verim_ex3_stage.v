// -----------------------------------------------------------------------------
// Purpose: Pipeline execution stage 3. It acts as a staging register for 
//          ALU results and control signals, maintaining the pipeline depth 
//          required for memory access (DCCM) in the subsequent EX4 stage.
// Author: ic-verilog@qq.com
// -----------------------------------------------------------------------------

`include "verim_riscv_defines.v"

module verim_ex3_stage (
  input  wire              clk,
  input  wire              rst_n,
  input  wire              stall,
  input  wire              flush,
  
  input  wire [`XLEN-1:0]  ex2_in_pc_0,
  input  wire [31:0]       ex2_in_inst_0,
  input  wire [`XLEN-1:0]  ex2_in_alu_result_0,
  input  wire [`XLEN-1:0]  ex2_in_rs2_data_0,
  input  wire [4:0]        ex2_in_rd_addr_0,
  input  wire              ex2_in_reg_wen_0,
  input  wire              ex2_in_is_load_0,
  input  wire              ex2_in_is_store_0,
  input  wire              ex2_in_is_late_alu_0,
  input  wire              ex2_in_op_b_sel_0,
  input  wire              ex2_in_is_ebreak_0,
  input  wire              ex2_in_is_csr_0,
  input  wire              ex2_in_is_mret_0,
  input  wire              ex2_in_is_dret_0,
  input  wire              ex2_in_is_ecall_0,
  input  wire              ex2_in_is_amo_0,
  input  wire              ex2_in_is_m_ext_0,
  input  wire [4:0]        ex2_in_amo_op_0,
  input  wire [4:0]        ex2_in_alu_op_0,
  input  wire [`XLEN-1:0]  ex2_in_imm_0,
  input  wire [4:0]        ex2_in_rs1_addr_0,
  input  wire [4:0]        ex2_in_rs2_addr_0,
  input  wire [`XLEN-1:0]  ex2_in_rs1_data_0,
  input  wire              ex2_in_valid_0,

  input  wire [`XLEN-1:0]  ex2_in_pc_1,
  input  wire [31:0]       ex2_in_inst_1,
  input  wire [`XLEN-1:0]  ex2_in_alu_result_1,
  input  wire [`XLEN-1:0]  ex2_in_rs2_data_1,
  input  wire [4:0]        ex2_in_rd_addr_1,
  input  wire              ex2_in_reg_wen_1,
  input  wire              ex2_in_is_load_1,
  input  wire              ex2_in_is_store_1,
  input  wire              ex2_in_is_late_alu_1,
  input  wire              ex2_in_op_b_sel_1,
  input  wire              ex2_in_is_ebreak_1,
  input  wire              ex2_in_is_csr_1,
  input  wire              ex2_in_is_mret_1,
  input  wire              ex2_in_is_dret_1,
  input  wire              ex2_in_is_ecall_1,
  input  wire              ex2_in_is_amo_1,
  input  wire              ex2_in_is_m_ext_1,
  input  wire [4:0]        ex2_in_amo_op_1,
  input  wire [4:0]        ex2_in_alu_op_1,
  input  wire [`XLEN-1:0]  ex2_in_imm_1,
  input  wire [4:0]        ex2_in_rs1_addr_1,
  input  wire [4:0]        ex2_in_rs2_addr_1,
  input  wire [`XLEN-1:0]  ex2_in_rs1_data_1,
  input  wire              ex2_in_valid_1,

  // LSU data input
  input  wire [`XLEN-1:0]  ex2_in_lsu_data_0,
  input  wire [`XLEN-1:0]  ex2_in_lsu_data_1,
  
  output reg  [`XLEN-1:0]  ex3_out_pc_0,
  output reg  [31:0]       ex3_out_inst_0,
  output reg  [`XLEN-1:0]  ex3_out_alu_result_0,
  output reg  [`XLEN-1:0]  ex3_out_rs2_data_0,
  output reg  [4:0]        ex3_out_rd_addr_0,
  output reg               ex3_out_reg_wen_0,
  output reg               ex3_out_is_load_0,
  output reg               ex3_out_is_store_0,
  output reg               ex3_out_is_late_alu_0,
  output reg               ex3_out_op_b_sel_0,
  output reg               ex3_out_is_ebreak_0,
  output reg               ex3_out_is_csr_0,
  output reg               ex3_out_is_mret_0,
  output reg               ex3_out_is_dret_0,
  output reg               ex3_out_is_ecall_0,
  output reg               ex3_out_is_amo_0,
  output reg               ex3_out_is_m_ext_0,
  output reg  [4:0]        ex3_out_amo_op_0,
  output reg  [4:0]        ex3_out_alu_op_0,
  output reg  [`XLEN-1:0]  ex3_out_imm_0,
  output reg  [4:0]        ex3_out_rs1_addr_0,
  output reg  [4:0]        ex3_out_rs2_addr_0,
  output reg  [`XLEN-1:0]  ex3_out_rs1_data_0,
  output reg               ex3_out_valid_0,

  output reg  [`XLEN-1:0]  ex3_out_pc_1,
  output reg  [31:0]       ex3_out_inst_1,
  output reg  [`XLEN-1:0]  ex3_out_alu_result_1,
  output reg  [`XLEN-1:0]  ex3_out_rs2_data_1,
  output reg  [4:0]        ex3_out_rd_addr_1,
  output reg               ex3_out_reg_wen_1,
  output reg  [`XLEN-1:0]  ex3_out_lsu_data_0,
  output reg  [`XLEN-1:0]  ex3_out_lsu_data_1,
  output reg               ex3_out_is_load_1,
  output reg               ex3_out_is_store_1,
  output reg               ex3_out_is_late_alu_1,
  output reg               ex3_out_op_b_sel_1,
  output reg               ex3_out_is_ebreak_1,
  output reg               ex3_out_is_csr_1,
  output reg               ex3_out_is_mret_1,
  output reg               ex3_out_is_dret_1,
  output reg               ex3_out_is_ecall_1,
  output reg               ex3_out_is_amo_1,
  output reg               ex3_out_is_m_ext_1,
  output reg  [4:0]        ex3_out_amo_op_1,
  output reg  [4:0]        ex3_out_alu_op_1,
  output reg  [`XLEN-1:0]  ex3_out_imm_1,
  output reg  [4:0]        ex3_out_rs1_addr_1,
  output reg  [4:0]        ex3_out_rs2_addr_1,
  output reg  [`XLEN-1:0]  ex3_out_rs1_data_1,
  output reg               ex3_out_valid_1
);

  // always @(posedge clk or negedge rst_n): Pipeline registers for EX3. 
  // Triggered on the rising edge of the clock or negative reset. It handles 
  // reset, flush, and stall conditions, and forwards instruction data and 
  // control signals to the EX4 stage.
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n || flush) begin
      ex3_out_pc_0 <= 64'b0;
      ex3_out_inst_0 <= 32'b0;
      ex3_out_alu_result_0 <= 64'b0;
      ex3_out_rs2_data_0 <= 64'b0;
      ex3_out_lsu_data_0 <= 64'b0;
      ex3_out_rd_addr_0 <= 5'b0;
      ex3_out_reg_wen_0 <= 1'b0;
      ex3_out_is_load_0 <= 1'b0;
      ex3_out_is_store_0 <= 1'b0;
      ex3_out_is_late_alu_0 <= 1'b0;
      ex3_out_op_b_sel_0 <= 1'b0;
      ex3_out_is_ebreak_0 <= 1'b0;
      ex3_out_is_csr_0 <= 1'b0;
      ex3_out_is_mret_0 <= 1'b0;
      ex3_out_is_dret_0 <= 1'b0;
      ex3_out_is_ecall_0 <= 1'b0;
      ex3_out_is_amo_0 <= 1'b0;
      ex3_out_is_m_ext_0 <= 1'b0;
      ex3_out_amo_op_0 <= 5'b0;
      ex3_out_alu_op_0 <= 5'b0;
      ex3_out_imm_0 <= 64'b0;
      ex3_out_rs1_addr_0 <= 5'b0;
      ex3_out_rs2_addr_0 <= 5'b0;
      ex3_out_rs1_data_0 <= 64'b0;
      ex3_out_valid_0 <= 1'b0;
      ex3_out_pc_1 <= 64'b0;
      ex3_out_inst_1 <= 32'b0;
      ex3_out_alu_result_1 <= 64'b0;
      ex3_out_rs2_data_1 <= 64'b0;
      ex3_out_lsu_data_1 <= 64'b0;
      ex3_out_rd_addr_1 <= 5'b0;
      ex3_out_reg_wen_1 <= 1'b0;
      ex3_out_is_load_1 <= 1'b0;
      ex3_out_is_store_1 <= 1'b0;
      ex3_out_is_late_alu_1 <= 1'b0;
      ex3_out_op_b_sel_1 <= 1'b0;
      ex3_out_is_ebreak_1 <= 1'b0;
      ex3_out_is_csr_1 <= 1'b0;
      ex3_out_is_mret_1 <= 1'b0;
      ex3_out_is_dret_1 <= 1'b0;
      ex3_out_is_ecall_1 <= 1'b0;
      ex3_out_is_amo_1 <= 1'b0;
      ex3_out_is_m_ext_1 <= 1'b0;
      ex3_out_amo_op_1 <= 5'b0;
      ex3_out_alu_op_1 <= 5'b0;
      ex3_out_imm_1 <= 64'b0;
      ex3_out_rs1_addr_1 <= 5'b0;
      ex3_out_rs2_addr_1 <= 5'b0;
      ex3_out_rs1_data_1 <= 64'b0;
      ex3_out_valid_1 <= 1'b0;
    end else if (!stall) begin
      ex3_out_pc_0 <= ex2_in_pc_0; ex3_out_inst_0 <= ex2_in_inst_0;
      ex3_out_alu_result_0 <= ex2_in_alu_result_0; ex3_out_rs2_data_0 <= ex2_in_rs2_data_0;
      ex3_out_lsu_data_0 <= ex2_in_lsu_data_0;
      ex3_out_rd_addr_0 <= ex2_in_rd_addr_0; ex3_out_reg_wen_0 <= ex2_in_reg_wen_0;
      ex3_out_is_load_0 <= ex2_in_is_load_0; ex3_out_is_store_0 <= ex2_in_is_store_0;
      ex3_out_is_late_alu_0 <= ex2_in_is_late_alu_0; ex3_out_op_b_sel_0 <= ex2_in_op_b_sel_0; ex3_out_is_ebreak_0 <= ex2_in_is_ebreak_0;
      ex3_out_is_csr_0 <= ex2_in_is_csr_0; ex3_out_is_mret_0 <= ex2_in_is_mret_0; ex3_out_is_dret_0 <= ex2_in_is_dret_0; ex3_out_is_ecall_0 <= ex2_in_is_ecall_0;
      ex3_out_is_amo_0 <= ex2_in_is_amo_0;
      ex3_out_is_m_ext_0 <= ex2_in_is_m_ext_0;
      ex3_out_amo_op_0 <= ex2_in_amo_op_0;
      ex3_out_alu_op_0 <= ex2_in_alu_op_0;
      ex3_out_imm_0 <= ex2_in_imm_0; ex3_out_rs1_addr_0 <= ex2_in_rs1_addr_0;
      ex3_out_rs2_addr_0 <= ex2_in_rs2_addr_0; ex3_out_rs1_data_0 <= ex2_in_rs1_data_0;
      ex3_out_valid_0 <= ex2_in_valid_0;

      ex3_out_pc_1 <= ex2_in_pc_1; ex3_out_inst_1 <= ex2_in_inst_1;
      ex3_out_alu_result_1 <= ex2_in_alu_result_1; ex3_out_rs2_data_1 <= ex2_in_rs2_data_1;
      ex3_out_lsu_data_1 <= ex2_in_lsu_data_1;
      ex3_out_rd_addr_1 <= ex2_in_rd_addr_1; ex3_out_reg_wen_1 <= ex2_in_reg_wen_1;
      ex3_out_is_load_1 <= ex2_in_is_load_1; ex3_out_is_store_1 <= ex2_in_is_store_1;
      ex3_out_is_late_alu_1 <= ex2_in_is_late_alu_1; ex3_out_op_b_sel_1 <= ex2_in_op_b_sel_1; ex3_out_is_ebreak_1 <= ex2_in_is_ebreak_1;
      ex3_out_is_csr_1 <= ex2_in_is_csr_1; ex3_out_is_mret_1 <= ex2_in_is_mret_1; ex3_out_is_dret_1 <= ex2_in_is_dret_1; ex3_out_is_ecall_1 <= ex2_in_is_ecall_1;
      ex3_out_is_amo_1 <= ex2_in_is_amo_1;
      ex3_out_is_m_ext_1 <= ex2_in_is_m_ext_1;
      ex3_out_amo_op_1 <= ex2_in_amo_op_1;
      ex3_out_alu_op_1 <= ex2_in_alu_op_1;
      ex3_out_imm_1 <= ex2_in_imm_1; ex3_out_rs1_addr_1 <= ex2_in_rs1_addr_1;
      ex3_out_rs2_addr_1 <= ex2_in_rs2_addr_1; ex3_out_rs1_data_1 <= ex2_in_rs1_data_1;
      ex3_out_valid_1 <= ex2_in_valid_1;
    end
  end
endmodule
