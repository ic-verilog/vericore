from rv64i_utils import *
import argparse

def test(wave=False):
    insts = [
        ADDI(1, 0, 0x55), ADDI(2, 0, 0xAA),
        AND(3, 1, 2),     OR(4, 1, 2),
        XOR(5, 1, 2),    ADDI(10, 0, 1),
        BNE(3, 0, 16),    NOP(),
        BEQ(4, 5, 8),     NOP(),
        ADDI(10, 0, 0),   EBREAK()
    ]
    generate_hex(insts)
    return run_simulation(wave=wave)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--wave", action="store_true", help="Enable waveform dumping")
    args = parser.parse_args()

    success, log = test(wave=args.wave)
    print("PASS" if success else "FAIL")
    sys.exit(0 if success else 1)
