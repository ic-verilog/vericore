import re

with open("../rtl/cpu/verim_riscv_core_top.v", "r") as f:
    content = f.read()

# Update Register File Interface wires
content = re.sub(r'  wire \[4:0\]        rf_lsu_rd_addr_0;\n  wire \[`XLEN-1:0\]  rf_lsu_rd_data_0;\n  wire              rf_lsu_rd_wen_0;\n  wire \[4:0\]        rf_alu_rd_addr_0, rf_alu_rd_addr_1;\n  wire \[`XLEN-1:0\]  rf_alu_rd_data_0, rf_alu_rd_data_1;\n  wire              rf_alu_rd_wen_0,  rf_alu_rd_wen_1;',
                 r'  wire [4:0]        rf_rd_addr_0, rf_rd_addr_1;\n  wire [`XLEN-1:0]  rf_rd_data_0, rf_rd_data_1;\n  wire              rf_rd_wen_0,  rf_rd_wen_1;', content)

# Update Scoreboard instantiation
content = re.sub(r'\.wb_rd_0\(rf_alu_rd_addr_0\), \.wb_wen_0\(rf_alu_rd_wen_0 \| rf_lsu_rd_wen_0\), \.wb_valid_0\(lsu_out_valid_0\),',
                 r'.wb_rd_0(rf_rd_addr_0), .wb_wen_0(rf_rd_wen_0), .wb_valid_0(lsu_out_valid_0),', content)
content = re.sub(r'\.wb_rd_1\(rf_alu_rd_addr_1\), \.wb_wen_1\(rf_alu_rd_wen_1\), \.wb_valid_1\(lsu_out_valid_1\),',
                 r'.wb_rd_1(rf_rd_addr_1), .wb_wen_1(rf_rd_wen_1), .wb_valid_1(lsu_out_valid_1),', content)

# Update EX1 forwarding inputs
content = re.sub(r'\.i0_e5_rd\(rf_alu_rd_addr_0\), \.i0_e5_data\(rf_alu_rd_data_0\), \.i0_e5_wen\(rf_alu_rd_wen_0\),',
                 r'.i0_e5_rd(rf_rd_addr_0), .i0_e5_data(rf_rd_data_0), .i0_e5_wen(rf_rd_wen_0),', content)
content = re.sub(r'\.i1_e5_rd\(rf_alu_rd_addr_1\), \.i1_e5_data\(rf_alu_rd_data_1\), \.i1_e5_wen\(rf_alu_rd_wen_1\),',
                 r'.i1_e5_rd(rf_rd_addr_1), .i1_e5_data(rf_rd_data_1), .i1_e5_wen(rf_rd_wen_1),', content)

# Update RF instantiation
content = re.sub(r'\.lsu_rd_addr_0\(rf_lsu_rd_addr_0\), \.lsu_rd_data_0\(rf_lsu_rd_data_0\), \.lsu_rd_wen_0\(rf_lsu_rd_wen_0\),\n    \.alu_rd_addr_0\(rf_alu_rd_addr_0\), \.alu_rd_data_0\(rf_alu_rd_data_0\), \.alu_rd_wen_0\(rf_alu_rd_wen_0\),\n    \.alu_rd_addr_1\(rf_alu_rd_addr_1\), \.alu_rd_data_1\(rf_alu_rd_data_1\), \.alu_rd_wen_1\(rf_alu_rd_wen_1\)',
                 r'.rd_addr_0(rf_rd_addr_0), .rd_data_0(rf_rd_data_0), .rd_wen_0(rf_rd_wen_0),\n    .rd_addr_1(rf_rd_addr_1), .rd_data_1(rf_rd_data_1), .rd_wen_1(rf_rd_wen_1)', content)

# Update WB instantiation
content = re.sub(r'\.rf_lsu_rd_addr_0\(rf_lsu_rd_addr_0\), \.rf_lsu_rd_data_0\(rf_lsu_rd_data_0\), \.rf_lsu_rd_wen_0\(rf_lsu_rd_wen_0\),\n    \.rf_alu_rd_addr_0\(rf_alu_rd_addr_0\), \.rf_alu_rd_data_0\(rf_alu_rd_data_0\), \.rf_alu_rd_wen_0\(rf_alu_rd_wen_0\),\n    \.rf_alu_rd_addr_1\(rf_alu_rd_addr_1\), \.rf_alu_rd_data_1\(rf_alu_rd_data_1\), \.rf_alu_rd_wen_1\(rf_alu_rd_wen_1\)',
                 r'.rf_rd_addr_0(rf_rd_addr_0), .rf_rd_data_0(rf_rd_data_0), .rf_rd_wen_0(rf_rd_wen_0),\n    .rf_rd_addr_1(rf_rd_addr_1), .rf_rd_data_1(rf_rd_data_1), .rf_rd_wen_1(rf_rd_wen_1)', content)

with open("../rtl/cpu/verim_riscv_core_top.v", "w") as f:
    f.write(content)
