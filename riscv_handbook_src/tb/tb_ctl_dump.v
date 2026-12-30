`timescale 1ns/1ps
// Prints the control_unit and alu_control truth tables (used to generate the handbook tables)
`include "riscv_defs.vh"
module tb_ctl_dump;
    reg [6:0] opc; wire rw, sb, mr, mw, br, j, jr; wire [1:0] sa, rs, ao;
    control_unit u (.opcode(opc), .reg_write(rw), .alu_src_a(sa), .alu_src_b(sb), .mem_read(mr), .mem_write(mw),
                    .result_src(rs), .branch(br), .jump(j), .jalr(jr), .alu_op(ao));
    reg [1:0] aop; reg [2:0] f3; reg f75; wire [3:0] ac;
    alu_control a (.alu_op(aop), .funct3(f3), .funct7_5(f75), .alu_ctrl(ac));
    integer k; reg [6:0] ops [0:8];
    initial begin
        ops[0]=`OP_REG; ops[1]=`OP_IMM; ops[2]=`OP_LOAD; ops[3]=`OP_STORE; ops[4]=`OP_BRANCH;
        ops[5]=`OP_JAL; ops[6]=`OP_JALR; ops[7]=`OP_LUI; ops[8]=`OP_AUIPC;
        for (k = 0; k < 9; k = k + 1) begin
            opc = ops[k]; #1;
            $display("CTL %b %0d %0d %0d %0d %0d %0d %0d %0d %0d %0d", opc, rw, sa, sb, mr, mw, rs, br, j, jr, ao);
        end
        aop = 2'b00; f3 = 0; f75 = 0; #1; $display("ACT 00 x x %0d", ac);
        aop = 2'b01; f3 = 0; f75 = 0; #1; $display("ACT 01 x x %0d", ac);
        for (k = 0; k < 8; k = k + 1) begin
            aop = 2'b10; f3 = k; f75 = 0; #1; $display("ACT 10 %0d 0 %0d", k, ac);
            if (k == 0 || k == 5) begin f75 = 1; #1; $display("ACT 10 %0d 1 %0d", k, ac); end
        end
        for (k = 0; k < 8; k = k + 1) begin
            aop = 2'b11; f3 = k; f75 = 0; #1; $display("ACT 11 %0d 0 %0d", k, ac);
            if (k == 5) begin f75 = 1; #1; $display("ACT 11 %0d 1 %0d", k, ac); end
        end
        $finish;
    end
endmodule
