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
    

    li x1, -10; li x2, 10
    slt x3, x1, x2;     CHECK_EQ x3, 1, 1
    slt x3, x2, x1;     CHECK_EQ x3, 0, 2
    sltu x3, x1, x2;    CHECK_EQ x3, 0, 3
    slti x3, x1, 0;     CHECK_EQ x3, 1, 4
    sltiu x3, x1, 0;    CHECK_EQ x3, 0, 5


    # Success
    li x10, 0xABCDE
    ebreak
