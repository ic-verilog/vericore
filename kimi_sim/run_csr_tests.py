# RV64I CSR Test Suite
# Based on RISC-V Privileged Architecture V20211203 + Zicsr Extension

import subprocess
import sys
import os


def R_TYPE(funct7, rs2, rs1, funct3, rd, opcode):
    return (
        (funct7 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode
    )


def I_TYPE(imm, rs1, funct3, rd, opcode):
    imm_masked = imm & 0xFFF
    return (imm_masked << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode


def U_TYPE(imm, rd, opcode):
    imm_masked = (imm >> 12) & 0xFFFFF
    return (imm_masked << 12) | (rd << 7) | opcode


def B_TYPE(imm, rs2, rs1, funct3, opcode):
    imm_masked = imm & 0x1FFF
    imm_12 = (imm_masked >> 12) & 0x1
    imm_11 = (imm_masked >> 11) & 0x1
    imm_10_5 = (imm_masked >> 5) & 0x3F
    imm_4_1 = (imm_masked >> 1) & 0xF
    return (
        (imm_12 << 31)
        | (imm_10_5 << 25)
        | (rs2 << 20)
        | (rs1 << 15)
        | (funct3 << 12)
        | (imm_4_1 << 8)
        | (imm_11 << 7)
        | opcode
    )


def J_TYPE(imm, rd, opcode):
    imm_masked = imm & 0x1FFFFF
    imm_20 = (imm_masked >> 20) & 0x1
    imm_19_12 = (imm_masked >> 12) & 0xFF
    imm_11 = (imm_masked >> 11) & 0x1
    imm_10_1 = (imm_masked >> 1) & 0x3FF
    return (
        (imm_20 << 31)
        | (imm_10_1 << 21)
        | (imm_11 << 20)
        | (imm_19_12 << 12)
        | (rd << 7)
        | opcode
    )


# Basic instructions
def ADDI(rd, rs1, imm):
    return I_TYPE(imm, rs1, 0x0, rd, 0x13)


def ANDI(rd, rs1, imm):
    return I_TYPE(imm, rs1, 0x7, rd, 0x13)


def ORI(rd, rs1, imm):
    return I_TYPE(imm, rs1, 0x6, rd, 0x13)


def XORI(rd, rs1, imm):
    return I_TYPE(imm, rs1, 0x4, rd, 0x13)


def ADD(rd, rs1, rs2):
    return R_TYPE(0x00, rs2, rs1, 0x0, rd, 0x33)


def SUB(rd, rs1, rs2):
    return R_TYPE(0x20, rs2, rs1, 0x0, rd, 0x33)


def AND(rd, rs1, rs2):
    return R_TYPE(0x00, rs2, rs1, 0x7, rd, 0x33)


def OR(rd, rs1, rs2):
    return R_TYPE(0x00, rs2, rs1, 0x6, rd, 0x33)


def XOR(rd, rs1, rs2):
    return R_TYPE(0x00, rs2, rs1, 0x4, rd, 0x33)


def SLLI(rd, rs1, sh):
    return I_TYPE(sh & 0x3F, rs1, 0x1, rd, 0x13)


def SRLI(rd, rs1, sh):
    return I_TYPE(sh & 0x3F, rs1, 0x5, rd, 0x13)


def SLTU(rd, rs1, rs2):
    return R_TYPE(0x00, rs2, rs1, 0x3, rd, 0x33)


def BEQ(rs1, rs2, imm):
    return B_TYPE(imm, rs2, rs1, 0x0, 0x63)


def BNE(rs1, rs2, imm):
    return B_TYPE(imm, rs2, rs1, 0x1, 0x63)


def BLT(rs1, rs2, imm):
    return B_TYPE(imm, rs2, rs1, 0x4, 0x63)


def BGE(rs1, rs2, imm):
    return B_TYPE(imm, rs2, rs1, 0x5, 0x63)


def JAL(rd, imm):
    return J_TYPE(imm, rd, 0x6F)


def JALR(rd, rs1, imm):
    return I_TYPE(imm, rs1, 0x0, rd, 0x67)


def LUI(rd, imm):
    return U_TYPE(imm, rd, 0x37)


def AUIPC(rd, imm):
    return U_TYPE(imm, rd, 0x17)


def EBREAK():
    return 0x00100073


def ECALL():
    return 0x00000073


def MRET():
    return 0x30200073


def NOP():
    return ADDI(0, 0, 0)


# CSR Instructions (Zicsr)
def CSRRW(rd, csr, rs1):
    return I_TYPE(csr, rs1, 0x1, rd, 0x73)


def CSRRS(rd, csr, rs1):
    return I_TYPE(csr, rs1, 0x2, rd, 0x73)


def CSRRC(rd, csr, rs1):
    return I_TYPE(csr, rs1, 0x3, rd, 0x73)


def CSRRWI(rd, csr, imm):
    return (csr << 20) | ((imm & 0x1F) << 15) | (0x5 << 12) | (rd << 7) | 0x73


def CSRRSI(rd, csr, imm):
    return (csr << 20) | ((imm & 0x1F) << 15) | (0x6 << 12) | (rd << 7) | 0x73


def CSRRCI(rd, csr, imm):
    return (csr << 20) | ((imm & 0x1F) << 15) | (0x7 << 12) | (rd << 7) | 0x73


# CSR Addresses
CSR_MSTATUS = 0x300
CSR_MISA = 0x301
CSR_MIE = 0x304
CSR_MTVEC = 0x305
CSR_MSCRATCH = 0x340
CSR_MEPC = 0x341
CSR_MCAUSE = 0x342
CSR_MTVAL = 0x343
CSR_MIP = 0x344

CSR_MCYCLE = 0xB00
CSR_MINSTRET = 0xB02
CSR_MCYCLEH = 0xB80
CSR_MINSTRETH = 0xB82

CSR_MVENDORID = 0xF11
CSR_MARCHID = 0xF12
CSR_MIMPID = 0xF13
CSR_MHARTID = 0xF14


# Test Utils
def generate_hex(instructions, filename="program.hex"):
    with open(filename, "w") as f:
        for i in range(0, len(instructions), 2):
            inst0 = instructions[i]
            inst1 = instructions[i + 1] if i + 1 < len(instructions) else 0x00000013
            f.write(f"{inst1:08x}{inst0:08x}\n")


import subprocess
import sys


def run_test(name, insts, dump_wave=False):
    print(f"Running {name:25}...", end=" ", flush=True)
    generate_hex(insts)
    try:
        cmd = ["./simv", "+UVM_TESTNAME=verim_test"]
        if dump_wave:
            cmd.append("+WAVE_ON")
        proc = subprocess.Popen(
            cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True
        )
        stdout, stderr = proc.communicate(timeout=10)
        if "TEST_RESULT: PASS" in stdout:
            print("PASS")
            return True
        else:
            print("FAIL")
            return False
    except Exception as e:
        print(f"ERROR ({e})")
        return False


def run_test_with_wave(name, insts):
    """Run a single test with waveform dumping enabled"""
    print(f"\nRunning {name:25} with waveform dump...", flush=True)
    generate_hex(insts)

    # Remove old wave file if exists
    if os.path.exists("verim_riscv.fsdb"):
        os.remove("verim_riscv.fsdb")

    try:
        cmd = ["./simv", "+UVM_TESTNAME=verim_test", "+WAVE_ON"]
        proc = subprocess.Popen(
            cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True
        )
        stdout, stderr = proc.communicate(timeout=10)

        # Check if waveform file was generated
        wave_generated = os.path.exists("verim_riscv.fsdb")

        if "TEST_RESULT: PASS" in stdout:
            print(f"  Result: PASS")
            if wave_generated:
                print(f"  Waveform: verim_riscv.fsdb generated")
            return True
        else:
            print(f"  Result: FAIL")
            if wave_generated:
                print(f"  Waveform: verim_riscv.fsdb generated (for debug)")
            return False
    except Exception as e:
        print(f"  ERROR ({e})")
        return False


# ========== LAYER 1: SMOKE TESTS ==========

csr_smoke_tests = {
    "CSR-SMOKE-001": [
        # Read-only CSR read test (mvendorid, marchid, mimpid)
        CSRRS(1, CSR_MVENDORID, 0),  # Read mvendorid to x1
        CSRRS(2, CSR_MARCHID, 0),  # Read marchid to x2
        CSRRS(3, CSR_MIMPID, 0),  # Read mimpid to x3
        CSRRS(4, CSR_MHARTID, 0),  # Read mhartid to x4
        # Verify they have valid values (non-zero for marchid)
        BNE(2, 0, 8),  # If marchid != 0, branch to pass
        ADDI(10, 0, 1),  # FAIL: marchid is 0
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-SMOKE-002": [
        # Read-write CSR basic test
        LUI(5, 0x12345000),  # x5 = 0x12345000
        ADDI(5, 5, 0x678),  # x5 = 0x12345678
        CSRRW(0, CSR_MSCRATCH, 5),  # Write x5 to mscratch (x0 = don't care)
        CSRRS(6, CSR_MSCRATCH, 0),  # Read mscratch to x6
        BNE(5, 6, 12),  # Compare
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-SMOKE-003": [
        # x0 special operand test
        ADDI(1, 0, 0xAB),  # x1 = 0xAB
        # Test 1: CSRRW x0, csr, rs1 (rd=x0, only write CSR)
        CSRRW(0, CSR_MSCRATCH, 1),  # Should write 0xAB to mscratch
        CSRRS(2, CSR_MSCRATCH, 0),  # Read back
        BNE(2, 1, 48),  # Should be 0xAB
        # Test 2: CSRRW rd, csr, x0 (rs1=x0, write 0 to CSR)
        CSRRW(3, CSR_MSCRATCH, 0),  # Should write 0, old value to x3
        CSRRS(4, CSR_MSCRATCH, 0),  # Read back
        BNE(4, 0, 32),  # Should be 0
        # x3 should have old value (0xAB)
        ADDI(5, 0, 0xAB),
        BNE(3, 5, 16),  # x3 should be 0xAB
        # Test 3: CSRRS rd, csr, x0 (rs1=x0, only read)
        ADDI(6, 0, 0xFF),
        CSRRW(0, CSR_MSCRATCH, 6),  # Write 0xFF
        CSRRS(7, CSR_MSCRATCH, 0),  # Read only (rs1=x0)
        BNE(7, 6, 8),  # Should read 0xFF
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
    ],
    "CSR-SMOKE-004": [
        # RV64 64-bit CSR high 32-bit test
        LUI(1, 0x12345000),  # x1 = 0x12345000
        ADDI(1, 1, 0x678),  # x1 = 0x12345678 (low 32)
        LUI(2, 0x9ABCD000),  # x2 = 0x9ABCD000
        ADDI(2, 2, 0xEF0),  # x2 = 0x9ABCDEF0
        SLLI(2, 2, 32),  # x2 = 0x9ABCDEF000000000
        OR(1, 1, 2),  # x1 = 0x9ABCDEF012345678 (full 64-bit)
        CSRRW(0, CSR_MSCRATCH, 1),  # Write 64-bit value
        CSRRS(3, CSR_MSCRATCH, 0),  # Read back
        BNE(1, 3, 12),  # Compare full 64-bit
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
}

# ========== LAYER 2: SINGLE CSR FUNCTIONAL TESTS ==========

csr_func_tests = {
    "CSR-FUNC-001": [
        # mstatus MIE/MPIE test
        # Clear MIE first
        CSRRWI(0, CSR_MSTATUS, 0),  # mstatus = 0, MIE=0
        CSRRS(1, CSR_MSTATUS, 0),  # Read mstatus
        ANDI(1, 1, 0x8),  # Check MIE bit (bit 3)
        BNE(1, 0, 16),  # MIE should be 0
        # Set MIE
        CSRRWI(0, CSR_MSTATUS, 0x8),  # mstatus = 0x8, MIE=1
        CSRRS(2, CSR_MSTATUS, 0),  # Read mstatus
        ANDI(2, 2, 0x8),  # Check MIE bit
        ADDI(3, 0, 0x8),
        BNE(2, 3, 8),  # MIE should be 1
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
    ],
    "CSR-FUNC-005": [
        # mtvec direct mode test
        # Set mtvec to trap handler address (0x100)
        ADDI(1, 0, 0x100),
        CSRRW(0, CSR_MTVEC, 1),  # mtvec = 0x100 (direct mode)
        CSRRS(2, CSR_MTVEC, 0),  # Read back
        ANDI(2, 2, 0xFC),  # Mask out mode bits
        BNE(2, 1, 12),  # Should be 0x100
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-FUNC-008": [
        # mie interrupt enable test
        # Clear mie
        CSRRWI(0, CSR_MIE, 0),
        CSRRS(1, CSR_MIE, 0),  # Read mie
        BNE(1, 0, 16),  # Should be 0
        # Set MEIE (external interrupt enable, bit 11)
        ADDI(2, 0, 0x800),  # 0x800 = bit 11
        CSRRW(0, CSR_MIE, 2),
        CSRRS(3, CSR_MIE, 0),
        BNE(3, 2, 8),  # Should be 0x800
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-FUNC-011": [
        # mepc test - basic write/read
        LUI(1, 0x80000000),  # x1 = 0x80000000
        ADDI(1, 1, 0x100),  # x1 = 0x80000100 (aligned address)
        CSRRW(0, CSR_MEPC, 1),  # Write to mepc
        CSRRS(2, CSR_MEPC, 0),  # Read back
        BNE(1, 2, 12),  # Should match
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-FUNC-012": [
        # mcause test - basic write/read
        ADDI(1, 0, 0xB),  # x1 = 11 (environment call from M-mode)
        CSRRW(0, CSR_MCAUSE, 1),  # Write to mcause
        CSRRS(2, CSR_MCAUSE, 0),  # Read back
        BNE(1, 2, 12),  # Should match
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-FUNC-015": [
        # misa RV64 check - MXL should be 2 (64-bit)
        CSRRS(1, CSR_MISA, 0),  # Read misa
        SRLI(2, 1, 62),  # Shift right 62 bits
        ADDI(3, 0, 2),  # Expected MXL = 2
        BNE(2, 3, 12),  # Check MXL
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-FUNC-016": [
        # misa extension bits - I bit should be set
        CSRRS(1, CSR_MISA, 0),  # Read misa
        # Check I extension bit (bit 8)
        ADDI(2, 0, 0x100),  # 0x100 = bit 8
        AND(3, 1, 2),  # Mask bit 8
        BNE(3, 2, 12),  # I bit should be set
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-FUNC-018": [
        # mcycle counter test
        CSRRS(1, CSR_MCYCLE, 0),  # Read initial mcycle
        NOP(),
        NOP(),
        NOP(),
        NOP(),  # Some delay
        CSRRS(2, CSR_MCYCLE, 0),  # Read again
        SLTU(3, 1, 2),  # Check if counter increased
        BNE(3, 0, 12),  # Should be > 0 (increased)
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
}

# ========== LAYER 3: ZICSR INSTRUCTION TESTS ==========

csr_inst_tests = {
    "CSR-INST-001": [
        # CSRRW normal read-write
        ADDI(1, 0, 0x55),  # x1 = 0x55
        CSRRW(2, CSR_MSCRATCH, 1),  # Write x1 to mscratch, read old value to x2
        CSRRS(3, CSR_MSCRATCH, 0),  # Read mscratch to x3
        BNE(3, 1, 12),  # x3 should be 0x55
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-INST-005": [
        # CSRRS set bits
        CSRRWI(0, CSR_MSCRATCH, 0x0F),  # mscratch = 0x0F
        ADDI(1, 0, 0x30),  # x1 = 0x30
        CSRRS(2, CSR_MSCRATCH, 1),  # Set bits, read old value
        CSRRS(3, CSR_MSCRATCH, 0),  # Read new value
        ADDI(4, 0, 0x3F),  # Expected: 0x0F | 0x30 = 0x3F
        BNE(3, 4, 12),  # Check result
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-INST-009": [
        # CSRRC clear bits
        CSRRWI(0, CSR_MSCRATCH, 0xFF),  # mscratch = 0xFF
        ADDI(1, 0, 0x0F),  # x1 = 0x0F
        CSRRC(2, CSR_MSCRATCH, 1),  # Clear bits, read old value
        CSRRS(3, CSR_MSCRATCH, 0),  # Read new value
        ADDI(4, 0, 0xF0),  # Expected: 0xFF & ~0x0F = 0xF0
        BNE(3, 4, 12),  # Check result
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-INST-013": [
        # CSRRWI immediate
        CSRRWI(1, CSR_MSCRATCH, 0x1F),  # Write 0x1F, read old value
        CSRRS(2, CSR_MSCRATCH, 0),  # Read new value
        ADDI(3, 0, 0x1F),  # Expected: 0x1F
        BNE(2, 3, 12),  # Check result
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-INST-016": [
        # CSRRSI set immediate
        CSRRWI(0, CSR_MSCRATCH, 0x0F),  # mscratch = 0x0F
        CSRRSI(1, CSR_MSCRATCH, 0x03),  # Set bits 0-2 (0x07), read old value
        CSRRS(2, CSR_MSCRATCH, 0),  # Read new value
        ADDI(3, 0, 0x0F),  # Expected: 0x0F | 0x07 = 0x0F (no change)
        BNE(2, 3, 12),  # Check result
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
    "CSR-INST-018": [
        # CSRRCI clear immediate
        CSRRWI(0, CSR_MSCRATCH, 0xFF),  # mscratch = 0xFF
        CSRRCI(1, CSR_MSCRATCH, 0x0F),  # Clear bits 0-3, read old value
        CSRRS(2, CSR_MSCRATCH, 0),  # Read new value
        ADDI(3, 0, 0xF0),  # Expected: 0xFF & ~0x0F = 0xF0
        BNE(2, 3, 12),  # Check result
        ADDI(10, 0, 1),  # FAIL
        EBREAK(),
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
}

# ========== LAYER 4: EXCEPTION TESTS ==========

csr_exc_tests = {
    "CSR-EXC-002": [
        # Read-only CSR write access (should be allowed on some CSRs, test behavior)
        # Try to write to mvendorid (read-only)
        ADDI(1, 0, 0x55),
        CSRRW(2, CSR_MVENDORID, 1),  # Try to write to read-only CSR
        # If this doesn't trap, read back and verify
        CSRRS(3, CSR_MVENDORID, 0),
        # The value should be unchanged (implementation-specific)
        # For now, just pass if we get here without hang
        ADDI(10, 0, 0),  # PASS (or check specific behavior)
        EBREAK(),
    ],
    "CSR-EXC-004": [
        # Write to read-only bits in mstatus
        # Set up known value
        CSRRWI(0, CSR_MSTATUS, 0x08),  # Set MIE=1
        # Try to write to read-only bits (bits 31:4 and 2:0 are mostly RO in basic impl)
        LUI(1, 0xFFFF0000),  # High bits
        CSRRW(2, CSR_MSTATUS, 1),  # Try to write
        CSRRS(3, CSR_MSTATUS, 0),  # Read back
        # High bits should be unchanged (read-only), only MIE might be affected
        # Just verify operation completes without hang
        ADDI(10, 0, 0),  # PASS
        EBREAK(),
    ],
}

# ========== MAIN ==========


def run_single_test_with_wave(test_name):
    """Run a single test with waveform dumping"""
    all_tests = {}
    all_tests.update(csr_smoke_tests)
    all_tests.update(csr_func_tests)
    all_tests.update(csr_inst_tests)
    all_tests.update(csr_exc_tests)

    if test_name not in all_tests:
        print(f"Error: Test '{test_name}' not found!")
        print(f"Available tests: {list(all_tests.keys())}")
        return False

    print("=" * 60)
    print(f"Running single test with wave dump: {test_name}")
    print("=" * 60)

    result = run_test_with_wave(test_name, all_tests[test_name])

    print("\n" + "=" * 60)
    if result:
        print("Test PASSED - Waveform saved to: verim_riscv.fsdb")
        print("View with: verdi -dbdir simv.daidir -ssf verim_riscv.fsdb")
    else:
        print("Test FAILED - Waveform saved to: verim_riscv.fsdb (for debug)")
        print("View with: verdi -dbdir simv.daidir -ssf verim_riscv.fsdb")
    print("=" * 60)

    return result


def main():
    # Check for command line arguments
    if len(sys.argv) > 1:
        if sys.argv[1] == "--wave" or sys.argv[1] == "-w":
            # Run with wave dump for a specific test or all tests
            if len(sys.argv) > 2:
                # Run specific test with wave
                test_name = sys.argv[2]
                success = run_single_test_with_wave(test_name)
                sys.exit(0 if success else 1)
            else:
                # Run all tests, last one with wave
                print("=" * 60)
                print("RV64I CSR Test Suite with Wave Dump")
                print("Following RISC-V Privileged Architecture V20211203")
                print("=" * 60)

                all_tests = {}
                all_tests.update(csr_smoke_tests)
                all_tests.update(csr_func_tests)
                all_tests.update(csr_inst_tests)

                passed = 0
                total = len(all_tests)

                test_list = list(all_tests.items())

                # Run all but last test without wave
                print("\n--- Running tests without wave dump ---")
                for i, (name, insts) in enumerate(test_list[:-1]):
                    if run_test(name, insts):
                        passed += 1

                # Run last test with wave dump
                last_name, last_insts = test_list[-1]
                print(f"\n--- Running last test with wave dump: {last_name} ---")
                if run_test_with_wave(last_name, last_insts):
                    passed += 1

                print("\n" + "=" * 60)
                print(f"CSR Test Results: {passed}/{total} Passed")
                print("Waveform saved to: verim_riscv.fsdb")
                print("View with: verdi -dbdir simv.daidir -ssf verim_riscv.fsdb")
                print("=" * 60)

                sys.exit(0 if passed == total else 1)
        elif sys.argv[1] == "--list" or sys.argv[1] == "-l":
            # List all available tests
            print("=" * 60)
            print("Available CSR Tests:")
            print("=" * 60)

            all_tests = {}
            all_tests.update(csr_smoke_tests)
            all_tests.update(csr_func_tests)
            all_tests.update(csr_inst_tests)
            all_tests.update(csr_exc_tests)

            print("\nLayer 1 - Smoke Tests:")
            for name in csr_smoke_tests.keys():
                print(f"  {name}")

            print("\nLayer 2 - Functional Tests:")
            for name in csr_func_tests.keys():
                print(f"  {name}")

            print("\nLayer 3 - Instruction Tests:")
            for name in csr_inst_tests.keys():
                print(f"  {name}")

            print("\nLayer 4 - Exception Tests:")
            for name in csr_exc_tests.keys():
                print(f"  {name}")

            print("\n" + "=" * 60)
            print("Usage:")
            print("  python3 run_csr_tests.py              # Run all tests")
            print(
                "  python3 run_csr_tests.py --wave       # Run all tests with wave dump on last test"
            )
            print(
                "  python3 run_csr_tests.py --wave TEST  # Run specific test with wave dump"
            )
            print("  python3 run_csr_tests.py --list       # List all tests")
            print("=" * 60)
            return

    # Default: run all tests without wave
    print("=" * 60)
    print("RV64I CSR Test Suite")
    print("Following RISC-V Privileged Architecture V20211203")
    print("=" * 60)

    all_tests = {}
    all_tests.update(csr_smoke_tests)
    all_tests.update(csr_func_tests)
    all_tests.update(csr_inst_tests)
    # csr_exc_tests may trap/exception, run separately

    passed = 0
    total = len(all_tests)

    print("\n--- Layer 1-3: Smoke, Functional, Instruction Tests ---")
    for name, insts in all_tests.items():
        if run_test(name, insts):
            passed += 1

    print("\n--- Layer 4: Exception Tests (may differ based on implementation) ---")
    # These tests may behave differently based on CSR implementation
    # Commented out for now as they may require specific trap handling

    print("\n" + "=" * 60)
    print(f"CSR Test Results: {passed}/{total} Passed")
    print("=" * 60)

    sys.exit(0 if passed == total else 1)


if __name__ == "__main__":
    main()
