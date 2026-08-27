# ============================================================================
# RISC-V Single-Cycle CPU — Makefile
# ============================================================================
# Usage:
#   make sim      — Compile and simulate (Icarus Verilog)
#   make wave     — Open waveform in GTKWave
#   make clean    — Remove generated files
#   make hex      — Regenerate program.hex
# ============================================================================

# Directories
RTL_DIR  = rtl
TB_DIR   = tb
SIM_DIR  = sim

# Source files
RTL_SRC  = $(RTL_DIR)/program_counter.v \
           $(RTL_DIR)/instruction_memory.v \
           $(RTL_DIR)/register_file.v \
           $(RTL_DIR)/immediate_generator.v \
           $(RTL_DIR)/alu.v \
           $(RTL_DIR)/control_unit.v \
           $(RTL_DIR)/data_memory.v \
           $(RTL_DIR)/branch_unit.v \
           $(RTL_DIR)/riscv_cpu.v

TB_SRC   = $(TB_DIR)/riscv_cpu_tb.v

# Output
SIM_OUT  = $(SIM_DIR)/riscv_cpu_sim
VCD_FILE = riscv_cpu.vcd

.PHONY: all sim wave clean hex

all: sim

# Compile and run simulation
sim: $(RTL_SRC) $(TB_SRC) $(SIM_DIR)/program.hex
	cd $(SIM_DIR) && iverilog -o riscv_cpu_sim -I ../$(RTL_DIR) \
		$(addprefix ../,$(RTL_SRC)) $(addprefix ../,$(TB_SRC))
	cd $(SIM_DIR) && vvp riscv_cpu_sim

# Open waveform viewer
wave: $(SIM_DIR)/$(VCD_FILE)
	gtkwave $(SIM_DIR)/$(VCD_FILE) &

# Generate hex program
hex:
	python3 tools/encode.py

# Clean generated files
clean:
	rm -f $(SIM_DIR)/riscv_cpu_sim $(SIM_DIR)/$(VCD_FILE)
