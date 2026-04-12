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


    # Success
    li x10, 0xABCDE
    ebreak
