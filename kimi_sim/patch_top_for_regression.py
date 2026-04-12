import re

with open("../tb/verim_uvm_top.sv", "r") as f:
    content = f.read()

ebreak_logic = """
  // EBREAK Detection for Regression
  always @(posedge clk) begin
    if (u_core.id_out_valid_0 && u_core.id_out_inst_0 == 32'h00100073) begin
      #100; // wait for writeback
      if (u_core.u_rf.regs[10] == 64'b0) $display("TEST_RESULT: PASS");
      else $display("TEST_RESULT: FAIL");
      $finish;
    end
    if (u_core.id_out_valid_1 && u_core.id_out_inst_1 == 32'h00100073) begin
      #100; // wait for writeback
      if (u_core.u_rf.regs[10] == 64'b0) $display("TEST_RESULT: PASS");
      else $display("TEST_RESULT: FAIL");
      $finish;
    end
  end
"""

if "EBREAK Detection for Regression" not in content:
    content = content.replace("endmodule", ebreak_logic + "\nendmodule")
    with open("../tb/verim_uvm_top.sv", "w") as f:
        f.write(content)
