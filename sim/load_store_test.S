.section .text
.global _start

_start:
    # x10 is failure counter. Initialize to 0.
    li x10, 0
    li x1, 0x90000000      # DCCM Base

    # --- 1. SD / LD (64-bit) ---
    li x2, 0x1234567887654321
    sd x2, 0(x1)
    ld x3, 0(x1)
    beq x2, x3, 1f
    addi x10, x10, 1       # Fail bit 0
1:

    # --- 2. LW / LWU (32-bit) ---
    # We store 64-bit, then load 32-bit.
    li x2, 0xAAAA555512345678
    sd x2, 8(x1)
    lw x3, 8(x1)           # Should be 0x0000000012345678 (sign extended if MSB is 1)
    li x4, 0x12345678
    beq x3, x4, 1f
    addi x10, x10, 2       # Fail bit 1
1:
    lwu x3, 8(x1)          # Should be 0x0000000012345678
    beq x3, x4, 1f
    addi x10, x10, 4       # Fail bit 2
1:

    # --- 3. LH / LHU (16-bit) ---
    lh x3, 8(x1)           # Should be 0x5678
    li x4, 0x5678
    beq x3, x4, 1f
    addi x10, x10, 8       # Fail bit 3
1:
    lhu x3, 8(x1)
    beq x3, x4, 1f
    addi x10, x10, 16      # Fail bit 4
1:

    # --- 4. LB / LBU (8-bit) ---
    lb x3, 8(x1)           # Should be 0x78
    li x4, 0x78
    beq x3, x4, 1f
    addi x10, x10, 32      # Fail bit 5
1:
    lbu x3, 8(x1)
    beq x3, x4, 1f
    addi x10, x10, 64      # Fail bit 6
1:

    # --- 5. LUI ---
    lui x3, 0xABCDE        # x3 = 0xFFFFFFFFABCDE000
    li x4, 0xFFFFFFFFABCDE000
    beq x3, x4, 1f
    addi x10, x10, 128     # Fail bit 7
1:

    # --- 6. AUIPC ---
1:  auipc x3, 0x1          # x3 = PC1 + 0x1000
2:  auipc x4, 0x1          # x4 = PC2 + 0x1000 = (PC1 + 4) + 0x1000
    addi x4, x4, -4        # x4 = PC1 + 0x1000
    beq x3, x4, 1f
    addi x10, x10, 256     # Fail bit 8
1:

    # End test
    ebreak
    j .
