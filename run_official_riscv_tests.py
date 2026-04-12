import os
import subprocess
import sys
import re

# Paths
RISCV_TESTS_ISA_DIR = "riscv-tests/isa"
BIN2HEX_SCRIPT = "sim/bin2hex.py"
SIM_DIR = "sim"
OBJCOPY = "riscv64-unknown-elf-objcopy"

def run_official_test(elf_path):
    name = os.path.basename(elf_path)
    # print(f"Testing {name:20}", end=" ", flush=True)
    
    # 1. Convert ELF to BIN
    bin_path = f"{elf_path}.bin"
    try:
        subprocess.run([OBJCOPY, "-O", "binary", elf_path, bin_path], check=True)
    except Exception as e:
        print(f"FAILED TO OBJCOPY {name}: {e}")
        return (name, "OBJCOPY_ERR")

    # 2. Convert BIN to HEX (program.hex in sim dir)
    hex_path = os.path.join(SIM_DIR, "program.hex")
    try:
        subprocess.run(["python3", BIN2HEX_SCRIPT, bin_path, hex_path], check=True)
    except Exception as e:
        print(f"FAILED TO BIN2HEX {name}: {e}")
        return (name, "BIN2HEX_ERR")

    # 3. Run Simulation
    try:
        proc = subprocess.Popen(["./simv", "+UVM_VERBOSITY=UVM_NONE"], 
                                cwd=SIM_DIR,
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                universal_newlines=True)
        # Official tests might take longer, increase timeout
        stdout, _ = proc.communicate(timeout=60)
        
        if "TEST_RESULT: PASS" in stdout:
            # print("[PASS]")
            return (name, "PASS")
        elif "TEST_RESULT: FAIL" in stdout:
            # Extract error code (x10)
            match = re.search(r"x10=([0-9a-fA-F]+)", stdout)
            err_code = match.group(1) if match else "UNKNOWN"
            # print(f"[FAIL] (x10={err_code})")
            return (name, f"FAIL({err_code})")
        else:
            # print("[TIMEOUT/NO_RESULT]")
            return (name, "TIMEOUT/NO_RESULT")
            
    except subprocess.TimeoutExpired:
        # proc.kill()
        # print("[TIMEOUT]")
        return (name, "TIMEOUT")
    except Exception as e:
        # print(f"[ERROR: {e}]")
        return (name, f"ERROR({e})")
    finally:
        if os.path.exists(bin_path):
            os.remove(bin_path)

if __name__ == "__main__":
    # Find all rv64ui-p-* tests (excluding .dump files)
    test_files = []
    for f in os.listdir(RISCV_TESTS_ISA_DIR):
        if f.startswith("rv64ui-p-") and not f.endswith(".dump"):
            test_files.append(os.path.join(RISCV_TESTS_ISA_DIR, f))
    
    test_files.sort()
    
    print(f"Starting Official riscv-tests Regression ({len(test_files)} tests)...")
    print("="*60)
    
    results = []
    for i, test_path in enumerate(test_files):
        name = os.path.basename(test_path)
        print(f"[{i+1:2}/{len(test_files)}] {name:25} ... ", end="", flush=True)
        res = run_official_test(test_path)
        results.append(res)
        print(res[1])
        
    # Final Report
    print("\n" + "="*60)
    print("OFFICIAL RISCV-TESTS (RV64UI-P) SUMMARY")
    print("="*60)
    
    pass_list = [n for n, r in results if r == "PASS"]
    fail_list = [n for n, r in results if r != "PASS"]
    
    print(f"TOTAL:  {len(results)}")
    print(f"PASSED: {len(pass_list)}")
    print(f"FAILED: {len(fail_list)}")
    
    if fail_list:
        print("\nFailed Tests:")
        for name, res in results:
            if res != "PASS":
                print(f"  - {name:25} : {res}")
    
    print("="*60)
    
    sys.exit(0 if not fail_list else 1)
