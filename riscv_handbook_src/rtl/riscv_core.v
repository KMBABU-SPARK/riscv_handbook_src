// RV32I single-cycle core (no memories inside: instruction and data ports are external)
`include "riscv_defs.vh"
module riscv_core (
    input  wire        clk,
    input  wire        rst,
    // instruction port
    output wire [31:0] imem_addr,
    input  wire [31:0] imem_rdata,
    // data port
    output wire [31:0] dmem_addr,
    output wire [31:0] dmem_wdata,
    output wire        dmem_we,
    output wire        dmem_re,
    output wire [2:0]  dmem_funct3,
    input  wire [31:0] dmem_rdata
);
    // ---------------- internal signals ----------------
    wire [31:0] pc, pc_plus4, next_pc, instr;
    wire [6:0]  opcode, funct7;
    wire [4:0]  rd, rs1, rs2;
    wire [2:0]  funct3;
    wire [31:0] imm, rs1_data, rs2_data, alu_a, alu_b, alu_result, rd_data;
    wire        alu_zero, branch_taken;
    wire        reg_write, alu_src_b, mem_read, mem_write, branch, jump, jalr;
    wire [1:0]  alu_src_a, result_src, alu_op;
    wire [3:0]  alu_ctrl;

    // ---------------- fetch ----------------
    pc_reg u_pc (.clk(clk), .rst(rst), .next_pc(next_pc), .pc(pc));
    assign imem_addr = pc;
    assign instr     = imem_rdata;

    // ---------------- decode ----------------
    decoder u_dec (.instr(instr), .opcode(opcode), .rd(rd), .funct3(funct3),
                   .rs1(rs1), .rs2(rs2), .funct7(funct7));
    control_unit u_ctl (.opcode(opcode), .reg_write(reg_write), .alu_src_a(alu_src_a),
                        .alu_src_b(alu_src_b), .mem_read(mem_read), .mem_write(mem_write),
                        .result_src(result_src), .branch(branch), .jump(jump),
                        .jalr(jalr), .alu_op(alu_op));
    imm_gen u_imm (.instr(instr), .imm(imm));
    regfile u_rf (.clk(clk), .we(reg_write), .rs1_addr(rs1), .rs2_addr(rs2),
                  .rd_addr(rd), .rd_data(rd_data), .rs1_data(rs1_data), .rs2_data(rs2_data));

    // ---------------- execute ----------------
    assign alu_a = (alu_src_a == `SRCA_PC)   ? pc :
                   (alu_src_a == `SRCA_ZERO) ? 32'b0 : rs1_data;
    assign alu_b = alu_src_b ? imm : rs2_data;
    alu_control u_actl (.alu_op(alu_op), .funct3(funct3), .funct7_5(funct7[5]), .alu_ctrl(alu_ctrl));
    alu u_alu (.a(alu_a), .b(alu_b), .alu_ctrl(alu_ctrl), .result(alu_result), .zero(alu_zero));
    branch_unit u_br (.rs1_data(rs1_data), .rs2_data(rs2_data), .funct3(funct3),
                      .branch(branch), .branch_taken(branch_taken));
    next_pc_logic u_npc (.pc(pc), .imm(imm), .alu_result(alu_result), .branch_taken(branch_taken),
                         .jump(jump), .jalr(jalr), .pc_plus4(pc_plus4), .next_pc(next_pc));

    // ---------------- memory ----------------
    assign dmem_addr   = alu_result;
    assign dmem_wdata  = rs2_data;
    assign dmem_we     = mem_write;
    assign dmem_re     = mem_read;
    assign dmem_funct3 = funct3;

    // ---------------- write-back ----------------
    assign rd_data = (result_src == `WB_MEM) ? dmem_rdata :
                     (result_src == `WB_PC4) ? pc_plus4   : alu_result;
endmodule
