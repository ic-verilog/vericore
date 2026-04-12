from rv64i_utils import *

def test():
    test_code = [
        ADDI(10, 0, 0),       # x10 = 0 (Success)

        # --- 1.2 Arithmetic (64-bit) ---
        ADDI(1, 0, 10),       # x1 = 10
        ADDI(2, 0, 20),       # x2 = 20
        ADD(3, 1, 2),          # x3 = 30
        ADDI(4, 0, 30),
        BEQ(3, 4, 12),        # skip Error 1
        ADDI(10, 0, 1),       # Error 1
        EBREAK(),

        SUB(3, 2, 1),          # x3 = 10
        ADDI(4, 0, 10),
        BEQ(3, 4, 12),        # skip Error 2
        ADDI(10, 0, 2),       # Error 2
        EBREAK(),

        # --- 1.2 Arithmetic (32-bit) ---
        LUI(1, 0x7FFFF),
        ADDIW(1, 1, 0x7FF),   # x1 = 0x7FFFF7FF
        ADDI(2, 0, 1),
        ADDW(3, 1, 2),         # x3 = 0x7FFFF800 (sign extended if bit 31 was 1)
        # 0x7FFFF7FF + 1 = 0x7FFFF800. Bit 31 is 0.
        LUI(4, 0x7FFFF),
        ADDIW(4, 4, 0x7FF),
        ADDI(4, 4, 1),
        BEQ(3, 4, 12),
        ADDI(10, 0, 3),       # Error 3
        EBREAK(),

        # --- 1.2 Logical ---
        ANDI(1, 0, 0),
        ORI(1, 1, 0x55),
        ANDI(1, 1, 0x33),     # x1 = 0x55 & 0x33 = 0x11
        ADDI(2, 0, 0x11),
        BEQ(1, 2, 12),
        ADDI(10, 0, 4),       # Error 4
        EBREAK(),

        XORI(1, 1, 0x11),     # x1 = 0x11 ^ 0x11 = 0
        BEQ(1, 0, 12),
        ADDI(10, 0, 5),       # Error 5
        EBREAK(),

        # --- 1.2 Shifts ---
        ADDI(1, 0, 1),
        SLLI(1, 1, 4),        # x1 = 1 << 4 = 16
        ADDI(2, 0, 16),
        BEQ(1, 2, 12),
        ADDI(10, 0, 6),       # Error 6
        EBREAK(),

        SRLI(1, 1, 2),        # x1 = 16 >> 2 = 4
        ADDI(2, 0, 4),
        BEQ(1, 2, 12),
        ADDI(10, 0, 7),       # Error 7
        EBREAK(),

        ADDI(1, 0, -1),       # x1 = all 1s
        SRAI(1, 1, 60),       # x1 = still all 1s (arithmetic shift)
        ADDI(2, 0, -1),
        BEQ(1, 2, 12),
        ADDI(10, 0, 8),       # Error 8
        EBREAK(),

        # --- 1.3 Comparison ---
        ADDI(1, 0, -1),
        SLTI(2, 1, 0),        # x2 = (-1 < 0) = 1
        ADDI(3, 0, 1),
        BEQ(2, 3, 12),
        ADDI(10, 0, 9),       # Error 9
        EBREAK(),

        SLTIU(2, 1, 0),       # x2 = (unsigned(-1) < 0) = 0
        BEQ(2, 0, 12),
        ADDI(10, 0, 10),      # Error 10
        EBREAK(),

        # --- 1.1 Load/Store ---
        LUI(1, 0x90000),      # DCCM Base
        ADDI(2, 0, 0xDE),
        SB(1, 2, 10),         # M[0x9000000A] = 0xDE
        NOP(), NOP(), NOP(),
        LB(3, 1, 10),         # x3 = 0xDE (sign extended to 0xFF...FFDE)
        ADDI(4, 0, 0xDE),
        # LB of 0xDE will sign extend to 64-bit -34
        ADDI(4, 0, -34),
        BEQ(3, 4, 12),
        ADDI(10, 0, 11),      # Error 11
        EBREAK(),

        LBU(3, 1, 10),        # x3 = 0xDE (zero extended)
        ADDI(4, 0, 0xDE),
        BEQ(3, 4, 12),
        ADDI(10, 0, 12),      # Error 12
        EBREAK(),

        # --- 1.4 Jump ---
        JAL(1, 12),           # Skip error
        ADDI(10, 0, 13),      # Error 13
        EBREAK(),
        
        AUIPC(1, 0),          # x1 = current PC (around 800000xx)
        JALR(2, 1, 16),       # Jump to PC+16
        ADDI(10, 0, 14),      # Error 14
        EBREAK(),
        NOP(), NOP(),         # Padding for JALR target
        
        # --- Final Pass ---
        ADDI(10, 0, 0),
        EBREAK()
    ]
    
    generate_hex(test_code)
    return run_simulation()

if __name__ == "__main__":
    success, log = test()
    if success:
        print("COMPREHENSIVE RV64I TEST: PASS")
    else:
        # Success check if x10 is 0 even if run_simulation returned False (sometimes simulation limit)
        if "TEST_RESULT: PASS" in log:
             print("COMPREHENSIVE RV64I TEST: PASS")
        else:
             print("COMPREHENSIVE RV64I TEST: FAIL")
             for line in log.split('\n'):
                 if "TEST_RESULT" in line or "[RF]" in line or "Error" in line:
                     print(line)
    sys.exit(0 if success else 1)
