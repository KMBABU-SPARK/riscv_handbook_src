# RV32I single-cycle core - companion source for the 10-Day Practical Handbook

    make test       # Icarus: tb_basic + 3-program regression vs the Python reference simulator
    make units      # 45 unit checks (Chapter 5 verification examples)
    make lint       # Verilator -Wall lint
    make verilator  # regression compiled with Verilator
    make sva        # SystemVerilog assertions (Verilator --assert)
    make cocotb     # Cocotb ALU test (needs: pip install cocotb, in a venv)
    make wave       # run tb_basic, open GTKWave

Layout: rtl/ (the core) - tb/ (testbenches, SVA) - sw/ (assembler, reference simulator, test programs) -
cocotb_tests/ - sim/ (generated hex files and results).
Requires: iverilog (12+), verilator (5+), python3, make. Optional: gtkwave, yosys, cocotb.
