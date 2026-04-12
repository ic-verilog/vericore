/*
 * File: verim_driver.sv
 * Purpose: UVM Driver for the Vericore RISC-V Verification Environment.
 */

`ifndef VERIM_DRIVER_SV
`define VERIM_DRIVER_SV

class verim_driver extends uvm_driver#(verim_seq_item);
  `uvm_component_utils(verim_driver)

  virtual interface verim_if vif;

  function new(string name = "verim_driver", uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual verim_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_name(), "Could not get virtual interface")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    `uvm_info(get_name(), "Driver is running...", UVM_LOW)
    // Drive signals to the interface
  endtask

endclass

`endif // VERIM_DRIVER_SV
