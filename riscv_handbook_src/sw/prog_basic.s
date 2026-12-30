# prog_basic.s - Day 7 program: ADDI, ADD, SUB, SW, LW, BEQ, JAL
    addi x1, x0, 5          # x1 = 5
    addi x2, x0, 10         # x2 = 10
    add  x3, x1, x2         # x3 = 15
    sub  x4, x2, x1         # x4 = 5
    sw   x3, 0(x0)          # mem[0] = 15
    lw   x5, 0(x0)          # x5 = 15
    beq  x3, x5, skip       # taken -> skip the next instruction
    addi x6, x0, 99         # skipped (x6 must stay 0)
skip:
    addi x7, x0, 1          # x7 = 1
done:
    jal  x0, done           # halt: jump to self
