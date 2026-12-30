# prog_alu_mem.s - every ALU op, LUI/AUIPC, and every load/store width
    addi  x1, x0, 5
    addi  x2, x0, -3
    add   x3, x1, x2
    sub   x4, x1, x2
    and   x5, x1, x2
    or    x6, x1, x2
    xor   x7, x1, x2
    sll   x8, x1, x1
    srl   x9, x2, x1
    sra   x10, x2, x1
    slt   x11, x2, x1
    sltu  x12, x2, x1
    slti  x13, x2, -2
    sltiu x14, x1, 6
    andi  x15, x2, 0x0F
    ori   x16, x1, 0x70
    xori  x17, x1, -1
    slli  x18, x1, 4
    srli  x19, x2, 4
    srai  x20, x2, 4
    lui   x21, 0x12345
    auipc x22, 1
    addi  x24, x0, 64
    sw    x21, 0(x24)
    lw    x25, 0(x24)
    sb    x2, 4(x24)
    sb    x1, 5(x24)
    sh    x2, 6(x24)
    lw    x27, 4(x24)
    lb    x28, 4(x24)
    lbu   x29, 4(x24)
    lh    x30, 6(x24)
    lhu   x31, 6(x24)
    sw    x0, 0(x0)        # x0 as a store source writes zero
    addi  x0, x0, 123      # write to x0 must be ignored
    sw    x0, 8(x24)
end:
    jal   x0, end
