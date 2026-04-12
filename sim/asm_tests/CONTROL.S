.section .text
.global _start

# Helper macro for checking results
.macro CHECK_EQ reg, val, id
    li x31, \val
    beq \reg, x31, 1f
    li x10, \id
    ebreak
1:
    addi x14, x14, 1
.endm

_start:
    li x10, 0
    li x14, 0
    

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


    # Success
    li x10, 0xABCDE
    ebreak
