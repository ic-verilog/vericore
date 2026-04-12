/*
 * File: verim_btb.v
 * Purpose: Branch Target Buffer (BTB) for branch prediction.
 *          Simple direct-mapped cache for branch targets and a 2-bit saturating counter for direction.
 */

`include "verim_riscv_defines.v"

module verim_btb (
  input  wire              clk,
  input  wire              rst_n,
  input  wire              flush,

  // Prediction Interface (Fetch1)
  input  wire [`XLEN-1:0]  fetch_pc,
  output wire              predict_taken,
  output wire [`XLEN-1:0]  predict_target,

  // Update Interface (Execution/Branch Resolution)
  input  wire              update_valid,
  input  wire [`XLEN-1:0]  update_pc,
  input  wire [`XLEN-1:0]  update_target,
  input  wire              update_taken
);

  localparam BTB_SIZE = 64;
  localparam BTB_IDX_WIDTH = 6;
  
  reg [63:0] btb_tag    [0:BTB_SIZE-1];
  reg [63:0] btb_target [0:BTB_SIZE-1];
  reg [1:0]  btb_state  [0:BTB_SIZE-1]; // 2-bit saturating counter
  reg        btb_valid  [0:BTB_SIZE-1];

  wire [BTB_IDX_WIDTH-1:0] fetch_idx  = fetch_pc[BTB_IDX_WIDTH+2:3];
  wire [BTB_IDX_WIDTH-1:0] update_idx = update_pc[BTB_IDX_WIDTH+2:3];

  // Prediction Logic
  assign predict_taken  = btb_valid[fetch_idx] && (btb_tag[fetch_idx] == fetch_pc) && (btb_state[fetch_idx] >= 2'b10);
  assign predict_target = btb_target[fetch_idx];

  // Update Logic
  integer i;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      for (i = 0; i < BTB_SIZE; i = i + 1) begin
        btb_valid[i] <= 1'b0;
        btb_state[i] <= 2'b01; // Weakly not taken
      end
    end else if (update_valid) begin
      btb_tag[update_idx]    <= update_pc;
      btb_target[update_idx] <= update_target;
      btb_valid[update_idx]  <= 1'b1;
      
      // Update saturating counter
      if (update_taken) begin
        if (btb_state[update_idx] != 2'b11)
          btb_state[update_idx] <= btb_state[update_idx] + 2'b01;
      end else begin
        if (btb_state[update_idx] != 2'b00)
          btb_state[update_idx] <= btb_state[update_idx] - 2'b01;
      end
    end
  end

endmodule
