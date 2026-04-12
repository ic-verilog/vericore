import os, subprocess

# RV64I Opcodes
OP_IMM = 0x13; OP = 0x33; LUI_OP = 0x37; BRANCH_OP = 0x63; SYSTEM_OP = 0x73

def R_type(o, f3, f7, rd, r1, r2): return ((f7 & 0x7F) << 25) | ((r2 & 0x1F) << 20) | ((r1 & 0x1F) << 15) | ((f3 & 0x7) << 12) | ((rd & 0x1F) << 7) | (o & 0x7F)
def I_type(o, f3, rd, r1, imm): return ((imm & 0xFFF) << 20) | ((r1 & 0x1F) << 15) | ((f3 & 0x7) << 12) | ((rd & 0x1F) << 7) | (o & 0x7F)
def B_type(o, f3, r1, r2, imm): 
    imm_val = imm & 0x1FFF
    b12 = (imm_val >> 12) & 0x1
    b11 = (imm_val >> 11) & 0x1
    b10_5 = (imm_val >> 5) & 0x3F
    b4_1 = (imm_val >> 1) & 0xF
    return (b12 << 31) | (b10_5 << 25) | ((r2 & 0x1F) << 20) | ((r1 & 0x1F) << 15) | ((f3 & 0x7) << 12) | (b4_1 << 8) | (b11 << 7) | (o & 0x7F)
def U_type(o, rd, imm): return (imm & 0xFFFFF000) | ((rd & 0x1F) << 7) | (o & 0x7F)

ADDI = lambda rd, rs1, imm: I_type(OP_IMM, 0x0, rd, rs1, imm)
ADD  = lambda rd, rs1, rs2: R_type(OP, 0x0, 0x00, rd, rs1, rs2)
BEQ  = lambda rs1, rs2, imm: B_type(BRANCH_OP, 0x0, rs1, rs2, imm)
BNE  = lambda rs1, rs2, imm: B_type(BRANCH_OP, 0x1, rs1, rs2, imm)
LUI  = lambda rd, imm: U_type(LUI_OP, rd, imm << 12)
EBREAK = lambda: I_type(SYSTEM_OP, 0x0, 0, 0, 1)
NOP = lambda: ADDI(0, 0, 0)

# Very robust sequence with plenty of NOPs to avoid any dual-issue/hazard edge cases
code = [
    LUI(1, 0), ADDI(1, 1, 10), NOP(), NOP(), NOP(), NOP(), # x1 = 10
    LUI(2, 0), ADDI(2, 2, 15), NOP(), NOP(), NOP(), NOP(), # x2 = 15
    ADD(3, 1, 2), NOP(), NOP(), NOP(), NOP(),              # x3 = 25
    LUI(4, 0), ADDI(4, 4, 25), NOP(), NOP(), NOP(), NOP(), # x4 = 25
    BNE(3, 4, 24), NOP(), NOP(), NOP(), NOP(),             # If 25 != 25, jump 24 bytes
    ADDI(10, 0, 0), NOP(), NOP(), NOP(), EBREAK(),         # PASS
    ADDI(10, 0, 1), NOP(), NOP(), NOP(), EBREAK()          # FAIL (offset 24 from BNE)
]

def assemble_to_hex(instructions):
    hex_code = ""
    for i in range(0, len(instructions), 2):
        if i + 1 < len(instructions): hex_code += f"{instructions[i+1] & 0xFFFFFFFF:08x}{instructions[i] & 0xFFFFFFFF:08x}\n"
        else: hex_code += f"00000013{instructions[i] & 0xFFFFFFFF:08x}\n"
    return hex_code

with open("program.hex", "w") as f: f.write(assemble_to_hex(code))
res = subprocess.run(["./simv"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True)
if "TEST_RESULT: PASS" in res.stdout:
    print("ADD TEST: PASS")
else:
    print("ADD TEST: FAIL")
    print(res.stdout)
