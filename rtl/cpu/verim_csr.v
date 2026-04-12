/*
 * File: verim_csr.v
 * Purpose: Control and Status Registers (CSR) unit for RV64I.
 * Author: ic-verilog@qq.com
 */

`include "verim_riscv_defines.v"

module verim_csr (
  input  wire              clk,
  input  wire              rst_n,

  // CSR Access Interface (from EX1)
  input  wire [11:0]       csr_addr,
  input  wire [`XLEN-1:0]  csr_rs1_data, // Source data for CSRRS/RC/RW
  input  wire [2:0]        csr_op,      // 001: RW, 010: RS, 011: RC, 101: RWI, 110: RSI, 111: RCI
  input  wire              csr_ren,
  input  wire              csr_wen,
  output reg  [`XLEN-1:0]  csr_rdata,

  // Trap Interface
  input  wire              trap_event,
  input  wire [63:0]       trap_cause,
  input  wire [63:0]       trap_pc,
  input  wire [63:0]       trap_val,
  input  wire              mret_event,
  input  wire              dret_event,
  output wire [63:0]       mtvec_out,
  output wire [63:0]       mepc_out,
  output wire [63:0]       dpc_out,

  // Interrupt Interface
  input  wire              ext_intr,
  output wire              intr_pending,

  // Performance Counters
  input  wire              inst_retired_0,
  input  wire              inst_retired_1
);

  // --- Machine Mode CSRs ---
  reg [63:0] mstatus;
  reg [63:0] misa;
  reg [63:0] mie;
  reg [63:0] mtvec;
  reg [63:0] mscratch;
  reg [63:0] mepc;
  reg [63:0] mcause;
  reg [63:0] mtval;
  reg [63:0] mip;
  reg [63:0] mnstatus;
  reg [63:0] satp;
  
  // Debug Mode CSRs
  reg [63:0] dcsr;
  reg [63:0] dpc;
  reg [63:0] dscratch0;

  // Vector CSRs
  reg [63:0] vtype;
  reg [63:0] vl;
  reg [63:0] vcsr;
  reg [63:0] vxsat;
  wire [63:0] vlenb = `VLENB;

  // Performance Counters
  reg [63:0] mcycle;
  reg [63:0] minstret;

  // Constant CSRs
  wire [63:0] mvendorid = 64'h0;
  wire [63:0] marchid   = 64'h0;
  wire [63:0] mimpid    = 64'h0;

  assign mtvec_out = mtvec;
  assign mepc_out  = mepc;
  assign dpc_out   = dpc;
  assign intr_pending = mstatus[3] && (mip[11] && mie[11]);

  // CSR Read Logic
  always @(*) begin
    case (csr_addr)
      12'h300: csr_rdata = mstatus;
      12'h301: csr_rdata = misa;
      12'h304: csr_rdata = mie;
      12'h305: csr_rdata = mtvec;
      12'h340: csr_rdata = mscratch;
      12'h341: csr_rdata = mepc;
      12'h342: csr_rdata = mcause;
      12'h343: csr_rdata = mtval;
      12'h344: csr_rdata = mip;
      12'h00A: csr_rdata = vtype;
      12'h00C: csr_rdata = vl;
      12'h00B: csr_rdata = vlenb;
      12'h00F: csr_rdata = vcsr;
      12'h009: csr_rdata = vxsat;
      12'h7b0: csr_rdata = dcsr;
      12'h7b1: csr_rdata = dpc;
      12'h7b2: csr_rdata = dscratch0;
      12'hF11: csr_rdata = mvendorid;
      12'hF12: csr_rdata = marchid;
      12'hF13: csr_rdata = mimpid;
      12'hF14: csr_rdata = 64'h0; // mhartid
      12'h744: csr_rdata = mnstatus;
      12'h180: csr_rdata = satp;
      12'hB00: csr_rdata = mcycle;
      12'hB02: csr_rdata = minstret;
      default: csr_rdata = 64'h0;
    endcase
  end

  // CSR Write/Update Logic
  wire [63:0] csr_op_val = csr_op[2] ? {59'b0, csr_rs1_data[4:0]} : csr_rs1_data;
  wire [63:0] effective_wdata;
  assign effective_wdata = (csr_op[1:0] == 2'b01) ? csr_op_val : // CSRRW/I
                           (csr_op[1:0] == 2'b10) ? (csr_rdata | csr_op_val) : // CSRRS/I
                           (csr_op[1:0] == 2'b11) ? (csr_rdata & ~csr_op_val) : // CSRRC/I
                           csr_rdata;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      mstatus   <= 64'h0;
      misa      <= {2'd2, 36'b0, 26'h100}; // RV64I
      mie       <= 64'h0;
      mtvec     <= 64'h0;
      mscratch  <= 64'h0;
      mepc      <= 64'h0;
      mcause    <= 64'h0;
      mtval     <= 64'h0;
      mip       <= 64'h0;
      mcycle    <= 64'h0;
      minstret  <= 64'h0;
      dcsr      <= 64'h00000004; // version = 0.13
      dpc       <= 64'h0;
      dscratch0 <= 64'h0;
      vtype     <= 64'h0;
      vl        <= 64'h0;
      vcsr      <= 64'h0;
      vxsat     <= 64'h0;
      mnstatus  <= 64'h0;
      satp      <= 64'h0;
    end else begin
      // Counter Updates
      mip[11]   <= ext_intr;
      mcycle    <= mcycle + 1;

      if (inst_retired_0 && inst_retired_1) minstret <= minstret + 2;
      else if (inst_retired_0 || inst_retired_1) minstret <= minstret + 1;

      // Trap Handling
      if (trap_event) begin
        mepc <= trap_pc;
        if (trap_cause[63:0] == 64'd3 && dcsr[15]) begin // EBREAK in M-mode enters Debug Mode if ebreakm=1
           dpc <= trap_pc;
        end
        mcause <= trap_cause;
        mtval <= trap_val;
        mstatus[7] <= mstatus[3]; // MPIE = MIE
        mstatus[3] <= 1'b0;       // MIE = 0
        mstatus[12:11] <= 2'b11;  // MPP = M-mode (Assuming we only support M-mode for now)
      end else if (mret_event) begin
        mstatus[3] <= mstatus[7]; // MIE = MPIE
        mstatus[7] <= 1'b1;       // MPIE = 1
      end

      // Explicit CSR Write (Priority over trap updates for the same cycle, though usually mutually exclusive)
      if (csr_wen) begin
        case (csr_addr)
          12'h300: mstatus  <= effective_wdata;
          12'h304: mie      <= effective_wdata;
          12'h305: mtvec    <= effective_wdata;
          12'h340: mscratch <= effective_wdata;
          12'h341: mepc     <= effective_wdata;
          12'h342: mcause   <= effective_wdata;
          12'h343: mtval    <= effective_wdata;
          12'h344: mip      <= effective_wdata;
          12'h00A: vtype    <= effective_wdata;
          12'h00C: vl       <= effective_wdata;
          12'h00F: vcsr     <= effective_wdata;
          12'h009: vxsat    <= effective_wdata;
          12'h7b0: dcsr     <= effective_wdata;
          12'h7b1: dpc      <= effective_wdata;
          12'h7b2: dscratch0 <= effective_wdata;
          12'h744: mnstatus  <= effective_wdata;
          12'h180: satp      <= effective_wdata;
          12'hB00: mcycle   <= effective_wdata;
          12'hB02: minstret <= effective_wdata;
          default: ;
        endcase
      end
    end
  end

endmodule
