from pathlib import Path
from cocotb_tools.runner import get_runner

root = Path(__file__).resolve().parent.parent
runner = get_runner("icarus")
runner.build(sources=[root / "rtl" / "alu.v"], hdl_toplevel="alu",
             includes=[root / "rtl"], build_dir=root / "sim" / "cocotb_build", always=True, timescale=("1ns", "1ps"))
runner.test(hdl_toplevel="alu", test_module="test_alu", test_dir=Path(__file__).parent,
            build_dir=root / "sim" / "cocotb_build")
