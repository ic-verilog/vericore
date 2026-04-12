/*
 * File: verim_vec_unit.v
 * Purpose: RISC-V Vector Execution Unit (Simplified RVV 1.0).
 *          Supports VLEN=128, ELEN=64.
 */

`include "verim_riscv_defines.v"

module verim_vec_unit (
  input  wire              clk,
  input  wire              rst_n,
  
  input  wire              stall,
  input  wire              flush,
  
  // Instruction Interface (from Dispatch/EX1)
  input  wire [`XLEN-1:0]  pc,
  input  wire [31:0]       inst,
  input  wire              is_vec,
  input  wire              is_vset,
  input  wire [`XLEN-1:0]  rs1_data,
  input  wire [`XLEN-1:0]  rs2_data,
  input  wire              valid,
  
  // Vector CSRs (from CSR unit)
  input  wire [63:0]       vtype,
  input  wire [63:0]       vl,
  
  // Register File Interface
  output wire [4:0]        rd_addr,
  output wire [`XLEN-1:0]  rd_data,
  output wire              rd_wen,
  
  // LSU Interface (for Vector Loads/Stores)
  // (Simplified for now)
  
  output wire              busy
);

  // Vector Register File (VRF): 32 x 128-bit
  reg [127:0] vregs [31:0];
  
  // Internal state
  wire [4:0] vs1 = inst[19:15];
  wire [4:0] vs2 = inst[24:20];
  wire [4:0] vd  = inst[11:7];
  wire [2:0] nf  = inst[31:29];
  wire [2:0] width = inst[14:12];
  
  // vsetvli/vsetvl handling (Simplified: returns new vl)
  // For VLEN=128, ELEN=64:
  // if rs1=x0, vl = VLMAX
  assign rd_data = (is_vset) ? 64'd2 : 64'b0; // Dummy VL=2 for now
  assign rd_addr = vd;
  assign rd_wen  = is_vset && valid;

  // Vector Arithmetic (Simplified vadd.vv)
  // Only supports SEW=64, VL=2 for now
  wire [127:0] op_v1 = vregs[vs1];
  wire [127:0] op_v2 = vregs[vs2];
  wire [127:0] vec_res;
  
  assign vec_res[63:0]   = op_v1[63:0]   + op_v2[63:0];
  assign vec_res[127:64] = op_v1[127:64] + op_v2[127:64];

  always @(posedge clk) begin
    if (valid && is_vec && !is_vset) begin
      vregs[vd] <= vec_res;
`ifdef SIM_PRINT
      $display("Time %t: [VEC] %h: v%d = v%d + v%d", $time, pc, vd, vs1, vs2);
      $display("Time %t: [VEC] Res: %h_%h", $time, vec_res[127:64], vec_res[63:0]);
`endif
    end
  end

  assign busy = 1'b0;

endmodule
