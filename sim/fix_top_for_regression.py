import re

with open("../rtl/cpu/verim_riscv_core_top.v", "r") as f:
    c = f.read()

# Define pipe_flush for stages before EX1
c = c.replace("wire flush;", "wire flush, pipe_flush;")
c = c.replace("assign flush = branch_taken;", "assign flush = branch_taken;\n  assign pipe_flush = flush;")

# Use pipe_flush for frontend stages
c = c.replace(".flush(flush),", ".flush(pipe_flush),") # This might be too global, lets be specific

# u_f1, u_f2, u_align, u_dec
c = re.sub(r'verim_fetch1_stage u_f1 \(.*?\.flush\(flush\)', lambda m: m.group(0).replace('.flush(flush)', '.flush(pipe_flush)'), c, flags=re.DOTALL)
c = re.sub(r'verim_fetch2_stage u_f2 \(.*?\.flush\(flush\)', lambda m: m.group(0).replace('.flush(flush)', '.flush(pipe_flush)'), c, flags=re.DOTALL)
c = re.sub(r'verim_align u_align \(.*?\.flush\(flush\)', lambda m: m.group(0).replace('.flush(flush)', '.flush(pipe_flush)'), c, flags=re.DOTALL)
c = re.sub(r'verim_decode_stage u_dec \(.*?\.flush\(flush\)', lambda m: m.group(0).replace('.flush(flush)', '.flush(pipe_flush)'), c, flags=re.DOTALL)

# Ensure u_ex1 flush is 0 (already done manually but lets be sure)
c = re.sub(r'verim_ex1_stage u_ex1 \(.*?\.flush\(.*?\)', lambda m: m.group(0).replace('.flush(flush)', '.flush(1\'b0)'), c, flags=re.DOTALL)

with open("../rtl/cpu/verim_riscv_core_top.v", "w") as f:
    f.write(c)
