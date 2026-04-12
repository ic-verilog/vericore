/*
 * File: verim_sequence.sv
 * Purpose: UVM Sequence for the Vericore RISC-V Verification Environment.
 */

`ifndef VERIM_SEQUENCE_SV
`define VERIM_SEQUENCE_SV

class verim_sequence extends uvm_sequence#(verim_seq_item);
  `uvm_object_utils(verim_sequence)

  function new(string name = "verim_sequence");
    super.new(name);
  endfunction

  virtual task body();
    repeat (10) begin
      `uvm_do(req)
    end
  endtask

endclass

`endif // VERIM_SEQUENCE_SV
