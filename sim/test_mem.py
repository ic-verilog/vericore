from rv64i_utils import *

def test():
    insts = [
        LUI(1, 0x90000000), ADDI(2, 0, 0x12),
        SB(1, 2, 0),       NOP(),
        NOP(),             NOP(),
        LBU(3, 1, 0),      NOP(),
        NOP(),             NOP(),
        BNE(2, 3, 12),     ADDI(10, 0, 0),
        EBREAK(),          NOP(),
        ADDI(10, 0, 1),    EBREAK()
    ]
    generate_hex(insts)
    return run_simulation()

if __name__ == "__main__":
    success, log = test()
    print("PASS" if success else "FAIL")
    sys.exit(0 if success else 1)
