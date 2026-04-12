/*
 * File: verim_agent.sv
 * Purpose: UVM Agent for the Vericore RISC-V Verification Environment.
 */

`ifndef VERIM_AGENT_SV
`define VERIM_AGENT_SV

class verim_agent extends uvm_agent;
  `uvm_component_utils(verim_agent)

  verim_driver driver;
  verim_monitor monitor;
  uvm_sequencer#(verim_seq_item) sequencer;
  uvm_analysis_port#(verim_seq_item) ap;

  function new(string name = "verim_agent", uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    driver = verim_driver::type_id::create("driver", this);
    monitor = verim_monitor::type_id::create("monitor", this);
    sequencer = uvm_sequencer#(verim_seq_item)::type_id::create("sequencer", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
    this.ap = monitor.ap;
  endfunction

endclass

`endif // VERIM_AGENT_SV
