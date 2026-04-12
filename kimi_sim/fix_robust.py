import re

with open("../rtl/cpu/verim_decode_stage.v", "r") as f:
    c = f.read()

# Use regex to find can_issue_1 assignment and add !is_ebreak_0
c = re.sub(r'(wire\s+can_issue_1\s*=\s*can_issue_0\s*&&\s*dec_valid_1\s*&&\s*!raw_hazard_1\s*&&\s*!is_complex_1)(;)', 
           r'\1 && !is_ebreak_0\2', c)

with open("../rtl/cpu/verim_decode_stage.v", "w") as f:
    f.write(c)

with open("../rtl/cpu/verim_decode_unit.v", "r") as f:
    u = f.read()

# Ensure EBREAK is always considered complex
u = re.sub(r'(assign\s+is_complex\s*=\s*is_load\s*\|\|\s*is_store\s*\|\|\s*\(opcode\s*==\s*7\x27h67\)\s*\|\|\s*\(opcode\s*==\s*7\x27h6f\)\s*\|\|\s*\(opcode\s*==\s*7\x27h73\))(;)',
           r'\1 || is_ebreak\2', u)

with open("../rtl/cpu/verim_decode_unit.v", "w") as f:
    f.write(u)
