/*
 * File: verim_env.sv
 * Purpose: UVM Environment for the Vericore RISC-V Verification Environment.
 */

`ifndef VERIM_ENV_SV
`define VERIM_ENV_SV

class verim_env extends uvm_env;
  `uvm_component_utils(verim_env)

  verim_agent agent;
  verim_scoreboard scoreboard;

  function new(string name = "verim_env", uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = verim_agent::type_id::create("agent", this);
    scoreboard = verim_scoreboard::type_id::create("scoreboard", this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    agent.ap.connect(scoreboard.monitor_imp);
  endfunction

endclass

`endif // VERIM_ENV_SV
