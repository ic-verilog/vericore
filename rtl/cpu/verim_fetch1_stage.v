/*
 * File: verim_fetch1_stage.v
 * Purpose: Instruction Fetch Stage 1. 
 *          Generates the next Program Counter (PC) and issues fetch requests to the Instruction Cache (I-Cache).
 *          Includes interface for branch prediction (BTB).
 * Author: ic-verilog@qq.com
 */

`include "verim_riscv_defines.v"

module verim_fetch1_stage (
  input  wire              clk,
  input  wire              rst_n,
  
  input  wire              stall,
  input  wire              flush,
  input  wire [`XLEN-1:0]  branch_target,
  input  wire              branch_taken,

  // BTB Interface
  input  wire              btb_predict_taken,
  input  wire [`XLEN-1:0]  btb_predict_target,
  output wire [`XLEN-1:0]  fetch_pc,
  
  // I-Cache Interface
  output wire [`XLEN-1:0]  icache_req_addr,
  output wire              icache_req_valid,
  
  // Pipeline output (unpacked if1_if2_t)
  output reg  [`XLEN-1:0]  if1_out_pc,
  output reg               if1_out_valid,
  output reg               if1_out_pred_taken,
  output reg  [`XLEN-1:0]  if1_out_pred_target
);

  reg [`XLEN-1:0] pc_q;
  wire [`XLEN-1:0] pc_n;
  
  // Predict PC logic
  wire [`XLEN-1:0] next_pc = {pc_q[`XLEN-1:3], 3'b000} + 8;
  wire [`XLEN-1:0] pred_pc = btb_predict_taken ? btb_predict_target : next_pc;

  // pc_n: Determines the next PC value. 
  //       If a branch is mispredicted or a branch is taken (resolved in EX), it selects the branch target.
  //       If stalled, it retains the current PC.
  //       Otherwise, it uses the predicted PC from BTB or simple increment.
  assign pc_n = branch_taken ? branch_target : (stall ? pc_q : pred_pc);
  
  // PC register update logic
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      pc_q <= 64'h8000_0000;
    end else begin
      pc_q <= pc_n;
    end
  end

  assign fetch_pc = pc_q;
  assign icache_req_addr = pc_q; // Fetch current PC
  assign icache_req_valid = rst_n; // Constant request, gated by arbitration at top
  
  // IF1 stage output register update logic
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      if1_out_pc          <= 64'h8000_0000;
      if1_out_valid       <= 1'b0;
      if1_out_pred_taken  <= 1'b0;
      if1_out_pred_target <= 64'b0;
    end else if (flush) begin
      if1_out_pc          <= 64'h8000_0000;
      if1_out_valid       <= 1'b0;
      if1_out_pred_taken  <= 1'b0;
      if1_out_pred_target <= 64'b0;
    //end else if (!stall) begin
    end else  begin
      if1_out_pc          <= pc_q; // Pass current PC to IF2
      if1_out_valid       <= 1'b1;
      if1_out_pred_taken  <= btb_predict_taken;
      if1_out_pred_target <= btb_predict_target;
    end  
    //end else begin
    //  if1_out_valid       <= 1'b0;
    //end
  end

endmodule
