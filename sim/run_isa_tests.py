import os
import subprocess
import sys

# Update this path if needed
OBJCOPY = "/home/stone/opt/riscv-gcc/bin/riscv64-unknown-elf-objcopy"

def run_test(test_name):
    # Path to the test ELF
    elf_path = f"../riscv-tests/isa/{test_name}"
    bin_path = f"{test_name}.bin"
    if not os.path.exists(elf_path):
        return "SKIP"

    # 1. Convert ELF to binary
    try:
        subprocess.run([OBJCOPY, "-O", "binary", elf_path, bin_path], check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    except subprocess.CalledProcessError as e:
        print(f"Error converting ELF {test_name}: {e}")
        return "FAIL"

    # 2. Convert binary to hex using bin2hex.py
    try:
        subprocess.run(["python3", "bin2hex.py", bin_path, "program.hex"], check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    except subprocess.CalledProcessError as e:
        print(f"Error converting BIN {test_name}: {e}")
        return "FAIL"

    # 3. Run simulation
    try:
        # Use a reasonable timeout
        result = subprocess.run(["./simv", "+UVM_VERBOSITY=UVM_LOW"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, timeout=120)
        output = result.stdout
        
        if "TEST_RESULT: PASS" in output:
            return "PASS"
        else:
            return "FAIL"
    except subprocess.TimeoutExpired:
        return "TIMEOUT"
    except Exception as e:
        print(f"Error running {test_name}: {e}")
        return "ERROR"
    finally:
        # Cleanup temporary bin file
        if os.path.exists(bin_path):
            os.remove(bin_path)

def main():
    isa_dir = "../riscv-tests/isa"
    # Find all files starting with rv64ui-p- and not ending in .dump, .bin or starting with .
    tests = [f for f in os.listdir(isa_dir) if f.startswith("rv64ui-p-") and not f.endswith(".dump") and not f.endswith(".bin") and not f.startswith(".")]
    tests.sort()

    print(f"Running {len(tests)} tests...")
    results = {}
    for test in tests:
        res = run_test(test)
        results[test] = res
        print(f"{test:20}: {res}")

    pass_count = sum(1 for r in results.values() if r == "PASS")
    fail_count = sum(1 for r in results.values() if r == "FAIL")
    timeout_count = sum(1 for r in results.values() if r == "TIMEOUT")
    other_count = len(results) - pass_count - fail_count - timeout_count

    print("\nSummary:")
    print(f"Total:    {len(results)}")
    print(f"Pass:     {pass_count}")
    print(f"Fail:     {fail_count}")
    print(f"Timeout:  {timeout_count}")
    if other_count > 0:
        print(f"Other:    {other_count}")

if __name__ == "__main__":
    main()
