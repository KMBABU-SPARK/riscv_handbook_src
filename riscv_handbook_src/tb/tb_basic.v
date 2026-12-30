`timescale 1ns/1ps
// Self-checking testbench for sim/basic.hex (ADDI, ADD, SUB, SW, LW, BEQ, JAL)
module tb_basic;
    reg clk = 1'b0;
    reg rst = 1'b1;
    integer timeout;
    integer errors = 0;
    integer cycle  = 0;

    riscv_top #(.IMEM_FILE("sim/basic.hex")) dut (.clk(clk), .rst(rst));

    always #5 clk = ~clk;                       // 100 MHz, period 10 ns

    // ---------- cycle trace (sampled just before each rising edge) ----------
    always @(negedge clk) if (!rst) begin
        cycle = cycle + 1;
        $display("c%0d pc=%08h instr=%08h alu=%08h we=%b rd=x%0d wb=%08h",
                 cycle, dut.u_core.pc, dut.u_core.instr, dut.u_core.alu_result,
                 dut.u_core.reg_write, dut.u_core.rd, dut.u_core.rd_data);
    end

    // ---------- assertion-style checks (run every cycle) ----------
    always @(posedge clk) if (!rst) begin
        assert (dut.u_core.pc[1:0] == 2'b00) else begin
            $display("ASSERT FAIL: PC not word aligned: %h", dut.u_core.pc); errors = errors + 1; end
        assert (dut.u_core.u_rf.regs[0] === 32'b0) else begin
            $display("ASSERT FAIL: x0 is not zero"); errors = errors + 1; end
    end

    task check_reg(input [4:0] n, input [31:0] expected);
        begin
            if (dut.u_core.u_rf.regs[n] !== expected) begin
                $display("FAIL  x%0d = %08h, expected %08h", n, dut.u_core.u_rf.regs[n], expected);
                errors = errors + 1;
            end else
                $display("PASS  x%0d = %08h", n, expected);
        end
    endtask

    initial begin
        $dumpfile("sim/basic.vcd");
        $dumpvars(0, tb_basic);
        repeat (2) @(posedge clk);              // hold reset for 2 cycles
        #1 rst = 1'b0;
        timeout = 0;                            // run until the halt instruction (jal x0,0) is fetched
        while (dut.u_core.instr !== 32'h0000006F && timeout < 200) begin
            @(posedge clk); #1 timeout = timeout + 1;
        end
        if (timeout >= 200) begin $display("TIMEOUT"); errors = errors + 1; end
        check_reg(5'd1, 32'd5);   check_reg(5'd2, 32'd10);
        check_reg(5'd3, 32'd15);  check_reg(5'd4, 32'd5);
        check_reg(5'd5, 32'd15);  check_reg(5'd6, 32'd0);    // skipped by BEQ
        check_reg(5'd7, 32'd1);
        if (dut.u_dmem.mem[0] !== 32'd15) begin
            $display("FAIL  mem[0] = %08h, expected 0000000f", dut.u_dmem.mem[0]); errors = errors + 1;
        end else $display("PASS  mem[0] = 0000000f");
        if (errors == 0) $display("*** TEST PASSED ***");
        else             $display("*** TEST FAILED: %0d error(s) ***", errors);
        $finish;
    end
endmodule
