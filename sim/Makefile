# Makefile for Vericore RISC-V Simulation
# Toolchain: Synopsys VCS & Verdi

# Path settings
RTL_DIR = ../rtl/cpu
TB_DIR = ../tb
SIM_DIR = .
ISA_DIR = ../riscv-tests/isa

# Toolchain settings
OBJCOPY = /home/stone/opt/riscv-gcc/bin/riscv64-unknown-elf-objcopy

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
       $(RTL_DIR)/verim_pic.v \
       $(RTL_DIR)/verim_vec_unit.v \
       $(RTL_DIR)/verim_iccm.v \
       $(RTL_DIR)/verim_dccm.v \
       $(RTL_DIR)/verim_ram_sp_model.v \
       $(RTL_DIR)/verim_ram_dp_model.v \
       $(RTL_DIR)/verim_alu_64bit.v \
       $(RTL_DIR)/dbg/rvjtag_tap.sv \
       $(RTL_DIR)/dbg/dbg.sv \
       $(TB_DIR)/verim_if.sv \
       $(TB_DIR)/verim_uvm_pkg.sv \
       $(TB_DIR)/verim_uvm_top.sv

# VCS Flags
VCS_FLAGS = -full64 -sverilog +v2k -ntb_opts uvm-1.2 -debug_access+all+dmptf -kdb -lca -timescale=1ns/1ps +incdir+$(RTL_DIR) +incdir+$(TB_DIR) +define+SIM_PRINT

# Simulation executable
SIM_EXE = simv

# Simulation arguments
SIM_ARGS = +UVM_VERBOSITY=UVM_LOW

ifeq ($(WAVE), on)
  SIM_ARGS += +WAVE_ON
endif

.PHONY: all compile sim verdi clean prepare_hex

all: sim

compile:
	@echo "Compiling RTL with VCS..."
	vcs $(VCS_FLAGS) -o $(SIM_EXE) $(SRCS)

prepare_hex:
ifdef TEST
	@echo "Preparing hex for ISA test: $(TEST)"
	$(OBJCOPY) -O binary $(ISA_DIR)/$(TEST) $(TEST).bin
	python3 bin2hex.py $(TEST).bin program.hex
	rm $(TEST).bin
else
	@echo "No TEST specified, using existing program.hex"
endif

sim: compile prepare_hex
	@echo "Running simulation..."
	./$(SIM_EXE) $(SIM_ARGS)

verdi:
	@echo "Launching Verdi..."
	verdi -dbdir $(SIM_EXE).daidir -ssf verim_riscv.fsdb &

clean:
	rm -rf $(SIM_EXE) $(SIM_EXE).daidir csrc ucli.key verdiLog novas.* *.fsdb *.vcd program.hex
