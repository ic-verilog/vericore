/*
 * File: verim_ex4_stage.v
 * Purpose: Execution Stage 4 of the RISC-V pipeline. 
 *          Handles Late ALU operations and passes data to the Load/Store Unit (LSU) and Write-Back (WB) stages.
 * Author: ic-verilog@qq.com
 */

`include "verim_riscv_defines.v"

module verim_ex4_stage (
  input  wire              clk,
  input  wire              rst_n,
  input  wire              stall,
  input  wire              flush,
  
  // Pipeline input
  input  wire [`XLEN-1:0]  ex3_in_pc_0,
  input  wire [31:0]       ex3_in_inst_0,
  input  wire [`XLEN-1:0]  ex3_in_alu_result_0,
  input  wire [`XLEN-1:0]  ex3_in_rs2_data_0,
  input  wire [4:0]        ex3_in_rd_addr_0,
  input  wire              ex3_in_reg_wen_0,
  input  wire              ex3_in_is_load_0,
  input  wire              ex3_in_is_store_0,
  input  wire              ex3_in_is_late_alu_0,
  input  wire              ex3_in_op_b_sel_0,
  input  wire              ex3_in_is_ebreak_0,
  input  wire              ex3_in_is_csr_0,
  input  wire              ex3_in_is_mret_0,
  input  wire              ex3_in_is_dret_0,
  input  wire              ex3_in_is_ecall_0,
  input  wire              ex3_in_is_amo_0,
  input  wire              ex3_in_is_m_ext_0,
  input  wire [4:0]        ex3_in_amo_op_0,
  input  wire [4:0]        ex3_in_alu_op_0,
  input  wire [`XLEN-1:0]  ex3_in_imm_0,
  input  wire [4:0]        ex3_in_rs1_addr_0,
  input  wire [4:0]        ex3_in_rs2_addr_0,
  input  wire [`XLEN-1:0]  ex3_in_rs1_data_0,
  input  wire              ex3_in_valid_0,

  input  wire [`XLEN-1:0]  ex3_in_pc_1,
  input  wire [31:0]       ex3_in_inst_1,
  input  wire [`XLEN-1:0]  ex3_in_alu_result_1,
  input  wire [`XLEN-1:0]  ex3_in_rs2_data_1,
  input  wire [4:0]        ex3_in_rd_addr_1,
  input  wire              ex3_in_reg_wen_1,
  input  wire              ex3_in_is_load_1,
  input  wire              ex3_in_is_store_1,
  input  wire              ex3_in_is_late_alu_1,
  input  wire              ex3_in_op_b_sel_1,
  input  wire              ex3_in_is_ebreak_1,
  input  wire              ex3_in_is_csr_1,
  input  wire              ex3_in_is_mret_1,
  input  wire              ex3_in_is_dret_1,
  input  wire              ex3_in_is_ecall_1,
  input  wire              ex3_in_is_amo_1,
  input  wire              ex3_in_is_m_ext_1,
  input  wire [4:0]        ex3_in_amo_op_1,
  input  wire [4:0]        ex3_in_alu_op_1,
  input  wire [`XLEN-1:0]  ex3_in_imm_1,
  input  wire [4:0]        ex3_in_rs1_addr_1,
  input  wire [4:0]        ex3_in_rs2_addr_1,
  input  wire [`XLEN-1:0]  ex3_in_rs1_data_1,
  input  wire              ex3_in_valid_1,

  // LSU data input (Instruction 0)
  input  wire [`XLEN-1:0]  lsu_in_pc_0,
  input  wire [31:0]       lsu_in_inst_0,
  input  wire [`XLEN-1:0]  lsu_in_lsu_data_0,
  input  wire [`XLEN-1:0]  lsu_in_alu_result_0,
  input  wire [`XLEN-1:0]  lsu_in_rs1_data_0,
  input  wire [4:0]        lsu_in_rd_addr_0,
  input  wire              lsu_in_reg_wen_0,
  input  wire              lsu_in_is_load_0,
  input  wire              lsu_in_is_csr_0,
  input  wire              lsu_in_is_mret_0,
  input  wire              lsu_in_is_dret_0,
  input  wire              lsu_in_is_ecall_0,
  input  wire              lsu_in_is_m_ext_0,
  input  wire              lsu_in_valid_0,
  input  wire              lsu_in_is_ebreak_0,

  // LSU data input (Instruction 1)
  input  wire [`XLEN-1:0]  lsu_in_result_1,
  input  wire [4:0]        lsu_in_rd_addr_1,
  input  wire              lsu_in_reg_wen_1,
  input  wire              lsu_in_is_m_ext_1,
  input  wire              lsu_in_valid_1,
  input  wire              lsu_in_is_ebreak_1,

  // Pipeline output (Instruction 0)
  output reg  [`XLEN-1:0]  ex4_out_pc_0,
  output reg  [31:0]       ex4_out_inst_0,
  output reg  [`XLEN-1:0]  ex4_out_mem_addr_0,
  output reg  [`XLEN-1:0]  ex4_out_store_data_0,
  output reg  [`XLEN-1:0]  ex4_out_lsu_data_0,
  output reg  [`XLEN-1:0]  ex4_out_alu_result_0,
  output reg  [`XLEN-1:0]  ex4_out_rs1_data_0,
  output reg  [4:0]        ex4_out_rd_addr_0,
  output reg               ex4_out_reg_wen_0,
  output reg               ex4_out_is_load_0,
  output reg               ex4_out_is_store_0,
  output reg  [4:0]        ex4_out_amo_op_0,
  output reg               ex4_out_is_ebreak_0,
  output reg               ex4_out_is_csr_0,
  output reg               ex4_out_is_mret_0,
  output reg               ex4_out_is_dret_0,
  output reg               ex4_out_is_ecall_0,
  output reg               ex4_out_is_amo_0,
  output reg               ex4_out_is_m_ext_0,
  output reg               ex4_out_valid_0,

  // Pipeline output (Instruction 1)
  output reg  [`XLEN-1:0]  ex4_out_pc_1,
  output reg  [31:0]       ex4_out_inst_1,
  output reg  [`XLEN-1:0]  ex4_out_lsu_data_1,
  output reg  [`XLEN-1:0]  ex4_out_alu_result_1,
  output reg  [`XLEN-1:0]  ex4_out_result_1,
  output reg  [4:0]        ex4_out_rd_addr_1,
  output reg               ex4_out_reg_wen_1,
  output reg  [4:0]        ex4_out_amo_op_1,
  output reg               ex4_out_is_csr_1,
  output reg               ex4_out_is_mret_1,
  output reg               ex4_out_is_dret_1,
  output reg               ex4_out_is_ecall_1,
  output reg               ex4_out_is_amo_1,
  output reg               ex4_out_is_m_ext_1,
  output reg               ex4_out_valid_1,
  output reg               ex4_out_is_ebreak_1,

  output wire              halt
);

  // Late ALU 0 logic: can use Load data from LSU directly if there's a dependency
  wire [`XLEN-1:0] opa0_final = (ex3_in_rs1_addr_0 == lsu_in_rd_addr_0 && lsu_in_is_load_0 && lsu_in_valid_0 && ex3_in_rs1_addr_0 != 0) ? lsu_in_lsu_data_0 : ex3_in_rs1_data_0;
  wire [`XLEN-1:0] rs2_or_lsu0 = (ex3_in_rs2_addr_0 == lsu_in_rd_addr_0 && lsu_in_is_load_0 && lsu_in_valid_0 && ex3_in_rs2_addr_0 != 0) ? lsu_in_lsu_data_0 : ex3_in_rs2_data_0;
  wire [`XLEN-1:0] opb0_final = ex3_in_op_b_sel_0 ? ex3_in_imm_0 : rs2_or_lsu0;

  wire [`XLEN-1:0] late_res0;
  verim_alu_64bit u_late_alu_0 (
    .alu_op(ex3_in_alu_op_0), .op_a(opa0_final), .op_b(opb0_final), .result(late_res0),
    .cmp_eq(), .cmp_lt(), .cmp_ltu()
  );

  // Late ALU 1 logic
  wire [`XLEN-1:0] opa1_final = (ex3_in_rs1_addr_1 == lsu_in_rd_addr_0 && lsu_in_is_load_0 && lsu_in_valid_0 && ex3_in_rs1_addr_1 != 0) ? lsu_in_lsu_data_0 : ex3_in_rs1_data_1;
  wire [`XLEN-1:0] rs2_or_lsu1 = (ex3_in_rs2_addr_1 == lsu_in_rd_addr_0 && lsu_in_is_load_0 && lsu_in_valid_0 && ex3_in_rs2_addr_1 != 0) ? lsu_in_lsu_data_0 : ex3_in_rs2_data_1;
  wire [`XLEN-1:0] opb1_final = ex3_in_op_b_sel_1 ? ex3_in_imm_1 : rs2_or_lsu1;

  wire [`XLEN-1:0] late_res1;
  verim_alu_64bit u_late_alu_1 (
    .alu_op(ex3_in_alu_op_1), .op_a(opa1_final), .op_b(opb1_final), .result(late_res1),
    .cmp_eq(), .cmp_lt(), .cmp_ltu()
  );

  // Main pipeline register update
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n || flush) begin
      ex4_out_pc_0 <= 64'b0;
      ex4_out_inst_0 <= 32'b0;
      ex4_out_mem_addr_0 <= 64'b0;
      ex4_out_store_data_0 <= 64'b0;
      ex4_out_lsu_data_0 <= 64'b0;
      ex4_out_alu_result_0 <= 64'b0;
      ex4_out_rs1_data_0 <= 64'b0;
      ex4_out_rd_addr_0 <= 5'b0;
      ex4_out_reg_wen_0 <= 1'b0;
      ex4_out_is_load_0 <= 1'b0;
      ex4_out_is_store_0 <= 1'b0;
      ex4_out_amo_op_0 <= 5'b0;
      ex4_out_is_csr_0 <= 1'b0;
      ex4_out_is_mret_0 <= 1'b0;
      ex4_out_is_dret_0 <= 1'b0;
      ex4_out_is_ecall_0 <= 1'b0;
      ex4_out_is_amo_0 <= 1'b0;
      ex4_out_is_m_ext_0 <= 1'b0;
      ex4_out_valid_0 <= 1'b0;
      ex4_out_is_ebreak_0 <= 1'b0;

      ex4_out_pc_1 <= 64'b0;
      ex4_out_inst_1 <= 32'b0;
      ex4_out_lsu_data_1 <= 64'b0;
      ex4_out_alu_result_1 <= 64'b0;
      ex4_out_result_1 <= 64'b0;
      ex4_out_rd_addr_1 <= 5'b0;
      ex4_out_reg_wen_1 <= 1'b0;
      ex4_out_amo_op_1 <= 5'b0;
      ex4_out_is_csr_1 <= 1'b0;
      ex4_out_is_mret_1 <= 1'b0;
      ex4_out_is_dret_1 <= 1'b0;
      ex4_out_is_ecall_1 <= 1'b0;
      ex4_out_is_amo_1 <= 1'b0;
      ex4_out_is_m_ext_1 <= 1'b0;
      ex4_out_valid_1 <= 1'b0;
      ex4_out_is_ebreak_1 <= 1'b0;
    end else if (!stall) begin
      ex4_out_pc_0         <= ex3_in_pc_0;
      ex4_out_inst_0       <= ex3_in_inst_0;
      ex4_out_mem_addr_0   <= ex3_in_alu_result_0; 
      ex4_out_store_data_0 <= ex3_in_rs2_data_0;
      
      // Final result selection for I0
      ex4_out_alu_result_0 <= ex3_in_is_load_0     ? lsu_in_lsu_data_0 : 
                              ex3_in_is_late_alu_0 ? late_res0 : 
                              ex3_in_is_m_ext_0    ? lsu_in_alu_result_0 : 
                              ex3_in_alu_result_0;
      
      ex4_out_rs1_data_0   <= ex3_in_rs1_data_0;
      ex4_out_lsu_data_0   <= lsu_in_lsu_data_0;
      ex4_out_rd_addr_0    <= ex3_in_rd_addr_0;
      ex4_out_reg_wen_0    <= ex3_in_reg_wen_0;
      ex4_out_is_load_0    <= ex3_in_is_load_0;
      ex4_out_is_store_0   <= ex3_in_is_store_0;
      ex4_out_amo_op_0     <= ex3_in_amo_op_0;
      ex4_out_is_csr_0     <= ex3_in_is_csr_0;
      ex4_out_is_mret_0    <= ex3_in_is_mret_0;
      ex4_out_is_dret_0    <= ex3_in_is_dret_0;
      ex4_out_is_ecall_0   <= ex3_in_is_ecall_0;
      ex4_out_is_amo_0     <= ex3_in_is_amo_0;
      ex4_out_is_m_ext_0   <= ex3_in_is_m_ext_0;
      ex4_out_valid_0      <= ex3_in_valid_0;
      ex4_out_is_ebreak_0  <= ex3_in_is_ebreak_0;

      ex4_out_pc_1         <= ex3_in_pc_1;
      ex4_out_inst_1       <= ex3_in_inst_1;
      ex4_out_lsu_data_1   <= 64'b0;
      
      // Final result selection for I1
      ex4_out_result_1     <= ex3_in_is_late_alu_1 ? late_res1 : 
                              ex3_in_is_m_ext_1    ? ex3_in_alu_result_1 : 
                              ex3_in_alu_result_1;
      ex4_out_alu_result_1 <= ex3_in_is_late_alu_1 ? late_res1 : 
                              ex3_in_is_m_ext_1    ? ex3_in_alu_result_1 : 
                              ex3_in_alu_result_1;
      
      ex4_out_rd_addr_1    <= ex3_in_rd_addr_1;
      ex4_out_reg_wen_1    <= ex3_in_reg_wen_1;
      ex4_out_amo_op_1     <= ex3_in_amo_op_1;
      ex4_out_is_csr_1     <= ex3_in_is_csr_1;
      ex4_out_is_mret_1    <= ex3_in_is_mret_1;
      ex4_out_is_dret_1    <= ex3_in_is_dret_1;
      ex4_out_is_ecall_1   <= ex3_in_is_ecall_1;
      ex4_out_is_amo_1     <= ex3_in_is_amo_1;
      ex4_out_is_m_ext_1   <= ex3_in_is_m_ext_1;
      ex4_out_valid_1      <= ex3_in_valid_1;
      ex4_out_is_ebreak_1  <= ex3_in_is_ebreak_1;
    end
  end

  assign halt = 1'b0;

`ifdef SIM_PRINT
  always @(posedge clk) begin
    if (ex4_out_valid_0)
      $display("Time %t: [EX4] I0: valid=1, PC=%h", $time, ex4_out_pc_0);
    if (ex4_out_valid_1)
      $display("Time %t: [EX4] I1: valid=1, PC=%h", $time, ex4_out_pc_1);
  end
`endif

endmodule
