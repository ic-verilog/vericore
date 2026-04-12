# LB Directed Test Assembly
# Purpose: Validate functional correctness of LB instruction (Sign-Extended Load Byte)
# Target: RV64I

.section .text
.global _start
_start:
    # Initialize data memory: 0x90000000 = 0x80, 0x90000001 = 0x7F
    # Note: TB memory model maps 0x90000000 for data
    li      t0, 0x90000000
    li      t1, 0x7F80
    sd      t1, 0(t0)

    # Test 1: LB from 0x90000000 (0x80), sign-extended to 0xFFFFFFFFFFFFFF80
    lb      t2, 0(t0)
    li      t3, 0xFFFFFFFFFFFFFF80
    bne     t2, t3, fail

    # Test 2: LB from 0x90000001 (0x7F), sign-extended to 0x000000000000007F
    lb      t4, 1(t0)
    li      t5, 0x7F
    bne     t4, t5, fail

    # All tests passed
    j       pass

fail:
    li      a0, 1       # Non-zero = test failed
    j       end
pass:
    li      a0, 0       # Zero = test passed
end:
    ebreak              # Trigger end of simulation (or use a CSR write)
    j       end
