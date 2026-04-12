/*
 * File: verim_align.v
 * Purpose: Instruction Aligner with C-extension support (16-bit and 32-bit).
 */

`include "verim_riscv_defines.v"

module verim_align (
  input  wire              clk,
  input  wire              rst_n,
  input  wire              flush,

  // From Fetch2
  input  wire [`XLEN-1:0]  if_pc,
  input  wire [63:0]       if_inst,
  input  wire              if_valid,
  output wire              if_ready,

  // To Decode
  output wire [`XLEN-1:0]  dec_pc_0,
  output wire [31:0]       dec_inst_0,
  output wire              dec_valid_0,
  output wire [`XLEN-1:0]  dec_pc_1,
  output wire [31:0]       dec_inst_1,
  output wire              dec_valid_1,
  input  wire [1:0]        dec_pop_count // Number of instructions consumed by decode (0, 1, or 2)
);

  // Buffer to store fetched bytes
  reg [127:0] align_buf;
  reg [4:0]   buf_cnt; // Number of valid bytes in buffer (0 to 16)
  reg [`XLEN-1:0] buf_pc; // PC of the first byte in buffer

  assign if_ready = (buf_cnt <= 5'd8);

  // Pop bytes calculation (Combinatorial)
  // To avoid combinational loops, we calculate the lengths of the first and second
  // instructions based on the current buffer content.
  wire [3:0] current_inst0_len = (align_buf[1:0] == 2'b11) ? 4'd4 : 4'd2;
  wire [127:0] align_buf_at_1 = align_buf >> (current_inst0_len * 8);
  wire [3:0] current_inst1_len = (align_buf_at_1[1:0] == 2'b11) ? 4'd4 : 4'd2;

  reg [3:0] pop_bytes;
  always @(*) begin
    case (dec_pop_count)
      2'd1:    pop_bytes = current_inst0_len;
      2'd2:    pop_bytes = current_inst0_len + current_inst1_len;
      default: pop_bytes = 4'd0;
    endcase
  end

  // Buffer Update Logic
  wire [2:0] if_offset = if_pc[2:0];
  wire [3:0] if_num_bytes = 4'd8 - {1'b0, if_offset};

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      align_buf <= 128'b0;
      buf_cnt   <= 5'd0;
      buf_pc    <= 64'h8000_0000;
    end else if (flush) begin
      align_buf <= 128'b0;
      buf_cnt   <= 5'd0;
      buf_pc    <= 64'b0; 
    end else begin
      if (if_valid && if_ready) begin
        align_buf <= ( (align_buf >> (pop_bytes * 8)) | ({64'b0, if_inst} << ((buf_cnt - {1'b0, pop_bytes}) * 8)) );
        buf_cnt   <= (buf_cnt - {1'b0, pop_bytes}) + {1'b0, if_num_bytes};
        if (buf_cnt == {1'b0, pop_bytes}) buf_pc <= if_pc;
        else                              buf_pc <= buf_pc + {60'b0, pop_bytes};
      end else begin
        align_buf <= align_buf >> (pop_bytes * 8);
        buf_cnt   <= buf_cnt - {1'b0, pop_bytes};
        buf_pc    <= buf_pc + {60'b0, pop_bytes};
      end
    end
  end

  // Instruction extraction logic (Combinatorial)
  wire [31:0] inst0_raw = align_buf[31:0];
  wire is_inst0_32bit = (inst0_raw[1:0] == 2'b11);
  wire [3:0] inst0_len = is_inst0_32bit ? 4'd4 : 4'd2;

  assign dec_valid_0 = (buf_cnt >= {1'b0, inst0_len});
  assign dec_inst_0  = is_inst0_32bit ? inst0_raw : {16'b0, inst0_raw[15:0]};
  assign dec_pc_0    = buf_pc;

  wire [127:0] align_buf_1 = align_buf >> (inst0_len * 8);
  wire [31:0] inst1_raw = align_buf_1[31:0];
  wire is_inst1_32bit = (inst1_raw[1:0] == 2'b11);
  wire [3:0] inst1_len = is_inst1_32bit ? 4'd4 : 4'd2;

  assign dec_valid_1 = dec_valid_0 && (buf_cnt >= (inst0_len + inst1_len));
  assign dec_inst_1  = is_inst1_32bit ? inst1_raw : {16'b0, inst1_raw[15:0]};
  assign dec_pc_1    = buf_pc + {60'b0, inst0_len};

`ifdef SIM_PRINT
  always @(posedge clk) begin
    if (if_valid && if_ready)
      $display("Time %t: [ALIGN] Push: PC=%h, inst=%h, buf_cnt=%d -> %d", $time, if_pc, if_inst, buf_cnt, (buf_cnt - {1'b0, pop_bytes}) + {1'b0, if_num_bytes});
    if (dec_pop_count > 0)
      $display("Time %t: [ALIGN] Pop: %d bytes, dec_pop_count=%d, buf_cnt=%d -> %d", $time, pop_bytes, dec_pop_count, buf_cnt, buf_cnt - {1'b0, pop_bytes});
  end
`endif

endmodule
