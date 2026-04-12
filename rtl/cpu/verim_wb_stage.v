/*
 * File: verim_wb_stage.v
 * Purpose: Write-Back (WB) Stage. 
 *          The final stage of the pipeline where results from ALU or memory are prepared for writing into the register file.
 *          Provides write-back signals (address, data, enable) for both instructions in a dual-issue pair.
 * Author: ic-verilog@qq.com
 */

`include "verim_riscv_defines.v"

module verim_wb_stage (
  input  wire              clk,
  input  wire              rst_n,
  
  // Pipeline input (Instruction 0)
  input  wire [`XLEN-1:0]  ex4_in_pc_0,
  input  wire [31:0]       ex4_in_inst_0,
  input  wire [`XLEN-1:0]  ex4_in_rs1_data_0,

  input  wire [`XLEN-1:0]  ex4_in_alu_result_0,
  input  wire [`XLEN-1:0]  ex4_in_lsu_data_0,
  input  wire [4:0]        ex4_in_rd_addr_0,
  input  wire              ex4_in_reg_wen_0,
  input  wire              ex4_in_is_load_0,
  input  wire              ex4_in_is_csr_0,
  input  wire              ex4_in_is_mret_0,
  input  wire              ex4_in_is_dret_0,
  input  wire              ex4_in_is_ecall_0,
  input  wire              ex4_in_is_m_ext_0,
  input  wire              ex4_in_valid_0,
  input  wire              ex4_in_is_ebreak_0,

  // Pipeline input (Instruction 1)
  input  wire [`XLEN-1:0]  ex4_in_result_1,
  input  wire [4:0]        ex4_in_rd_addr_1,
  input  wire              ex4_in_reg_wen_1,
  input  wire              ex4_in_is_m_ext_1,
  input  wire              ex4_in_valid_1,
  input  wire              ex4_in_is_ebreak_1,
  
  // Bypass for EX4 stage (for Late ALU)
  output wire [4:0]        wb_ex4_rd_addr_0,
  output wire [`XLEN-1:0]  wb_ex4_rd_data_0,
  output wire              wb_ex4_rd_wen_0,

  output wire [4:0]        wb_ex4_rd_addr_1,
  output wire [`XLEN-1:0]  wb_ex4_rd_data_1,
  output wire              wb_ex4_rd_wen_1,

  // Unified Register file write ports
  output wire [4:0]        rf_rd_addr_0,
  output wire [`XLEN-1:0]  rf_rd_data_0,
  output wire              rf_rd_wen_0,

  output wire [4:0]        rf_rd_addr_1,
  output wire [`XLEN-1:0]  rf_rd_data_1,
  output wire              rf_rd_wen_1,

  output wire              wb_out_is_load_0,
  output wire              wb_out_is_load_1,
  output wire              wb_is_long_0,
  output wire              wb_is_long_1,

  // Debug Write Interface
  input  wire              dbg_cmd_valid,
  input  wire              dbg_cmd_write,
  input  wire [1:0]        dbg_cmd_type,
  input  wire [31:0]       dbg_cmd_addr,
  input  wire [31:0]       dbg_cmd_wrdata,

  // for EX5 stage
  output reg [4:0]        ex5_out_addr_0,
  output reg [`XLEN-1:0]  ex5_out_data_0,
  output reg              ex5_out_wen_0,

  output reg [4:0]        ex5_out_addr_1,
  output reg [`XLEN-1:0]  ex5_out_data_1,
  output reg              ex5_out_wen_1,

  output wire              halt
);

  // EX5 stage register generation
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      ex5_out_addr_0 <= 5'b0;
      ex5_out_data_0 <= 64'b0;
      ex5_out_wen_0  <= 1'b0;
      ex5_out_addr_1 <= 5'b0;
      ex5_out_data_1 <= 64'b0;
      ex5_out_wen_1  <= 1'b0;
    end else begin
      ex5_out_addr_0 <= rf_rd_addr_0;
      ex5_out_data_0 <= rf_rd_data_0;
      ex5_out_wen_0  <= rf_rd_wen_0;
      ex5_out_addr_1 <= rf_rd_addr_1;
      ex5_out_data_1 <= rf_rd_data_1;
      ex5_out_wen_1  <= rf_rd_wen_1;
    end
  end

  // Bypass signals for EX4 stage
  assign wb_ex4_rd_addr_0 = ex4_in_rd_addr_0;
  assign wb_ex4_rd_data_0 = ex4_in_is_load_0 ? ex4_in_lsu_data_0 : ex4_in_alu_result_0;
  assign wb_ex4_rd_wen_0  = ex4_in_valid_0 & ex4_in_reg_wen_0 & (ex4_in_rd_addr_0 != 5'd0);

  assign wb_ex4_rd_addr_1 = ex4_in_rd_addr_1;
  assign wb_ex4_rd_data_1 = ex4_in_result_1;
  assign wb_ex4_rd_wen_1  = ex4_in_valid_1 & ex4_in_reg_wen_1 & (ex4_in_rd_addr_1 != 5'd0);

  // Unified Write-back signals for Instruction 0 (MUX between LSU, ALU and Debug)
  wire is_dbg_gpr_wr = dbg_cmd_valid && dbg_cmd_write && (dbg_cmd_type == 2'b00);

  assign rf_rd_addr_0 = is_dbg_gpr_wr ? dbg_cmd_addr[4:0] : ex4_in_rd_addr_0;
  assign rf_rd_data_0 = is_dbg_gpr_wr ? {32'b0, dbg_cmd_wrdata} : (ex4_in_is_load_0 ? ex4_in_lsu_data_0 : ex4_in_alu_result_0);
  assign rf_rd_wen_0  = is_dbg_gpr_wr || (ex4_in_valid_0 && ex4_in_reg_wen_0 && (ex4_in_rd_addr_0 != 5'd0));

  assign rf_rd_addr_1 = ex4_in_rd_addr_1;
  assign rf_rd_data_1 = ex4_in_result_1;
  assign rf_rd_wen_1  = ex4_in_valid_1 && ex4_in_reg_wen_1 && (ex4_in_rd_addr_1 != 5'd0);

  assign wb_out_is_load_0 = ex4_in_is_load_0;
  assign wb_out_is_load_1 = 1'b0; // Lane 1 never has load
  assign wb_is_long_0 = ex4_in_is_m_ext_0;
  assign wb_is_long_1 = ex4_in_is_m_ext_1;

  assign halt = 1'b0;

`ifdef SIM_PRINT
  always @(posedge clk) begin
    if (ex4_in_valid_0)
      $display("Time %t: [WB] I0: valid=%d, wen=%d, is_load=%d, rd=%d, res=%h", $time, ex4_in_valid_0, ex4_in_reg_wen_0, ex4_in_is_load_0, ex4_in_rd_addr_0, rf_rd_data_0);
    if (ex4_in_valid_1)
      $display("Time %t: [WB] I1: valid=%d, wen=%d, rd=%d, res=%h", $time, ex4_in_valid_1, ex4_in_reg_wen_1, ex4_in_rd_addr_1, ex4_in_result_1);
  end
`endif

endmodule
