/*
 * File: verim_scoreboard.v
 * Purpose: Register Scoreboard for Hazard Detection with parallel always blocks.
 */

`include "verim_riscv_defines.v"

module verim_scoreboard (
  input  wire          clk,
  input  wire          rst_n,
  input  wire          flush,
  
  // Interface with Decode Stage (Instructions being issued)
  input  wire [4:0]    id_rd_0,
  input  wire          id_wen_0,
  input  wire          id_valid_0,
  input  wire [4:0]    id_rd_1,
  input  wire          id_wen_1,
  input  wire          id_valid_1,

  // Interface with Writeback Stage (Instructions retiring)
  input  wire [4:0]    wb_rd_0,
  input  wire          wb_wen_0,
  input  wire          wb_valid_0,
  input  wire [4:0]    wb_rd_1,
  input  wire          wb_wen_1,
  input  wire          wb_valid_1,

  // Status for Hazard Detection
  output wire [31:0]   busy_mask,
  output wire [31:0]   load_busy_mask,
  output wire [31:0]   long_busy_mask,
  
  // New interface to track loads and long latency ops
  input  wire          id_is_load_0,
  input  wire          id_is_load_1,
  input  wire          id_is_long_0,
  input  wire          id_is_long_1,
  input  wire          wb_is_load_0,
  input  wire          wb_is_load_1,
  input  wire          wb_is_long_0,
  input  wire          wb_is_long_1
);

  // Use counters for each register (x1-x31) to track multiple in-flight writes
  reg [3:0] busy_cnt [1:31];
  reg [3:0] load_busy_cnt [1:31];
  reg [3:0] long_busy_cnt [1:31];

  // Increment and Decrement signals arrays
  wire [1:0] inc [1:31];
  wire [1:0] dec [1:31];
  wire [1:0] load_inc [1:31];
  wire [1:0] load_dec [1:31];
  wire [1:0] long_inc [1:31];
  wire [1:0] long_dec [1:31];

  assign busy_mask[0] = 1'b0;
  assign load_busy_mask[0] = 1'b0;
  assign long_busy_mask[0] = 1'b0;

  genvar i;
  generate
    for (i = 1; i < 32; i = i + 1) begin : scoreboard_gen
      assign busy_mask[i] = (busy_cnt[i] > 4'd0);
      assign load_busy_mask[i] = (load_busy_cnt[i] > 4'd0);
      assign long_busy_mask[i] = (long_busy_cnt[i] > 4'd0);

      // Combinational logic for inc/dec for each register
      assign inc[i] = (id_valid_0 && id_wen_0 && (id_rd_0 == i[4:0])) +
                      (id_valid_1 && id_wen_1 && (id_rd_1 == i[4:0]));
                       
      assign dec[i] = (wb_valid_0 && wb_wen_0 && (wb_rd_0 == i[4:0])) +
                      (wb_valid_1 && wb_wen_1 && (wb_rd_1 == i[4:0]));

      assign load_inc[i] = (id_valid_0 && id_wen_0 && id_is_load_0 && (id_rd_0 == i[4:0])) +
                           (id_valid_1 && id_wen_1 && id_is_load_1 && (id_rd_1 == i[4:0]));
                       
      assign load_dec[i] = (wb_valid_0 && wb_wen_0 && wb_is_load_0 && (wb_rd_0 == i[4:0])) +
                           (wb_valid_1 && wb_wen_1 && wb_is_load_1 && (wb_rd_1 == i[4:0]));

      assign long_inc[i] = (id_valid_0 && id_wen_0 && id_is_long_0 && (id_rd_0 == i[4:0])) +
                           (id_valid_1 && id_wen_1 && id_is_long_1 && (id_rd_1 == i[4:0]));
                       
      assign long_dec[i] = (wb_valid_0 && wb_wen_0 && wb_is_long_0 && (wb_rd_0 == i[4:0])) +
                           (wb_valid_1 && wb_wen_1 && wb_is_long_1 && (wb_rd_1 == i[4:0]));

      always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
          busy_cnt[i] <= 4'd0;
          load_busy_cnt[i] <= 4'd0;
          long_busy_cnt[i] <= 4'd0;
        end else if (flush) begin
          busy_cnt[i] <= 4'd0;
          load_busy_cnt[i] <= 4'd0;
          long_busy_cnt[i] <= 4'd0;
        end else begin
          busy_cnt[i] <= busy_cnt[i] + {2'b0, inc[i]} - {2'b0, dec[i]};
          load_busy_cnt[i] <= load_busy_cnt[i] + {2'b0, load_inc[i]} - {2'b0, load_dec[i]};
          long_busy_cnt[i] <= long_busy_cnt[i] + {2'b0, long_inc[i]} - {2'b0, long_dec[i]};
        end
      end

`ifdef SIM_PRINT
      always @(posedge clk) begin
        if ($isunknown(inc[i]) || $isunknown(dec[i]) || $isunknown(load_inc[i]) || $isunknown(load_dec[i]) || $isunknown(long_inc[i]) || $isunknown(long_dec[i])) begin
             // Optional: only print if relevant valid signals are known to be problematic
             // $display("Time %t: [SB] X-detected! i=%d, inc=%b, dec=%b", $time, i, inc[i], dec[i]);
        end
      end
`endif
    end
  endgenerate

endmodule
