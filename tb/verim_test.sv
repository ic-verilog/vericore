/*
 * File: verim_test.sv
 * Purpose: UVM Test for the Vericore RISC-V Verification Environment.
 */

`ifndef VERIM_TEST_SV
`define VERIM_TEST_SV

class verim_test extends uvm_test;
  `uvm_component_utils(verim_test)

  verim_env env;

  function new(string name = "verim_test", uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = verim_env::type_id::create("env", this);
  endfunction

  virtual task run_phase(uvm_phase phase);
    verim_sequence seq;
    phase.raise_objection(this);
    `uvm_info(get_name(), "Test is starting...", UVM_LOW)
    seq = verim_sequence::type_id::create("seq");
    seq.start(env.agent.sequencer);
    phase.drop_objection(this);
  endtask

endclass

`endif // VERIM_TEST_SV
