// Main control unit: opcode -> datapath control signals (combinational)
`include "riscv_defs.vh"
module control_unit (
    input  wire [6:0] opcode,
    output reg        reg_write,
    output reg  [1:0] alu_src_a,   // 0: rs1, 1: PC, 2: zero
    output reg        alu_src_b,   // 0: rs2, 1: immediate
    output reg        mem_read,
    output reg        mem_write,
    output reg  [1:0] result_src,  // 0: ALU, 1: load data, 2: PC+4
    output reg        branch,
    output reg        jump,        // JAL or JALR
    output reg        jalr,
    output reg  [1:0] alu_op       // 00: add, 01: sub, 10: R-type, 11: I-type
);
    always @(*) begin
        // safe defaults: an unknown opcode behaves like a NOP
        reg_write = 1'b0;  alu_src_a = `SRCA_RS1; alu_src_b = 1'b0;
        mem_read  = 1'b0;  mem_write = 1'b0;      result_src = `WB_ALU;
        branch    = 1'b0;  jump      = 1'b0;      jalr = 1'b0;
        alu_op    = 2'b00;
        case (opcode)
            `OP_REG:    begin reg_write = 1; alu_op = 2'b10; end
            `OP_IMM:    begin reg_write = 1; alu_src_b = 1; alu_op = 2'b11; end
            `OP_LOAD:   begin reg_write = 1; alu_src_b = 1; mem_read = 1; result_src = `WB_MEM; end
            `OP_STORE:  begin alu_src_b = 1; mem_write = 1; end
            `OP_BRANCH: begin branch = 1; alu_op = 2'b01; end
            `OP_JAL:    begin reg_write = 1; jump = 1; result_src = `WB_PC4; end
            `OP_JALR:   begin reg_write = 1; jump = 1; jalr = 1; alu_src_b = 1; result_src = `WB_PC4; end
            `OP_LUI:    begin reg_write = 1; alu_src_a = `SRCA_ZERO; alu_src_b = 1; end
            `OP_AUIPC:  begin reg_write = 1; alu_src_a = `SRCA_PC;   alu_src_b = 1; end
            default: ;
        endcase
    end
endmodule
