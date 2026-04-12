import os
import subprocess
import sys

def main():
    test_dir = os.path.dirname(os.path.abspath(__file__))
    test_files = [f for f in os.listdir(test_dir) if f.startswith("test_") and f.endswith(".py")]
    test_files.sort()

    print("="*40)
    print("RV64I Unified Regression Suite (Py3.6)")
    print("="*40)

    results = []
    for test_file in test_files:
        test_name = test_file[5:-3].upper()
        print(f"Running {test_name:15}...", end=" ", flush=True)
        
        try:
            # Run using Py3.6 compatible subprocess call
            proc = subprocess.Popen([sys.executable, test_file], 
                                    stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                    universal_newlines=True)
            stdout, stderr = proc.communicate(timeout=20)
            
            if proc.returncode == 0:
                print("\033[92mPASS\033[0m")
                results.append(True)
            else:
                print("\033[91mFAIL\033[0m")
                results.append(False)
        except Exception as e:
            print(f"\033[93mERROR\033[0m ({e})")
            results.append(False)

    print("="*40)
    passed = sum(results)
    total = len(results)
    print(f"Final Result: {passed}/{total} Passed")
    print("="*40)

    sys.exit(0 if passed == total else 1)

if __name__ == "__main__":
    main()
