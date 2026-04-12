/*
 * File: verim_fetch2_stage.v
 * Purpose: Instruction Fetch Stage 2. 
 *          Captures the instruction data from the I-Cache and passes it, along with the PC, to the Instruction Decode (ID) stage.
 * Author: ic-verilog@qq.com
 */

`include "verim_riscv_defines.v"

module verim_fetch2_stage (
  input  wire              clk,
  input  wire              rst_n,
  
  input  wire              stall,
  input  wire              flush,
  
  // Pipeline input (unpacked if1_if2_t)
  input  wire [`XLEN-1:0]  if1_in_pc,
  input  wire              if1_in_valid,
  
  // I-Cache Interface
  input  wire [`ILEN_DUAL-1:0] icache_rdata,
  input  wire              icache_rvalid,
  input  wire [`XLEN-1:0]   icache_raddr,
  
  // Pipeline output (unpacked if2_id_t)
  output reg  [`XLEN-1:0]  if2_out_pc,
  output reg  [`ILEN_DUAL-1:0] if2_out_inst,
  output reg               if2_out_valid
);


/* 
  reg   [`XLEN-1:0]  icache_raddr;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
       icache_raddr <=  64'h8000_0000;
    end else if (flush) begin
       icache_raddr <=  64'h8000_0000;
    end else if (!stall) begin
       icache_raddr <=   if1_in_pc;
    end
  end
*/

  // IF2 stage output register update logic:
  // Updates stage registers on the positive edge of clk. 
  // Resets or flushes by clearing outputs.
  // When not stalled, captures the PC from IF1 and the instruction data from I-Cache.
  // The output is valid only if both the IF1 input and the I-Cache data are valid.
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      if2_out_pc    <= 64'b0;
      if2_out_inst  <= 64'b0;
      if2_out_valid <= 1'b0;
    end else if (flush) begin
      if2_out_pc    <= 64'b0;
      if2_out_inst  <= 64'b0;
      if2_out_valid <= 1'b0;
    end else if (!stall) begin
    //end else  begin
      if2_out_pc    <= icache_raddr;
      if2_out_inst  <= icache_rdata;
      if2_out_valid <= if1_in_valid & icache_rvalid;
    end
  end

`ifdef SIM_PRINT
  always @(posedge clk) begin
    if (if2_out_valid)
      $display("Time %t: [F2] PC=%h, Inst=%h", $time, if2_out_pc, if2_out_inst);
  end
`endif

endmodule
