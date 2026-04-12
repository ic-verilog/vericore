/*
 * File: verim_ram_sp_model.v
 * Purpose: Single-Port Synchronous RAM model with byte-level write enables.
 */

`include "verim_riscv_defines.v"

module verim_ram_sp_model #(
  parameter ADDR_WIDTH = 14,
  parameter DATA_WIDTH = 64
)(
  input  wire                   clk,
  input  wire [ADDR_WIDTH-1:0]  addr,
  input  wire [DATA_WIDTH-1:0]  din,
  input  wire                   wen,
  input  wire [DATA_WIDTH/8-1:0] be,
  input  wire                   en,
  output reg  [DATA_WIDTH-1:0]  dout
);

  reg [DATA_WIDTH-1:0] mem [0:(1<<ADDR_WIDTH)-1];

  always @(posedge clk) begin
    if (en) begin
      if (wen) begin
        for (integer i=0; i<DATA_WIDTH/8; i=i+1) begin
          if (be[i]) mem[addr][i*8 +: 8] <= din[i*8 +: 8];
        end
      end
      dout <= mem[addr];
    end
  end

endmodule
