/*
 * File: verim_scoreboard.sv
 * Purpose: UVM Scoreboard for the Vericore RISC-V Verification Environment.
 */

`ifndef VERIM_SCOREBOARD_SV
`define VERIM_SCOREBOARD_SV

class verim_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(verim_scoreboard)

  uvm_analysis_imp#(verim_seq_item, verim_scoreboard) monitor_imp;

  function new(string name = "verim_scoreboard", uvm_component parent);
    super.new(name, parent);
    monitor_imp = new("monitor_imp", this);
  endfunction

  virtual function void write(verim_seq_item item);
    `uvm_info(get_name(), $sformatf("Scoreboard received: %s", item.convert2string()), UVM_LOW)
    // Compare actual results with Spike golden reference
  endfunction

endclass

`endif // VERIM_SCOREBOARD_SV
