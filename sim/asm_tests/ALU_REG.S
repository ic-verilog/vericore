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


    # Success
    li x10, 0xABCDE
    ebreak
