import random
import cocotb
from cocotb.triggers import Timer

M32 = 0xFFFFFFFF
def signed(x): return x - (1 << 32) if x & 0x80000000 else x

def model(op, a, b):
    sh = b & 31
    return {0: (a + b) & M32, 1: (a - b) & M32, 2: a & b, 3: a | b, 4: a ^ b,
            5: (a << sh) & M32, 6: a >> sh, 7: (signed(a) >> sh) & M32,
            8: int(signed(a) < signed(b)), 9: int(a < b)}[op]

@cocotb.test()
async def alu_random(dut):
    """1000 random vectors per operation against a Python model."""
    random.seed(1)
    for op in range(10):
        for _ in range(1000):
            a, b = random.getrandbits(32), random.getrandbits(32)
            dut.a.value, dut.b.value, dut.alu_ctrl.value = a, b, op
            await Timer(1, unit="ns")
            got = int(dut.result.value)
            assert got == model(op, a, b), f"op={op} a={a:08x} b={b:08x} got={got:08x}"

@cocotb.test()
async def alu_corner_cases(dut):
    for a, b, op, exp in [(0x80000000, 1, 8, 1), (0x80000000, 1, 9, 0),
                          (0xFFFFFFFF, 4, 7, 0xFFFFFFFF), (0xFFFFFFFF, 4, 6, 0x0FFFFFFF)]:
        dut.a.value, dut.b.value, dut.alu_ctrl.value = a, b, op
        await Timer(1, unit="ns")
        assert int(dut.result.value) == exp
