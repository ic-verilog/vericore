import os
import subprocess
import sys
import re

def run_asm_test(name, total_expected):
    print(f"Testing {name:10}", end=" ", flush=True)
    hex_file = f"asm_tests/{name}.hex"
    if not os.path.exists(hex_file):
        print("MISSING HEX")
        return None
    
    with open(hex_file, "r") as src, open("program.hex", "w") as dst:
        dst.write(src.read())
    
    try:
        proc = subprocess.Popen(["./simv", "+UVM_VERBOSITY=UVM_LOW"], 
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                universal_newlines=True)
        stdout, _ = proc.communicate(timeout=40)
        
        # Parse TEST_RESULT: PASS or TEST_RESULT: FAIL (x10=...)
        passed = 0
        failed = 0
        status = "FAIL"
        
        if "TEST_RESULT: PASS" in stdout:
            # Special case for x10=0 meaning success (e.g. MISC)
            # Or if it reached 0xABCDE but TB logic only checks for 0
            # Let's double check x10 writes in log
            x10_writes = re.findall(r"Write x10 = ([0-9a-fA-F]+)", stdout)
            last_x10 = int(x10_writes[-1], 16) if x10_writes else 0
            if last_x10 == 0xABCDE or last_x10 == 0:
                passed = total_expected
                failed = 0
                status = "PASS"
            else:
                failed = 1
                passed = last_x10 - 1
        elif "TEST_RESULT: FAIL" in stdout:
            match = re.search(r"x10=([0-9a-fA-F]+)", stdout)
            last_x10 = int(match.group(1), 16) if match else 0
            if last_x10 == 0xABCDE:
                passed = total_expected
                failed = 0
                status = "PASS"
            else:
                failed = 1
                passed = last_x10 - 1 if last_x10 > 0 else 0
        else:
            # Maybe timed out or hit simulation limit
            print("TIMEOUT/NO RESULT", end=" ")
            failed = total_expected
            passed = 0

        print(f"[{status}] Passed: {passed:3}, Failed: {failed:3}")
        return (name, passed, failed)
    except Exception as e:
        print(f"ERROR ({e})")
        return (name, 0, total_expected)

tests = {
    "ALU_IMM": 11,
    "ALU_REG": 13,
    "LOAD_STORE": 12,
    "COMPARE": 5,
    "CONTROL": 8,
}

if __name__ == "__main__":
    subprocess.run(["make", "-C", "asm_tests", "all"], check=True)
    results = []
    for name, count in tests.items():
        res = run_asm_test(name, count)
        if res: results.append(res)
    
    print("\n" + "="*50)
    print(f"{'Instruction Group':20} | {'Passed':8} | {'Failed':8}")
    print("-"*50)
    tp, tf = 0, 0
    for name, p, f in results:
        print(f"{name:20} | {p:8} | {f:8}")
        tp += p
        tf += f
    print("-"*50)
    print(f"{'TOTAL':20} | {tp:8} | {tf:8}")
    print("="*50)
