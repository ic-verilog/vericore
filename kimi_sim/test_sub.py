from rv64i_utils import *

def test():
    insts = [
        ADDI(1, 0, 50), ADDI(2, 0, 20),
        NOP(), NOP(),
        SUB(3, 1, 2),   ADDI(4, 0, 30),
        NOP(), NOP(),
        BNE(3, 4, 16),  ADDI(10, 0, 0),
        EBREAK(),       NOP(),
        ADDI(10, 0, 1), EBREAK()
    ]
    generate_hex(insts)
    return run_simulation()

if __name__ == "__main__":
    success, log = test()
    print("PASS" if success else "FAIL")
    sys.exit(0 if success else 1)
