import subprocess
import os
import sys

# Instruction Encoders (RV64I)
def R_TYPE(funct7, rs2, rs1, funct3, rd, opcode):
    return (funct7 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode

def I_TYPE(imm, rs1, funct3, rd, opcode):
    imm_masked = imm & 0xFFF
    return (imm_masked << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode

def S_TYPE(imm, rs2, rs1, funct3, opcode):
    imm_masked = imm & 0xFFF
    return ((imm_masked >> 5) << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | ((imm_masked & 0x1F) << 7) | opcode

def U_TYPE(imm, rd, opcode):
    imm_masked = (imm >> 12) & 0xFFFFF
    return (imm_masked << 12) | (rd << 7) | opcode

def B_TYPE(imm, rs2, rs1, funct3, opcode):
    imm_masked = imm & 0x1FFF
    imm_12 = (imm_masked >> 12) & 0x1
    imm_11 = (imm_masked >> 11) & 0x1
    imm_10_5 = (imm_masked >> 5) & 0x3F
    imm_4_1 = (imm_masked >> 1) & 0xF
    return (imm_12 << 31) | (imm_10_5 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (imm_4_1 << 8) | (imm_11 << 7) | opcode

def J_TYPE(imm, rd, opcode):
    imm_masked = imm & 0x1FFFFF
    imm_20 = (imm_masked >> 20) & 0x1
    imm_19_12 = (imm_masked >> 12) & 0xFF
    imm_11 = (imm_masked >> 11) & 0x1
    imm_10_1 = (imm_masked >> 1) & 0x3FF
    return (imm_20 << 31) | (imm_10_1 << 21) | (imm_11 << 20) | (imm_19_12 << 12) | (rd << 7) | opcode

# Common Instructions
def ADDI(rd, rs1, imm):  return I_TYPE(imm, rs1, 0x0, rd, 0x13)
def ANDI(rd, rs1, imm):  return I_TYPE(imm, rs1, 0x7, rd, 0x13)
def ORI(rd, rs1, imm):   return I_TYPE(imm, rs1, 0x6, rd, 0x13)
def XORI(rd, rs1, imm):  return I_TYPE(imm, rs1, 0x4, rd, 0x13)
def SLLI(rd, rs1, sh):   return I_TYPE(sh & 0x3F, rs1, 0x1, rd, 0x13)
def SRLI(rd, rs1, sh):   return I_TYPE(sh & 0x3F, rs1, 0x5, rd, 0x13)
def SRAI(rd, rs1, sh):   return I_TYPE(0x400 | (sh & 0x3F), rs1, 0x5, rd, 0x13)
def ADDIW(rd, rs1, imm): return I_TYPE(imm, rs1, 0x0, rd, 0x1b)
def ADD(rd, rs1, rs2):   return R_TYPE(0x00, rs2, rs1, 0x0, rd, 0x33)
def SUB(rd, rs1, rs2):   return R_TYPE(0x20, rs2, rs1, 0x0, rd, 0x33)
def SLL(rd, rs1, rs2):   return R_TYPE(0x00, rs2, rs1, 0x1, rd, 0x33)
def SRL(rd, rs1, rs2):   return R_TYPE(0x00, rs2, rs1, 0x5, rd, 0x33)
def SRA(rd, rs1, rs2):   return R_TYPE(0x20, rs2, rs1, 0x5, rd, 0x33)
def SLT(rd, rs1, rs2):   return R_TYPE(0x00, rs2, rs1, 0x2, rd, 0x33)
def SLTU(rd, rs1, rs2):  return R_TYPE(0x00, rs2, rs1, 0x3, rd, 0x33)
def AND(rd, rs1, rs2):   return R_TYPE(0x00, rs2, rs1, 0x7, rd, 0x33)
def OR(rd, rs1, rs2):    return R_TYPE(0x00, rs2, rs1, 0x6, rd, 0x33)
def XOR(rd, rs1, rs2):   return R_TYPE(0x00, rs2, rs1, 0x4, rd, 0x33)
def ADDW(rd, rs1, rs2):  return R_TYPE(0x00, rs2, rs1, 0x0, rd, 0x3b)
def SUBW(rd, rs1, rs2):  return R_TYPE(0x20, rs2, rs1, 0x0, rd, 0x3b)
def LB(rd, rs1, imm):    return I_TYPE(imm, rs1, 0x0, rd, 0x03)
def LH(rd, rs1, imm):    return I_TYPE(imm, rs1, 0x1, rd, 0x03)
def LW(rd, rs1, imm):    return I_TYPE(imm, rs1, 0x2, rd, 0x03)
def LD(rd, rs1, imm):    return I_TYPE(imm, rs1, 0x3, rd, 0x03)
def LBU(rd, rs1, imm):   return I_TYPE(imm, rs1, 0x4, rd, 0x03)
def LHU(rd, rs1, imm):   return I_TYPE(imm, rs1, 0x5, rd, 0x03)
def LWU(rd, rs1, imm):   return I_TYPE(imm, rs1, 0x6, rd, 0x03)
def SB(rs1, rs2, imm):   return S_TYPE(imm, rs2, rs1, 0x0, 0x23)
def SH(rs1, rs2, imm):   return S_TYPE(imm, rs2, rs1, 0x1, 0x23)
def SW(rs1, rs2, imm):   return S_TYPE(imm, rs2, rs1, 0x2, 0x23)
def SD(rs1, rs2, imm):   return S_TYPE(imm, rs2, rs1, 0x3, 0x23)
def BEQ(rs1, rs2, imm):  return B_TYPE(imm, rs2, rs1, 0x0, 0x63)
def BNE(rs1, rs2, imm):  return B_TYPE(imm, rs2, rs1, 0x1, 0x63)
def BLT(rs1, rs2, imm):  return B_TYPE(imm, rs2, rs1, 0x4, 0x63)
def JAL(rd, imm):        return J_TYPE(imm, rd, 0x6f)
def LUI(rd, imm):        return U_TYPE(imm, rd, 0x37)
def AUIPC(rd, imm):      return U_TYPE(imm, rd, 0x17)
def SLLIW(rd, rs1, sh):  return I_TYPE(sh & 0x1F, rs1, 0x1, rd, 0x1b)
def SRLIW(rd, rs1, sh):  return I_TYPE(sh & 0x1F, rs1, 0x5, rd, 0x1b)
def SRAIW(rd, rs1, sh):  return I_TYPE(0x400 | (sh & 0x1F), rs1, 0x5, rd, 0x1b)
def SLLW(rd, rs1, rs2):   return R_TYPE(0x00, rs2, rs1, 0x1, rd, 0x3b)
def SRLW(rd, rs1, rs2):   return R_TYPE(0x00, rs2, rs1, 0x5, rd, 0x3b)
def SRAW(rd, rs1, rs2):   return R_TYPE(0x20, rs2, rs1, 0x5, rd, 0x3b)
def SLTI(rd, rs1, imm):  return I_TYPE(imm, rs1, 0x2, rd, 0x13)
def SLTIU(rd, rs1, imm): return I_TYPE(imm, rs1, 0x3, rd, 0x13)
def JALR(rd, rs1, imm):  return I_TYPE(imm, rs1, 0x0, rd, 0x67)
def BGE(rs1, rs2, imm):  return B_TYPE(imm, rs2, rs1, 0x5, 0x63)
def BLTU(rs1, rs2, imm): return B_TYPE(imm, rs2, rs1, 0x6, 0x63)
def BGEU(rs1, rs2, imm): return B_TYPE(imm, rs2, rs1, 0x7, 0x63)
def ECALL():             return 0x00000073
def EBREAK():            return 0x00100073
def NOP():               return ADDI(0, 0, 0)

def generate_hex(instructions, filename="program.hex"):
    with open(filename, "w") as f:
        for inst in instructions:
            f.write(f"{inst:08x}\n")

def run_simulation(wave=False):
    cmd = ["./simv", "+UVM_TESTNAME=verim_test"]
    if wave:
        cmd.append("+WAVE_ON")
    
    try:
        proc = subprocess.Popen(cmd, 
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                universal_newlines=True)
        stdout, stderr = proc.communicate(timeout=15)
        if "TEST_RESULT: PASS" in stdout:
            return True, stdout
        else:
            return False, stdout
    except Exception as e:
        return False, str(e)
