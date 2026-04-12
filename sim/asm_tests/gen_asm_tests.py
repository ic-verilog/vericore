import os

def gen_asm(name, cases, test_dir="sim/asm_tests"):
    asm = f""".section .text
.global _start

# Helper macro for checking results
.macro CHECK_EQ reg, val, id
    li x31, \\val
    beq \\reg, x31, 1f
    li x10, \\id
    ebreak
1:
    addi x14, x14, 1
.endm

_start:
    li x10, 0
    li x14, 0
    
{cases}

    # Success
    li x10, 0xABCDE
    ebreak
"""
    if not os.path.exists(test_dir):
        os.makedirs(test_dir)
    with open(f"{test_dir}/{name}.S", "w") as f:
        f.write(asm)

def alu_imm_cases():
    return """
    addi x1, x0, 100;   CHECK_EQ x1, 100, 1
    addiw x1, x0, -1;   CHECK_EQ x1, -1, 2
    li x2, 0xFF
    andi x1, x2, 0x0F;  CHECK_EQ x1, 0x0F, 3
    ori  x1, x0, 0xF0;  CHECK_EQ x1, 0xF0, 4
    xori x1, x2, 0xFF;  CHECK_EQ x1, 0, 5
    li x2, 1
    slli x1, x2, 4;     CHECK_EQ x1, 16, 6
    slliw x1, x2, 31;   CHECK_EQ x1, 0xFFFFFFFF80000000, 7
    li x2, 0x80
    srli x1, x2, 4;     CHECK_EQ x1, 8, 8
    srliw x1, x2, 4;    CHECK_EQ x1, 8, 9
    li x2, -16
    srai x1, x2, 2;     CHECK_EQ x1, -4, 10
    sraiw x1, x2, 2;    CHECK_EQ x1, -4, 11
"""

def alu_reg_cases():
    return """
    li x1, 100; li x2, 200
    add x3, x1, x2;     CHECK_EQ x3, 300, 1
    sub x3, x2, x1;     CHECK_EQ x3, 100, 2
    li x1, 0x7FFFFFFF; li x2, 1
    addw x3, x1, x2;    CHECK_EQ x3, 0xFFFFFFFF80000000, 3
    subw x3, x0, x2;    CHECK_EQ x3, -1, 4
    li x1, 0xF0; li x2, 0x0F
    and x3, x1, x2;     CHECK_EQ x3, 0, 5
    or  x3, x1, x2;     CHECK_EQ x3, 0xFF, 6
    xor x3, x1, x1;     CHECK_EQ x3, 0, 7
    li x1, 1; li x2, 4
    sll x3, x1, x2;     CHECK_EQ x3, 16, 8
    sllw x3, x1, x2;    CHECK_EQ x3, 16, 9
    li x1, 16; li x2, 2
    srl x3, x1, x2;     CHECK_EQ x3, 4, 10
    srlw x3, x1, x2;    CHECK_EQ x3, 4, 11
    li x1, -16; li x2, 2
    sra x3, x1, x2;     CHECK_EQ x3, -4, 12
    sraw x3, x1, x2;    CHECK_EQ x3, -4, 13
"""

def load_store_cases():
    return """
    li x1, 0x90000000
    li x2, 0x1122334455667788
    sd x2, 0(x1)
    nop; nop; nop;
    ld  x3, 0(x1); nop; nop; nop; CHECK_EQ x3, 0x1122334455667788, 1
    lb  x3, 0(x1); nop; nop; nop; CHECK_EQ x3, 0xFFFFFFFFFFFFFF88, 2
    lh  x3, 0(x1); nop; nop; nop; CHECK_EQ x3, 0x7788, 3
    lw  x3, 0(x1); nop; nop; nop; CHECK_EQ x3, 0x55667788, 4
    lbu x3, 0(x1); nop; nop; nop; CHECK_EQ x3, 0x88, 5
    lhu x3, 0(x1); nop; nop; nop; CHECK_EQ x3, 0x7788, 6
    lwu x3, 0(x1); nop; nop; nop; CHECK_EQ x3, 0x55667788, 7
    li x4, 0xAA; sb x4, 8(x1); nop; nop; nop; lb x3, 8(x1); nop; nop; nop; CHECK_EQ x3, 0xFFFFFFFFFFFFFFAA, 8
    li x4, 0xBBCC; sh x4, 10(x1); nop; nop; nop; lh x3, 10(x1); nop; nop; nop; CHECK_EQ x3, 0xFFFFFFFFFFFFBBCC, 9
    li x4, 0xDEADBEEF; sw x4, 12(x1); nop; nop; nop; lw x3, 12(x1); nop; nop; nop; CHECK_EQ x3, 0xFFFFFFFFDEADBEEF, 10
    lui x5, 0x12345; CHECK_EQ x5, 0x12345000, 11
    auipc x6, 0; srli x7, x6, 28; CHECK_EQ x7, 8, 12
"""

def compare_cases():
    return """
    li x1, -10; li x2, 10
    slt x3, x1, x2;     CHECK_EQ x3, 1, 1
    slt x3, x2, x1;     CHECK_EQ x3, 0, 2
    sltu x3, x1, x2;    CHECK_EQ x3, 0, 3
    slti x3, x1, 0;     CHECK_EQ x3, 1, 4
    sltiu x3, x1, 0;    CHECK_EQ x3, 0, 5
"""

def control_cases():
    return """
    li x1, 10; li x2, 10; li x3, 20
    beq  x1, x2, 1f; li x10, 1; ebreak; 1: addi x14, x14, 1
    bne  x1, x3, 2f; li x10, 2; ebreak; 2: addi x14, x14, 1
    blt  x1, x3, 3f; li x10, 3; ebreak; 3: addi x14, x14, 1
    bge  x3, x1, 4f; li x10, 4; ebreak; 4: addi x14, x14, 1
    bltu x1, x3, 5f; li x10, 5; ebreak; 5: addi x14, x14, 1
    bgeu x3, x1, 6f; li x10, 6; ebreak; 6: addi x14, x14, 1
    jal x4, 7f; li x10, 7; ebreak; 7: addi x14, x14, 1
    # Simple jalr test
    auipc x5, 0
    addi x5, x5, 12
    jalr x4, x5, 0; li x10, 8; ebreak; 8: addi x14, x14, 1
"""

def misc_cases():
    return """
    nop
    addi x14, x14, 1
"""

test_map = {
    "ALU_IMM": alu_imm_cases(),
    "ALU_REG": alu_reg_cases(),
    "LOAD_STORE": load_store_cases(),
    "COMPARE": compare_cases(),
    "CONTROL": control_cases(),
    "MISC": misc_cases(),
}

if __name__ == "__main__":
    for name, cases in test_map.items():
        gen_asm(name, cases)
