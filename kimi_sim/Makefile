# Makefile for Vericore RISC-V Simulation
# Toolchain: Synopsys VCS & Verdi

# Path settings
RTL_DIR = ../rtl/cpu
TB_DIR = ../tb
SIM_DIR = .

# Source files
SRCS = $(RTL_DIR)/verim_riscv_defines.v \
       $(RTL_DIR)/verim_riscv_core_top.v \
       $(RTL_DIR)/verim_fetch1_stage.v \
       $(RTL_DIR)/verim_fetch2_stage.v \
       $(RTL_DIR)/verim_align.v \
       $(RTL_DIR)/verim_decode_stage.v \
       $(RTL_DIR)/verim_decode_unit.v \
       $(RTL_DIR)/verim_ex1_stage.v \
       $(RTL_DIR)/verim_ex2_stage.v \
       $(RTL_DIR)/verim_ex3_stage.v \
       $(RTL_DIR)/verim_ex4_stage.v \
       $(RTL_DIR)/verim_lsu_stage.v \
       $(RTL_DIR)/verim_wb_stage.v \
       $(RTL_DIR)/verim_rf.v \
       $(RTL_DIR)/verim_scoreboard.v \
       $(RTL_DIR)/verim_btb.v \
       $(RTL_DIR)/verim_csr.v \
       $(RTL_DIR)/verim_iccm.v \
       $(RTL_DIR)/verim_dccm.v \
       $(RTL_DIR)/verim_ram_sp_model.v \
       $(RTL_DIR)/verim_ram_dp_model.v \
       $(RTL_DIR)/verim_alu_64bit.v \
       $(TB_DIR)/verim_if.sv \
       $(TB_DIR)/verim_uvm_pkg.sv \
       $(TB_DIR)/verim_uvm_top.sv

# VCS Flags
VCS_FLAGS = -full64 -sverilog +v2k -ntb_opts uvm-1.2 -debug_access+all+dmptf -kdb -lca -timescale=1ns/1ps +incdir+$(RTL_DIR) +incdir+$(TB_DIR)

# Simulation executable
SIM_EXE = simv

.PHONY: all compile sim verdi clean

all: sim

compile:
	@echo "Compiling RTL with VCS..."
	vcs $(VCS_FLAGS) -o $(SIM_EXE) $(SRCS)

sim: compile
	@echo "Running simulation..."
	./$(SIM_EXE)

verdi:
	@echo "Launching Verdi..."
	verdi -dbdir $(SIM_EXE).daidir -ssf verim_riscv.fsdb &

clean:
	rm -rf $(SIM_EXE) $(SIM_EXE).daidir csrc ucli.key verdiLog novas.* *.fsdb *.vcd
