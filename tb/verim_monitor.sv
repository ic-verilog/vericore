/*
 * File: verim_monitor.sv
 * Purpose: UVM Monitor for the Vericore RISC-V Verification Environment.
 */

`ifndef VERIM_MONITOR_SV
`define VERIM_MONITOR_SV

class verim_monitor extends uvm_monitor;
  `uvm_component_utils(verim_monitor)

  virtual interface verim_if vif;
  uvm_analysis_port#(verim_seq_item) ap;

  function new(string name = "verim_monitor", uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual verim_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_name(), "Could not get virtual interface")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    `uvm_info(get_name(), "Monitor is running...", UVM_LOW)
    forever begin
      @(posedge vif.clk);
      if (vif.rst_n) begin
        `uvm_info(get_name(), $sformatf("Time %t: PC=%h, x10(a0)=%h", $time, vif.pc, vif.rf_data[10]), UVM_MEDIUM)
        // More detailed monitoring can be added here
      end
    end
  endtask

endclass

`endif // VERIM_MONITOR_SV
