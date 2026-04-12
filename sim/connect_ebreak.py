import re

with open("../rtl/cpu/verim_riscv_core_top.v", "r") as f:
    c = f.read()

# u_dec
c = c.replace(".id_out_op_b_sel_0(id_out_op_b_sel_0),", ".id_out_op_b_sel_0(id_out_op_b_sel_0), .id_out_is_ebreak_0(id_out_is_ebreak_0),")
c = c.replace(".id_out_op_b_sel_1(id_out_op_b_sel_1),", ".id_out_op_b_sel_1(id_out_op_b_sel_1), .id_out_is_ebreak_1(id_out_is_ebreak_1),")

# u_ex1
c = c.replace(".id_in_op_b_sel_0(id_out_op_b_sel_0),", ".id_in_op_b_sel_0(id_out_op_b_sel_0), .id_in_is_ebreak_0(id_out_is_ebreak_0),")
c = c.replace(".id_in_op_b_sel_1(id_out_op_b_sel_1),", ".id_in_op_b_sel_1(id_out_op_b_sel_1), .id_in_is_ebreak_1(id_out_is_ebreak_1),")
c = c.replace(".ex1_out_op_b_sel_0(ex1_out_op_b_sel_0),", ".ex1_out_op_b_sel_0(ex1_out_op_b_sel_0), .ex1_out_is_ebreak_0(ex1_out_is_ebreak_0),")
c = c.replace(".ex1_out_op_b_sel_1(ex1_out_op_b_sel_1),", ".ex1_out_op_b_sel_1(ex1_out_op_b_sel_1), .ex1_out_is_ebreak_1(ex1_out_is_ebreak_1),")

# u_ex2
c = c.replace(".ex1_in_op_b_sel_0(ex1_out_op_b_sel_0),", ".ex1_in_op_b_sel_0(ex1_out_op_b_sel_0), .ex1_in_is_ebreak_0(ex1_out_is_ebreak_0),")
c = c.replace(".ex1_in_op_b_sel_1(ex1_out_op_b_sel_1),", ".ex1_in_op_b_sel_1(ex1_out_op_b_sel_1), .ex1_in_is_ebreak_1(ex1_out_is_ebreak_1),")
c = c.replace(".ex2_out_op_b_sel_0(ex2_out_op_b_sel_0),", ".ex2_out_op_b_sel_0(ex2_out_op_b_sel_0), .ex2_out_is_ebreak_0(ex2_out_is_ebreak_0),")
c = c.replace(".ex2_out_op_b_sel_1(ex2_out_op_b_sel_1),", ".ex2_out_op_b_sel_1(ex2_out_op_b_sel_1), .ex2_out_is_ebreak_1(ex2_out_is_ebreak_1),")

# u_ex3
c = c.replace(".ex2_in_op_b_sel_0(ex2_out_op_b_sel_0),", ".ex2_in_op_b_sel_0(ex2_out_op_b_sel_0), .ex2_in_is_ebreak_0(ex2_out_is_ebreak_0),")
c = c.replace(".ex2_in_op_b_sel_1(ex2_out_op_b_sel_1),", ".ex2_in_op_b_sel_1(ex2_out_op_b_sel_1), .ex2_in_is_ebreak_1(ex2_out_is_ebreak_1),")
c = c.replace(".ex3_out_op_b_sel_0(ex3_out_op_b_sel_0),", ".ex3_out_op_b_sel_0(ex3_out_op_b_sel_0), .ex3_out_is_ebreak_0(ex3_out_is_ebreak_0),")
c = c.replace(".ex3_out_op_b_sel_1(ex3_out_op_b_sel_1),", ".ex3_out_op_b_sel_1(ex3_out_op_b_sel_1), .ex3_out_is_ebreak_1(ex3_out_is_ebreak_1),")

# u_ex4
c = c.replace(".ex3_in_op_b_sel_0(ex3_out_op_b_sel_0),", ".ex3_in_op_b_sel_0(ex3_out_op_b_sel_0), .ex3_in_is_ebreak_0(ex3_out_is_ebreak_0),")
c = c.replace(".ex3_in_op_b_sel_1(ex3_out_op_b_sel_1),", ".ex3_in_op_b_sel_1(ex3_out_op_b_sel_1), .ex3_in_is_ebreak_1(ex3_out_is_ebreak_1),")
c = c.replace(".ex4_out_is_load_0(ex4_out_is_load_0),", ".ex4_out_is_load_0(ex4_out_is_load_0), .ex4_out_is_ebreak_0(ex4_out_is_ebreak_0),")
c = c.replace(".ex4_out_valid_1(ex4_out_valid_1)", ".ex4_out_valid_1(ex4_out_valid_1), .ex4_out_is_ebreak_1(ex4_out_is_ebreak_1)")

# u_lsu
c = c.replace(".ex4_in_is_store_0(ex4_out_is_store_0),", ".ex4_in_is_store_0(ex4_out_is_store_0), .ex4_in_is_ebreak_0(ex4_out_is_ebreak_0),")
c = c.replace(".ex4_in_valid_1(ex4_out_valid_1),", ".ex4_in_valid_1(ex4_out_valid_1), .ex4_in_is_ebreak_1(ex4_out_is_ebreak_1),")
c = c.replace(".lsu_out_is_load_0(lsu_out_is_load_0),", ".lsu_out_is_load_0(lsu_out_is_load_0), .lsu_out_is_ebreak_0(lsu_out_is_ebreak_0), .lsu_out_is_ebreak_1(lsu_out_is_ebreak_1),")

# u_wb
c = c.replace(".lsu_in_valid_0(lsu_out_valid_0),", ".lsu_in_valid_0(lsu_out_valid_0), .lsu_in_is_ebreak_0(lsu_out_is_ebreak_0),")
c = c.replace(".lsu_in_valid_1(lsu_out_valid_1),", ".lsu_in_valid_1(lsu_out_valid_1), .lsu_in_is_ebreak_1(lsu_out_is_ebreak_1),")
c = c.replace(".rf_rd_wen_1(rf_rd_wen_1)", ".rf_rd_wen_1(rf_rd_wen_1), .halt(halt)")

# Handle halt in stall logic
c = c.replace("assign stall = (dmem_req_valid || dmem_req_pending) && !dmem_rvalid;", "assign stall = ((dmem_req_valid || dmem_req_pending) && !dmem_rvalid) || halt;")

with open("../rtl/cpu/verim_riscv_core_top.v", "w") as f:
    f.write(c)
