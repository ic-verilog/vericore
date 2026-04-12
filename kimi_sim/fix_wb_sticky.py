with open("../rtl/cpu/verim_wb_stage.v", "r") as f:
    c = f.read()

# Replace halt assignment with sticky register logic
old_halt = "  assign halt = (lsu_in_valid_0 && lsu_in_is_ebreak_0) || (lsu_in_valid_1 && lsu_in_is_ebreak_1);"
new_halt = """  reg halt_q;
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) halt_q <= 1'b0;
    else if ((lsu_in_valid_0 && lsu_in_is_ebreak_0) || (lsu_in_valid_1 && lsu_in_is_ebreak_1)) halt_q <= 1'b1;
  end
  assign halt = halt_q;"""

c = c.replace(old_halt, new_halt)

with open("../rtl/cpu/verim_wb_stage.v", "w") as f:
    f.write(c)
