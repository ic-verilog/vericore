import os, subprocess, sys
from rv64i_utils import *

def run_test():
    # Linear test code
    test_code = [
        ADDI(10, 0, 0),      # x10 = 0 (Failure counter)
        LUI(1, 0x90000000),  # x1 = 0x90000000 (DCCM Base)
        
        # --- 1. Basic Store/Load (SD/LD) ---
        ADDI(2, 0, 0x123),
        SD(1, 2, 0),         # [x1] = 0x123
        LD(3, 1, 0),         # x3 = [x1]
        ADDI(4, 0, 0x123),
        BNE(3, 4, 40*4),     # Jump to FAIL if error
        
        # --- 2. Word Store/Load (SW/LW/LWU) ---
        LUI(2, 0xABCDE000),
        ADDI(2, 2, 0x789),   # x2 = 0xFFFFFFFFABCDE789 (sign extended)
        SW(1, 2, 8),         # [x1+8] = 0xABCDE789
        LW(3, 1, 8),         # x3 = sign_ext(0xABCDE789)
        # Expected: 0xFFFFFFFFABCDE789
        BNE(3, 2, 35*4),
        LWU(3, 1, 8),        # x3 = zero_ext(0xABCDE789)
        # Expected: 0x00000000ABCDE789
        SRLI(4, 2, 32),      # Clear high bits
        SLLI(4, 4, 32),      # Shift back (not needed if we just mask)
        # Better: mask
        LUI(4, 0xABCDE000),
        ADDI(4, 4, 0x789),
        SLLI(4, 4, 32),
        SRLI(4, 4, 32),      # x4 = 0x00000000ABCDE789
        BNE(3, 4, 28*4),

        # --- 3. Halfword Store/Load (SH/LH/LHU) ---
        ADDI(2, 0, 0x55AA),
        ADDI(2, 2, 0x000),   # x2 = 0x55AA
        SH(1, 2, 16),        # [x1+16] = 0x55AA
        LHU(3, 1, 16),       # x3 = 0x55AA
        BNE(3, 2, 24*4),
        
        ADDI(2, 0, -1),      # x2 = 0xFF...FF
        SH(1, 2, 18),        # [x1+18] = 0xFFFF
        LH(3, 1, 18),        # x3 = 0xFF...FF
        BNE(3, 2, 21*4),

        # --- 4. Byte Store/Load (SB/LB/LBU) ---
        ADDI(2, 0, 0xA5),
        SB(1, 2, 24),        # [x1+24] = 0xA5
        LBU(3, 1, 24),       # x3 = 0xA5
        BNE(3, 2, 18*4),
        LB(3, 1, 24),        # x3 = 0xFF...A5
        ADDI(4, 0, -91),     # 0xA5 as signed 8-bit is -91
        BNE(3, 4, 16*4),

        # --- 5. Offset tests ---
        ADDI(2, 0, 0x77),
        SB(1, 2, 100),       # Positive offset
        LBU(3, 1, 100),
        BNE(3, 2, 13*4),
        
        ADDI(5, 1, 200),     # x5 = Base + 200
        ADDI(2, 0, 0x88),
        SB(5, 2, -50),       # Negative offset: Base + 150
        LBU(3, 1, 150),
        BNE(3, 2, 10*4),

        # --- 6. LUI/AUIPC ---
        LUI(3, 0x12345000),  # x3 = 0x12345000
        # generate_hex puts this at a certain PC.
        # Let's verify LUI result directly
        LUI(4, 0x12345000),
        BNE(3, 4, 7*4),
        
        AUIPC(3, 0x00001000), # x3 = PC + 0x1000
        # Current PC should be around 0x80000000 + instructions*4
        # Instruction index is approx 45. PC ~ 0x800000B4.
        # But instead of hardcoding PC, let's verify AUIPC by relative diff
        AUIPC(4, 0x00001000), # x4 = (PC+4) + 0x1000
        ADDI(4, 4, -4),       # x4 = PC + 0x1000
        BNE(3, 4, 3*4),

        # SUCCESS
        ADDI(10, 0, 0),
        EBREAK(),
        
        # FAIL
        ADDI(10, 0, 1),
        EBREAK()
    ]
    
    print("Compiling RTL...")
    subprocess.run(["make", "compile"], cwd=".", stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    
    generate_hex(test_code)
    print("Checking program.hex...")
    with open("program.hex", "r") as f:
        print(f.read()[:50])
    
    print("Running Basic Memory test simulation...")
    
    simv_path = os.path.abspath("simv")
    cmd = [simv_path, "+UVM_TESTNAME=verim_test"]
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True)
    stdout, stderr = proc.communicate(timeout=20)
    
    if "TEST_RESULT: PASS" in stdout:
        print("BASIC MEMORY TEST: PASS")
    else:
        print("BASIC MEMORY TEST: FAIL")
        for line in stdout.split('\n'):
            if "TEST_RESULT" in line or "[RF]" in line:
                print(line)

if __name__ == "__main__":
    run_test()
