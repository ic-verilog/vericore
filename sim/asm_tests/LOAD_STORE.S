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


    # Success
    li x10, 0xABCDE
    ebreak
