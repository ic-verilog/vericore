with open("../rtl/cpu/verim_decode_stage.v", "r") as f:
    c = f.read()

# Ensure EBREAK at I0 stops I1 from issuing
c = c.replace("wire can_issue_1 = can_issue_0 && dec_valid_1 && !raw_hazard_1 && !is_complex_1;", 
              "wire can_issue_1 = can_issue_0 && dec_valid_1 && !raw_hazard_1 && !is_complex_1 && !is_ebreak_0;")

# Ensure EBREAK is always considered complex (issue to I0 only)
with open("../rtl/cpu/verim_decode_unit.v", "r") as f:
    u = f.read()
u = u.replace("assign is_complex = is_load || is_store || (opcode == 7'h67) || (opcode == 7'h6f) || (opcode == 7'h73);",
              "assign is_complex = is_load || is_store || (opcode == 7'h67) || (opcode == 7'h6f) || (opcode == 7'h73) || is_ebreak;")

with open("../rtl/cpu/verim_decode_stage.v", "w") as f:
    f.write(c)
with open("../rtl/cpu/verim_decode_unit.v", "w") as f:
    f.write(u)
