with open("../tb/verim_uvm_top.sv", "r") as f:
    c = f.read()

# Replace EBREAK detection with direct halt signal detection
old_block = """  // EBREAK Detection for Regression
  initial begin
    forever begin
      @(posedge clk);
      if ((u_core.id_out_valid_0 && u_core.id_out_inst_0 == 32'h00100073) ||
          (u_core.id_out_valid_1 && u_core.id_out_inst_1 == 32'h00100073)) begin
        repeat (30) @(posedge clk);
        if (u_core.u_rf.regs[10] == 64'b0) $display("TEST_RESULT: PASS");
        else $display("TEST_RESULT: FAIL (x10=%h)", u_core.u_rf.regs[10]);
        $finish;
      end
    end
  end"""

new_block = """  // EBREAK / Halt Detection for Regression
  initial begin
    forever begin
      @(posedge clk);
      if (u_core.halt) begin
        $display("Time %t: [TB] HALT signal detected!", $time);
        repeat (5) @(posedge clk);
        if (u_core.u_rf.regs[10] == 64'b0) $display("TEST_RESULT: PASS");
        else $display("TEST_RESULT: FAIL (x10=%h)", u_core.u_rf.regs[10]);
        $finish;
      end
    end
  end"""

c = c.replace(old_block, new_block)

with open("../tb/verim_uvm_top.sv", "w") as f:
    f.write(c)
