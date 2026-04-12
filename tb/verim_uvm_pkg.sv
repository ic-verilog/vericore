/*
 * File: verim_uvm_pkg.sv
 * Purpose: UVM Package for the Vericore RISC-V Verification Environment.
 */

`ifndef VERIM_UVM_PKG_SV
`define VERIM_UVM_PKG_SV

package verim_uvm_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  // Forward declarations or typedefs if needed
  // ...

  // Include UVM components
  `include "verim_seq_item.sv"
  `include "verim_sequence.sv"
  `include "verim_driver.sv"
  `include "verim_monitor.sv"
  `include "verim_agent.sv"
  `include "verim_scoreboard.sv"
  `include "verim_env.sv"
  `include "verim_test.sv"

endpackage

`endif // VERIM_UVM_PKG_SV
