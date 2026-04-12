import re

with open("../rtl/cpu/verim_riscv_core_top.v", "r") as f:
    c = f.read()

# Replace halt sticky register logic in top level (was previously in WB)
# Actually, I'll just move the sticky logic to the top level and trigger from ID stage outputs
c = re.sub(r'  wire              halt;', 
           r'  reg               halt_q;\n  wire              halt = halt_q;', c)

# Add sticky halt logic triggered by ID stage valid ebreak
# Note: id_out_valid_0 is the valid signal for the instruction entering EX1.
halt_logic = """
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) halt_q <= 1'b0;
    else if ((id_out_valid_0 && id_out_is_ebreak_0) || (id_out_valid_1 && id_out_is_ebreak_1)) halt_q <= 1'b1;
  end
"""
c = c.replace("endmodule", halt_logic + "\nendmodule")

with open("../rtl/cpu/verim_riscv_core_top.v", "w") as f:
    f.write(c)

# Remove the sticky logic from WB stage to avoid redundancy
with open("../rtl/cpu/verim_wb_stage.v", "r") as f:
    wb = f.read()
wb = re.sub(r'  reg halt_q;.*?assign halt = halt_q;', '  assign halt = 1\'b0;', wb, flags=re.DOTALL)
with open("../rtl/cpu/verim_wb_stage.v", "w") as f:
    f.write(wb)
