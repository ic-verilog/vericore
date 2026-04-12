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
    

    nop
    addi x14, x14, 1


    # Success
    li x10, 0xABCDE
    ebreak
