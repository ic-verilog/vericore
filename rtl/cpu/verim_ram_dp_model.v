/*
 * File: verim_ram_dp_model.v
 * Purpose: Dual-Port Synchronous RAM model with byte-level write enables.
 */

`include "verim_riscv_defines.v"

module verim_ram_dp_model #(
  parameter ADDR_WIDTH = 14,
  parameter DATA_WIDTH = 64
)(
  input  wire                   clk,
  
  // Port A
  input  wire [ADDR_WIDTH-1:0]  addr_a,
  input  wire [DATA_WIDTH-1:0]  din_a,
  input  wire                   wen_a,
  input  wire [DATA_WIDTH/8-1:0] be_a,
  output reg  [DATA_WIDTH-1:0]  dout_a,
  
  // Port B
  input  wire [ADDR_WIDTH-1:0]  addr_b,
  input  wire [DATA_WIDTH-1:0]  din_b,
  input  wire                   wen_b,
  input  wire [DATA_WIDTH/8-1:0] be_b,
  output reg  [DATA_WIDTH-1:0]  dout_b
);

  reg [DATA_WIDTH-1:0] mem [0:(1<<ADDR_WIDTH)-1];

  // Port A Logic
  always @(posedge clk) begin
    if (wen_a) begin
      for (integer i=0; i<DATA_WIDTH/8; i=i+1) begin
        if (be_a[i]) mem[addr_a][i*8 +: 8] <= din_a[i*8 +: 8];
      end
    end
    dout_a <= mem[addr_a];
  end

  // Port B Logic
  always @(posedge clk) begin
    if (wen_b) begin
      for (integer i=0; i<DATA_WIDTH/8; i=i+1) begin
        if (be_b[i]) mem[addr_b][i*8 +: 8] <= din_b[i*8 +: 8];
      end
    end
    dout_b <= mem[addr_b];
  end

endmodule
