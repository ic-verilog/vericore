import sys
from run_regression import full_tests as tests, generate_hex as assemble_to_hex
import subprocess
import sys

name = "Logical"
code = tests[name]
assemble_to_hex(code, "program.hex")

result = subprocess.run(["./simv", "+UVM_VERBOSITY=UVM_MEDIUM"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True)
print(result.stdout)
