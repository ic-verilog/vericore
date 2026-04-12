import re

with open("../rtl/cpu/verim_ex1_stage.v", "r") as f:
    c = f.read()

# Fix opa0/opb0 selection for branches to be extremely explicit
c = re.sub(r'wire \[`XLEN-1:0\] opa0 = .*?;', 
           """wire [`XLEN-1:0] opa0 = (id_in_inst_0[6:0] == 7'h17 || id_in_inst_0[6:0] == 7'h6f || id_in_inst_0[6:0] == 7'h67) ? id_in_pc_0 :
                          (id_in_inst_0[6:0] == 7'h37) ? 64'b0 : 
                          (id_in_inst_0[6:0] == 7'h63) ? fwd_rs1_0 : fwd_rs1_0;""", c)

c = re.sub(r'wire \[`XLEN-1:0\] opb0 = .*?;', 
           """wire [`XLEN-1:0] opb0 = (id_in_inst_0[6:0] == 7'h6f || id_in_inst_0[6:0] == 7'h67) ? 64'd4 :
                          (id_in_inst_0[6:0] == 7'h13 || id_in_inst_0[6:0] == 7'h1b || id_in_inst_0[6:0] == 7'h37 || id_in_inst_0[6:0] == 7'h17 || id_in_is_load_0 || id_in_is_store_0) ? id_in_imm_0 : 
                          (id_in_inst_0[6:0] == 7'h63) ? fwd_rs2_0 : fwd_rs2_0;""", c)

with open("../rtl/cpu/verim_ex1_stage.v", "w") as f:
    f.write(c)
