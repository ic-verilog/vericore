import re

with open("../rtl/cpu/verim_decode_stage.v", "r") as f:
    c = f.read()

# Change if2_in_pc to separate pc_0 and pc_1
c = c.replace("input  wire [`XLEN-1:0]  if2_in_pc,", "input  wire [`XLEN-1:0]  if2_in_pc_0,\n  input  wire [`XLEN-1:0]  if2_in_pc_1,")

# Update pipeline register logic to use separate PCs
c = re.sub(r'id_out_pc_0 <= if2_in_pc;', "id_out_pc_0 <= if2_in_pc_0;", c)
c = re.sub(r'id_out_pc_1 <= if2_in_pc \+ 4;', "id_out_pc_1 <= if2_in_pc_1;", c)

with open("../rtl/cpu/verim_decode_stage.v", "w") as f:
    f.write(c)
