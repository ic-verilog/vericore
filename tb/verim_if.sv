/*
 * File: verim_if.sv
 * Purpose: SystemVerilog Interface for the Vericore RISC-V Verification Environment.
 */

`ifndef VERIM_IF_SV
`define VERIM_IF_SV

interface verim_if(input clk, input rst_n);
  // Instruction Fetch Interface
  logic [63:0] inst_addr;
  logic        inst_valid;
  logic        inst_ready;
  logic [63:0] inst_data;

  // Data Access Interface
  logic [63:0] data_addr;
  logic        data_valid;
  logic        data_ready;
  logic [63:0] data_wdata;
  logic [63:0] data_rdata;
  logic        data_write;

  // Exception/Interrupt signals
  logic        exception_valid;
  logic [63:0] mcause;
  logic [63:0] mepc;

  // Core signals for monitoring
  logic [63:0] pc;
  logic [63:0] rf_data [0:31];

endinterface

`endif // VERIM_IF_SV
