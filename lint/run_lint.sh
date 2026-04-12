#!/bin/bash

# Vericore RISC-V Lint Check Script
# This script uses Verilator to perform linting on the RTL design.

# Path settings
RTL_ROOT="../rtl"
TOP_FILE="${RTL_ROOT}/cpu/verim_riscv_core_top.v"

# Include directories
INC_DIRS="-I${RTL_ROOT}/cpu -I${RTL_ROOT}/soc -I${RTL_ROOT}/cpu/dbg"

# Output log
LINT_LOG="lint_report.log"

echo "Starting Verilator lint check on ${TOP_FILE}..."

# Run Verilator
# --lint-only: Perform only linting checks
# -Wall: Enable all warnings
# -Wno-UNUSED: (Optional) Disable unused signal warnings if they are too noisy
# -Wno-WIDTH: (Optional) Disable width mismatch warnings if they are too noisy
verilator --lint-only -Wall \
    ${INC_DIRS} \
    ${TOP_FILE} 2>&1 | tee ${LINT_LOG}

# Check exit status
if [ ${PIPESTATUS[0]} -eq 0 ]; then
    echo "Lint check completed successfully. No major errors found."
else
    echo "Lint check finished with warnings/errors. See ${LINT_LOG} for details."
fi
