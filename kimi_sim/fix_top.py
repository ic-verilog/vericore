import re

with open("../rtl/cpu/verim_riscv_core_top.v", "r") as f:
    content = f.read()

# Remove duplicate wire declarations
content = re.sub(r'  wire \[4:0\]        rf_lsu_rd_addr_0, rf_alu_rd_addr_0, rf_alu_rd_addr_1;\n  wire \[`XLEN-1:0\]  rf_lsu_rd_data_0, rf_alu_rd_data_0, rf_alu_rd_data_1;\n  wire              rf_lsu_rd_wen_0,  rf_alu_rd_wen_0,  rf_alu_rd_wen_1;\n', '', content)

# Add op_b_sel to wire declarations
content = re.sub(r'  wire             id_out_is_late_alu_0, id_out_is_late_alu_1;\n',
                 r'  wire             id_out_is_late_alu_0, id_out_is_late_alu_1;\n  wire             id_out_op_b_sel_0, id_out_op_b_sel_1;\n', content)
content = re.sub(r'  wire             ex1_out_is_late_alu_0, ex1_out_is_late_alu_1;\n',
                 r'  wire             ex1_out_is_late_alu_0, ex1_out_is_late_alu_1;\n  wire             ex1_out_op_b_sel_0, ex1_out_op_b_sel_1;\n', content)
content = re.sub(r'  wire             ex2_out_is_late_alu_0, ex2_out_is_late_alu_1;\n',
                 r'  wire             ex2_out_is_late_alu_0, ex2_out_is_late_alu_1;\n  wire             ex2_out_op_b_sel_0, ex2_out_op_b_sel_1;\n', content)
content = re.sub(r'  wire             ex3_out_is_late_alu_0, ex3_out_is_late_alu_1;\n',
                 r'  wire             ex3_out_is_late_alu_0, ex3_out_is_late_alu_1;\n  wire             ex3_out_op_b_sel_0, ex3_out_op_b_sel_1;\n', content)

# Add op_b_sel to decode instantiations
content = re.sub(r'\.id_out_is_late_alu_0\(id_out_is_late_alu_0\), \.id_out_alu_op_0\(id_out_alu_op_0\),',
                 r'.id_out_is_late_alu_0(id_out_is_late_alu_0), .id_out_op_b_sel_0(id_out_op_b_sel_0), .id_out_alu_op_0(id_out_alu_op_0),', content)
content = re.sub(r'\.id_out_is_late_alu_1\(id_out_is_late_alu_1\), \.id_out_alu_op_1\(id_out_alu_op_1\),',
                 r'.id_out_is_late_alu_1(id_out_is_late_alu_1), .id_out_op_b_sel_1(id_out_op_b_sel_1), .id_out_alu_op_1(id_out_alu_op_1),', content)

# Add op_b_sel to EX1 instantiations
content = re.sub(r'\.id_in_is_late_alu_0\(id_out_is_late_alu_0\), \.id_in_alu_op_0\(id_out_alu_op_0\),',
                 r'.id_in_is_late_alu_0(id_out_is_late_alu_0), .id_in_op_b_sel_0(id_out_op_b_sel_0), .id_in_alu_op_0(id_out_alu_op_0),', content)
content = re.sub(r'\.id_in_is_late_alu_1\(id_out_is_late_alu_1\), \.id_in_alu_op_1\(id_out_alu_op_1\),',
                 r'.id_in_is_late_alu_1(id_out_is_late_alu_1), .id_in_op_b_sel_1(id_out_op_b_sel_1), .id_in_alu_op_1(id_out_alu_op_1),', content)
content = re.sub(r'\.ex1_out_is_late_alu_0\(ex1_out_is_late_alu_0\), \.ex1_out_alu_op_0\(ex1_out_alu_op_0\),',
                 r'.ex1_out_is_late_alu_0(ex1_out_is_late_alu_0), .ex1_out_op_b_sel_0(ex1_out_op_b_sel_0), .ex1_out_alu_op_0(ex1_out_alu_op_0),', content)
content = re.sub(r'\.ex1_out_is_late_alu_1\(ex1_out_is_late_alu_1\), \.ex1_out_alu_op_1\(ex1_out_alu_op_1\),',
                 r'.ex1_out_is_late_alu_1(ex1_out_is_late_alu_1), .ex1_out_op_b_sel_1(ex1_out_op_b_sel_1), .ex1_out_alu_op_1(ex1_out_alu_op_1),', content)

# Add op_b_sel to EX2 instantiations
content = re.sub(r'\.ex1_in_is_late_alu_0\(ex1_out_is_late_alu_0\), \.ex1_in_alu_op_0\(ex1_out_alu_op_0\),',
                 r'.ex1_in_is_late_alu_0(ex1_out_is_late_alu_0), .ex1_in_op_b_sel_0(ex1_out_op_b_sel_0), .ex1_in_alu_op_0(ex1_out_alu_op_0),', content)
content = re.sub(r'\.ex1_in_is_late_alu_1\(ex1_out_is_late_alu_1\), \.ex1_in_alu_op_1\(ex1_out_alu_op_1\),',
                 r'.ex1_in_is_late_alu_1(ex1_out_is_late_alu_1), .ex1_in_op_b_sel_1(ex1_out_op_b_sel_1), .ex1_in_alu_op_1(ex1_out_alu_op_1),', content)
content = re.sub(r'\.ex2_out_is_late_alu_0\(ex2_out_is_late_alu_0\), \.ex2_out_alu_op_0\(ex2_out_alu_op_0\),',
                 r'.ex2_out_is_late_alu_0(ex2_out_is_late_alu_0), .ex2_out_op_b_sel_0(ex2_out_op_b_sel_0), .ex2_out_alu_op_0(ex2_out_alu_op_0),', content)
content = re.sub(r'\.ex2_out_is_late_alu_1\(ex2_out_is_late_alu_1\), \.ex2_out_alu_op_1\(ex2_out_alu_op_1\),',
                 r'.ex2_out_is_late_alu_1(ex2_out_is_late_alu_1), .ex2_out_op_b_sel_1(ex2_out_op_b_sel_1), .ex2_out_alu_op_1(ex2_out_alu_op_1),', content)

# Add op_b_sel to EX3 instantiations
content = re.sub(r'\.ex2_in_is_late_alu_0\(ex2_out_is_late_alu_0\), \.ex2_in_alu_op_0\(ex2_out_alu_op_0\),',
                 r'.ex2_in_is_late_alu_0(ex2_out_is_late_alu_0), .ex2_in_op_b_sel_0(ex2_out_op_b_sel_0), .ex2_in_alu_op_0(ex2_out_alu_op_0),', content)
content = re.sub(r'\.ex2_in_is_late_alu_1\(ex2_out_is_late_alu_1\), \.ex2_in_alu_op_1\(ex2_out_alu_op_1\),',
                 r'.ex2_in_is_late_alu_1(ex2_out_is_late_alu_1), .ex2_in_op_b_sel_1(ex2_out_op_b_sel_1), .ex2_in_alu_op_1(ex2_out_alu_op_1),', content)
content = re.sub(r'\.ex3_out_is_late_alu_0\(ex3_out_is_late_alu_0\), \.ex3_out_alu_op_0\(ex3_out_alu_op_0\),',
                 r'.ex3_out_is_late_alu_0(ex3_out_is_late_alu_0), .ex3_out_op_b_sel_0(ex3_out_op_b_sel_0), .ex3_out_alu_op_0(ex3_out_alu_op_0),', content)
content = re.sub(r'\.ex3_out_is_late_alu_1\(ex3_out_is_late_alu_1\), \.ex3_out_alu_op_1\(ex3_out_alu_op_1\),',
                 r'.ex3_out_is_late_alu_1(ex3_out_is_late_alu_1), .ex3_out_op_b_sel_1(ex3_out_op_b_sel_1), .ex3_out_alu_op_1(ex3_out_alu_op_1),', content)

# Add op_b_sel to EX4 instantiations
content = re.sub(r'\.ex3_in_is_late_alu_0\(ex3_out_is_late_alu_0\), \.ex3_in_alu_op_0\(ex3_out_alu_op_0\),',
                 r'.ex3_in_is_late_alu_0(ex3_out_is_late_alu_0), .ex3_in_op_b_sel_0(ex3_out_op_b_sel_0), .ex3_in_alu_op_0(ex3_out_alu_op_0),', content)
content = re.sub(r'\.ex3_in_is_late_alu_1\(ex3_out_is_late_alu_1\), \.ex3_in_alu_op_1\(ex3_out_alu_op_1\),',
                 r'.ex3_in_is_late_alu_1(ex3_out_is_late_alu_1), .ex3_in_op_b_sel_1(ex3_out_op_b_sel_1), .ex3_in_alu_op_1(ex3_out_alu_op_1),', content)

with open("../rtl/cpu/verim_riscv_core_top.v", "w") as f:
    f.write(content)
