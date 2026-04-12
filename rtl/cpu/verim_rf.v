/*
 * File: verim_rf.v
 * Purpose: Register File (RF) with parallel individual always blocks for each register.
 *          Implements a dual-issue register file with 4 read ports and 2 write ports.
 */

`include "verim_riscv_defines.v"

module verim_rf (
  input  wire              clk,
  input  wire              rst_n,

  // Read Port 0 (Instruction 0)
  input  wire [4:0]        rs1_addr_0,
  output wire [`XLEN-1:0]  rs1_data_0,
  input  wire [4:0]        rs2_addr_0,
  output wire [`XLEN-1:0]  rs2_data_0,

  // Read Port 1 (Instruction 1)
  input  wire [4:0]        rs1_addr_1,
  output wire [`XLEN-1:0]  rs1_data_1,
  input  wire [4:0]        rs2_addr_1,
  output wire [`XLEN-1:0]  rs2_data_1,

  // Write Port 0 (Instruction 0 - Unified)
  input  wire [4:0]        rd_addr_0,
  input  wire [`XLEN-1:0]  rd_data_0,
  input  wire              rd_wen_0,

  // Write Port 1 (Instruction 1)
  input  wire [4:0]        rd_addr_1,
  input  wire [`XLEN-1:0]  rd_data_1,
  input  wire              rd_wen_1
);

  reg [`XLEN-1:0] regs [0:31];

  initial begin
    for (integer j = 0; j < 32; j = j + 1) begin
      regs[j] = 64'b0;
    end
  end

  genvar i;
  generate
    for (i = 1; i < 32; i = i + 1) begin : reg_write_gen
      always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
          regs[i] <= 64'b0;
        end else begin
          if (rd_wen_1 && (rd_addr_1 == i[4:0])) begin
            regs[i] <= rd_data_1;
          end
          else if (rd_wen_0 && (rd_addr_0 == i[4:0])) begin
            regs[i] <= rd_data_0;
          end
        end
      end
    end
  endgenerate

  assign rs1_data_0 = (rs1_addr_0 == 5'd0) ? 64'b0 : regs[rs1_addr_0];
  assign rs2_data_0 = (rs2_addr_0 == 5'd0) ? 64'b0 : regs[rs2_addr_0];
  assign rs1_data_1 = (rs1_addr_1 == 5'd0) ? 64'b0 : regs[rs1_addr_1];
  assign rs2_data_1 = (rs2_addr_1 == 5'd0) ? 64'b0 : regs[rs2_addr_1];

`ifdef SIM_PRINT
  always @(posedge clk) begin
    if (rst_n && rd_wen_0 && rd_addr_0 != 5'd0)
      $display("Time %t: [RF] I0 Write x%d = %h", $time, rd_addr_0, rd_data_0);
    if (rst_n && rd_wen_1 && rd_addr_1 != 5'd0)
      $display("Time %t: [RF] I1 Write x%d = %h", $time, rd_addr_1, rd_data_1);
  end
`endif

endmodule
