import re

# 1. Fix verim_decode_stage.v
with open("../rtl/cpu/verim_decode_stage.v", "r") as f:
    c = f.read()
c = re.sub(r'wire is_late_alu_0 = is_alu_0 && !is_complex_0;', "wire is_late_alu_0 = 1'b0;", c)
c = re.sub(r'wire is_late_alu_1 = is_alu_1 && !is_complex_1;', "wire is_late_alu_1 = 1'b0;", c)
c = re.sub(r'wire can_issue_1 = can_issue_0 && if2_in_valid && !raw_hazard_1 && !is_complex_1;', 
           "wire can_issue_1 = can_issue_0 && dec_valid_1 && !raw_hazard_1 && !is_complex_1;", c)
with open("../rtl/cpu/verim_decode_stage.v", "w") as f:
    f.write(c)

# 2. Fix verim_riscv_core_top.v
with open("../rtl/cpu/verim_riscv_core_top.v", "r") as f:
    c = f.read()
if ".dec_valid_1(dec_valid_1)" not in c:
    c = c.replace(".if2_in_valid(dec_valid_0),", ".if2_in_valid(dec_valid_0), .dec_valid_1(dec_valid_1),")
with open("../rtl/cpu/verim_riscv_core_top.v", "w") as f:
    f.write(c)
