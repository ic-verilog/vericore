import sys
from run_regression import tests, assemble_to_hex
import subprocess

name = "ADDI"
code = tests[name]
with open("program.hex", "w") as f:
    f.write(assemble_to_hex(code))

result = subprocess.run(["./simv", "+UVM_VERBOSITY=UVM_MEDIUM"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True)
print(result.stdout)
