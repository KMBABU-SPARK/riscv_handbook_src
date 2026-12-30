# RV32I handbook project - run from this directory.   make test | make verilator | make cocotb | make wave
IVFLAGS = -g2012 -I rtl
RTL     = $(wildcard rtl/*.v)
PROGS   = basic alu_mem branch

sim/%.hex: sw/prog_%.s sw/rvasm.py
	python3 sw/rvasm.py $< sim/$*

test: sim/basic.hex sim/alu_mem.hex sim/branch.hex
	iverilog $(IVFLAGS) -o sim/basic.vvp tb/tb_basic.v $(RTL)
	vvp sim/basic.vvp | grep -E "PASS|FAIL|TIMEOUT"
	iverilog $(IVFLAGS) -o sim/regress.vvp tb/tb_regress.v $(RTL)
	@for p in $(PROGS); do \
	  vvp sim/regress.vvp +HEX=sim/$$p.hex +EXPREG=sim/$$p.exp_regs.hex +EXPMEM=sim/$$p.exp_mem.hex | grep -E "cycles|REGRESS|FAIL|TIMEOUT"; done

units: sim/basic.hex
	iverilog $(IVFLAGS) -o sim/units.vvp tb/tb_units.v $(RTL)
	vvp sim/units.vvp | grep -E "FAIL|PASSED|FAILED"

verilator:
	verilator --binary --timing --trace -Wno-fatal -Wno-lint -Wno-style -Irtl \
	  --top-module tb_regress tb/tb_regress.v $(RTL) -o Vregress
	@for p in $(PROGS); do \
	  ./obj_dir/Vregress +HEX=sim/$$p.hex +EXPREG=sim/$$p.exp_regs.hex +EXPMEM=sim/$$p.exp_mem.hex | grep -E "REGRESS|FAIL"; done

lint:
	cd rtl && verilator --lint-only -Wall -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL -I. riscv_top.v --top-module riscv_top

sva:
	verilator --binary --timing --assert -Wno-fatal -Wno-lint -Wno-style -Irtl --top-module tb_sva \
	  --Mdir obj_sva tb/tb_sva.sv tb/core_sva.sv $(RTL) -o Vsva
	./obj_sva/Vsva

cocotb:
	cd cocotb_tests && python3 run.py

wave: sim/basic.hex
	iverilog $(IVFLAGS) -o sim/basic.vvp tb/tb_basic.v $(RTL) && vvp sim/basic.vvp > /dev/null
	gtkwave sim/basic.vcd &

clean:
	rm -rf obj_dir obj_sva sim/*.vvp sim/*.vcd sim/cocotb_build
