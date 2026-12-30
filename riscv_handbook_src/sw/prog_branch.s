# prog_branch.s - all six branches (taken and not taken), JAL, JALR, a loop
    addi x1, x0, 5
    addi x2, x0, -3
    beq  x1, x1, L1          # taken
    addi x10, x10, 1         # skipped
L1: bne  x1, x2, L2          # taken
    addi x10, x10, 2         # skipped
L2: blt  x2, x1, L3          # taken (signed: -3 < 5)
    addi x10, x10, 4         # skipped
L3: bge  x1, x2, L4          # taken
    addi x10, x10, 8         # skipped
L4: bltu x1, x2, L5          # taken (unsigned: 5 < 0xFFFFFFFD)
    addi x10, x10, 16        # skipped
L5: bgeu x2, x1, L6          # taken
    addi x10, x10, 32        # skipped
L6: beq  x1, x2, bad         # not taken
    addi x11, x0, 1
    bne  x1, x1, bad         # not taken
    addi x11, x11, 1
    blt  x1, x2, bad         # not taken
    addi x11, x11, 1
    bge  x2, x1, bad         # not taken
    addi x11, x11, 1
    bltu x2, x1, bad         # not taken
    addi x11, x11, 1
    bgeu x1, x2, bad         # not taken
    addi x11, x11, 1         # x11 = 6 if all six fell through
    jal  x12, func           # call: x12 = return address
    addi x13, x0, 7          # executed after return
    jal  x0, loop_init
func:
    addi x14, x0, 42
    jalr x0, 0(x12)          # return
bad:
    addi x15, x0, -1         # failure marker: must stay 0
loop_init:
    addi x16, x0, 0
    addi x17, x0, 5
loop:
    add  x16, x16, x17       # x16 = 5+4+3+2+1 = 15
    addi x17, x17, -1
    bne  x17, x0, loop
    auipc x19, 0             # x19 = address of this instruction
    addi  x19, x19, 17       # odd target: JALR must clear bit 0
    jalr  x20, 0(x19)        # jumps to x19 & ~1, x20 = return address
    addi  x21, x0, -1        # skipped
    addi  x22, x0, 9         # landing point (x19 & ~1)
end:
    jal  x0, end
