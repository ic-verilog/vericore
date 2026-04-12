/*
 * File: verim_seq_item.sv
 * Purpose: UVM Sequence Item for the Vericore RISC-V Verification Environment.
 */

`ifndef VERIM_SEQ_ITEM_SV
`define VERIM_SEQ_ITEM_SV

class verim_seq_item extends uvm_sequence_item;
  `uvm_object_utils(verim_seq_item)

  rand logic [63:0] addr;
  rand logic [63:0] data;
  rand bit [2:0] access_type; // 0: Read, 1: Write, etc.

  function new(string name = "verim_seq_item");
    super.new(name);
  endfunction

  virtual function string convert2string();
    return $sformatf("Addr: %0h, Data: %0h, Access Type: %0d", addr, data, access_type);
  endfunction

endclass

`endif // VERIM_SEQ_ITEM_SV
