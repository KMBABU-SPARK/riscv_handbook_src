`timescale 1ns/1ps
// Unit checks for every block in Chapter 5 (the "verification example" of each section)
`include "riscv_defs.vh"
module tb_units;
    reg clk = 0; always #5 clk = ~clk;
    integer errors = 0;
    task chk(input [255:0] name, input [31:0] got, input [31:0] exp);
        begin
            if (got !== exp) begin $display("FAIL %0s: got %h expected %h", name, got, exp); errors = errors + 1; end
            else $display("PASS %0s = %h", name, got);
        end
    endtask

    // ---- pc_reg ----
    reg rst = 1; reg [31:0] npc = 32'h10; wire [31:0] pc;
    pc_reg u_pc (.clk(clk), .rst(rst), .next_pc(npc), .pc(pc));
    // ---- regfile ----
    reg we = 0; reg [4:0] ra1 = 0, ra2 = 0, wa = 0; reg [31:0] wd = 0; wire [31:0] rd1, rd2;
    regfile u_rf (.clk(clk), .we(we), .rs1_addr(ra1), .rs2_addr(ra2), .rd_addr(wa), .rd_data(wd), .rs1_data(rd1), .rs2_data(rd2));
    // ---- alu ----
    reg [31:0] a = 0, b = 0; reg [3:0] actl = 0; wire [31:0] ar; wire az;
    alu u_alu (.a(a), .b(b), .alu_ctrl(actl), .result(ar), .zero(az));
    // ---- imm_gen / decoder ----
    reg [31:0] ins = 0; wire [31:0] imm;
    imm_gen u_imm (.instr(ins), .imm(imm));
    wire [6:0] d_op, d_f7; wire [4:0] d_rd, d_rs1, d_rs2; wire [2:0] d_f3;
    decoder u_dec (.instr(ins), .opcode(d_op), .rd(d_rd), .funct3(d_f3), .rs1(d_rs1), .rs2(d_rs2), .funct7(d_f7));
    // ---- control ----
    reg [6:0] opc = 0;
    wire c_rw, c_sb, c_mr, c_mw, c_br, c_j, c_jr; wire [1:0] c_sa, c_rs, c_ao;
    control_unit u_ctl (.opcode(opc), .reg_write(c_rw), .alu_src_a(c_sa), .alu_src_b(c_sb), .mem_read(c_mr),
        .mem_write(c_mw), .result_src(c_rs), .branch(c_br), .jump(c_j), .jalr(c_jr), .alu_op(c_ao));
    // ---- alu_control ----
    reg [1:0] aop = 0; reg [2:0] f3 = 0; reg f75 = 0; wire [3:0] actl_o;
    alu_control u_actl (.alu_op(aop), .funct3(f3), .funct7_5(f75), .alu_ctrl(actl_o));
    // ---- branch / next pc ----
    reg [31:0] bs1 = 0, bs2 = 0; reg [2:0] bf3 = 0; reg bbr = 1; wire btk;
    branch_unit u_br (.rs1_data(bs1), .rs2_data(bs2), .funct3(bf3), .branch(bbr), .branch_taken(btk));
    reg [31:0] npc_pc = 0, npc_imm = 0, npc_alu = 0; reg npc_tk = 0, npc_j = 0, npc_jr = 0; wire [31:0] npc_p4, npc_out;
    next_pc_logic u_npc (.pc(npc_pc), .imm(npc_imm), .alu_result(npc_alu), .branch_taken(npc_tk), .jump(npc_j), .jalr(npc_jr), .pc_plus4(npc_p4), .next_pc(npc_out));
    // ---- memories ----
    reg [31:0] ia = 0; wire [31:0] iw;
    imem #(.INIT_FILE("sim/basic.hex")) u_im (.addr(ia), .instr(iw));
    reg mr = 0, mw = 0; reg [2:0] mf3 = 0; reg [31:0] ma = 0, mwd = 0; wire [31:0] mrd;
    dmem u_dm (.clk(clk), .mem_read(mr), .mem_write(mw), .funct3(mf3), .addr(ma), .wdata(mwd), .rdata(mrd));

    task store(input [2:0] f, input [31:0] ad, input [31:0] d); begin
        @(negedge clk); mw = 1; mf3 = f; ma = ad; mwd = d; @(negedge clk); mw = 0; end endtask
    task load(input [2:0] f, input [31:0] ad); begin mr = 1; mf3 = f; ma = ad; #1; end endtask

    initial begin
        // pc_reg
        @(negedge clk); #1 chk("pc after reset", pc, 0);
        rst = 0; @(negedge clk); #1 chk("pc after next_pc=0x10", pc, 32'h10);
        rst = 1; @(negedge clk); #1 chk("pc after reset again", pc, 0);
        // regfile
        @(negedge clk); we = 1; wa = 5; wd = 32'hDEADBEEF; @(negedge clk);
        wa = 0; wd = 32'hFFFFFFFF; @(negedge clk); we = 0; ra1 = 5; ra2 = 0; #1;
        chk("x5 read", rd1, 32'hDEADBEEF); chk("x0 read (write ignored)", rd2, 0);
        // alu
        a = 5; b = 10; actl = `ALU_SUB; #1; chk("alu SUB 5-10", ar, 32'hFFFFFFFB);
        a = 32'hFFFFFFFF; b = 1; actl = `ALU_SLT; #1;  chk("alu SLT -1<1", ar, 1);
        actl = `ALU_SLTU; #1; chk("alu SLTU 0xFFFFFFFF<1", ar, 0);
        a = 32'h80000000; b = 4; actl = `ALU_SRA; #1; chk("alu SRA", ar, 32'hF8000000);
        actl = `ALU_SRL; #1; chk("alu SRL", ar, 32'h08000000);
        a = 1; b = 31; actl = `ALU_SLL; #1; chk("alu SLL 1<<31", ar, 32'h80000000);
        a = 7; b = 7; actl = `ALU_SUB; #1; chk("alu zero flag", az, 1);
        // imm_gen
        ins = 32'hFFF00093; #1; chk("imm I addi x1,x0,-1", imm, 32'hFFFFFFFF);
        ins = 32'h00302223; #1; chk("imm S sw x3,4(x0)", imm, 4);
        ins = 32'h00518463; #1; chk("imm B beq +8", imm, 8);
        ins = 32'hFE518AE3; #1; chk("imm B beq -12", imm, 32'hFFFFFFF4);
        ins = 32'h123452B7; #1; chk("imm U lui", imm, 32'h12345000);
        ins = 32'hFFDFF06F; #1; chk("imm J jal x0,-4", imm, 32'hFFFFFFFC);
        // decoder
        ins = 32'h40110233; #1; chk("dec opcode", d_op, 7'h33); chk("dec rd", d_rd, 4); chk("dec rs1", d_rs1, 2);
        chk("dec rs2", d_rs2, 1); chk("dec funct3", d_f3, 0); chk("dec funct7", d_f7, 7'h20);
        // control
        opc = `OP_LOAD; #1; chk("ctl LW {rw,mr,sb,rs}", {c_rw, c_mr, c_sb, c_rs}, {1'b1,1'b1,1'b1,2'd1});
        opc = `OP_BRANCH; #1; chk("ctl BEQ {rw,br}", {c_rw, c_br}, {1'b0,1'b1});
        opc = 7'b1110011; #1; chk("ctl unknown opcode = NOP (rw)", c_rw, 0);
        // alu_control
        aop = 2'b10; f3 = 0; f75 = 1; #1; chk("actl R sub", actl_o, `ALU_SUB);
        aop = 2'b11; f3 = 0; f75 = 1; #1; chk("actl I addi ignores funct7[5]", actl_o, `ALU_ADD);
        aop = 2'b10; f3 = 3'b101; f75 = 1; #1; chk("actl R sra", actl_o, `ALU_SRA);
        // branch_unit
        bs1 = 32'hFFFFFFFF; bs2 = 1; bf3 = 3'b100; #1; chk("BLT -1<1 taken", btk, 1);
        bf3 = 3'b110; #1; chk("BLTU 0xFFFFFFFF<1 not taken", btk, 0);
        bf3 = 3'b001; #1; chk("BNE taken", btk, 1);
        // next_pc_logic
        npc_pc = 32'h100; npc_imm = 32'hFFFFFFF8; npc_tk = 1; #1; chk("next_pc branch back 8", npc_out, 32'hF8);
        npc_tk = 0; #1; chk("next_pc sequential", npc_out, 32'h104);
        npc_jr = 1; npc_alu = 32'h201; #1; chk("next_pc jalr clears bit0", npc_out, 32'h200);
        // imem
        ia = 32'h4; #1; chk("imem word 1", iw, 32'h00a00113);
        // dmem
        store(3'b010, 32'h40, 32'h11223344);
        load(3'b010, 32'h40); chk("dmem lw", mrd, 32'h11223344);
        load(3'b000, 32'h40); chk("dmem lb @40", mrd, 32'h44);
        load(3'b000, 32'h43); chk("dmem lb @43", mrd, 32'h11);
        load(3'b001, 32'h42); chk("dmem lh @42", mrd, 32'h1122);
        mr = 0; store(3'b000, 32'h41, 32'hAA);
        load(3'b010, 32'h40); chk("dmem sb then lw", mrd, 32'h1122AA44);
        load(3'b100, 32'h41); chk("dmem lbu @41", mrd, 32'hAA);
        load(3'b000, 32'h41); chk("dmem lb @41 (sign-extended)", mrd, 32'hFFFFFFAA);
        mr = 0; store(3'b001, 32'h42, 32'hBEEF); load(3'b010, 32'h40); chk("dmem sh then lw", mrd, 32'hBEEFAA44);
        if (errors == 0) $display("*** UNIT TESTS PASSED ***"); else $display("*** UNIT TESTS FAILED: %0d ***", errors);
        $finish;
    end
endmodule
