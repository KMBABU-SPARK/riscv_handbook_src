`timescale 1ns/1ps
// Generic regression testbench: loads a program and compares the final register file
// and data memory against the output of the Python reference simulator.
// Usage: vvp sim.vvp +HEX=sim/x.hex +EXPREG=sim/x.exp_regs.hex +EXPMEM=sim/x.exp_mem.hex
module tb_regress;
    reg clk = 1'b0;
    reg rst = 1'b1;
    integer timeout;
    integer errors = 0, i;
    integer cycles = 0;                         // clock cycles since reset release
    integer instret = 0;                        // instructions completed
    reg [8*128-1:0] hexfile, regfile_exp, memfile_exp;
    reg [31:0] exp_regs [0:31];
    reg [31:0] exp_mem  [0:63];

    riscv_top dut (.clk(clk), .rst(rst));
    always #5 clk = ~clk;

    always @(posedge clk) if (!rst) begin
        assert (dut.u_core.pc[1:0] == 2'b00) else begin
            $display("ASSERT FAIL: PC misaligned %h", dut.u_core.pc); errors = errors + 1; end
        assert (dut.u_core.u_rf.regs[0] === 32'b0) else begin
            $display("ASSERT FAIL: x0 != 0"); errors = errors + 1; end
    end

    always @(posedge clk) if (!rst && dut.u_core.instr !== 32'h0000006F) begin
        cycles = cycles + 1; instret = instret + 1;   // single-cycle core: 1 instruction per cycle
    end

    initial begin
        if (!$value$plusargs("HEX=%s", hexfile))       begin $display("need +HEX=");    $finish; end
        if (!$value$plusargs("EXPREG=%s", regfile_exp)) begin $display("need +EXPREG="); $finish; end
        if (!$value$plusargs("EXPMEM=%s", memfile_exp)) begin $display("need +EXPMEM="); $finish; end
        $readmemh(hexfile, dut.u_imem.mem);
        $readmemh(regfile_exp, exp_regs);
        $readmemh(memfile_exp, exp_mem);
        if ($test$plusargs("VCD")) begin $dumpfile("sim/regress.vcd"); $dumpvars(0, tb_regress); end

        repeat (2) @(posedge clk);
        #1 rst = 1'b0;
        timeout = 0;                            // run until the halt instruction (jal x0,0) is fetched
        while (dut.u_core.instr !== 32'h0000006F && timeout < 10000) begin
            @(posedge clk); #1 timeout = timeout + 1;
        end
        if (timeout >= 10000) begin $display("TIMEOUT"); errors = errors + 1; end
        @(negedge clk);
        for (i = 0; i < 32; i = i + 1)
            if (dut.u_core.u_rf.regs[i] !== exp_regs[i]) begin
                $display("FAIL  x%0d = %08h, expected %08h", i, dut.u_core.u_rf.regs[i], exp_regs[i]);
                errors = errors + 1;
            end
        for (i = 0; i < 64; i = i + 1)
            if (dut.u_dmem.mem[i] !== exp_mem[i]) begin
                $display("FAIL  mem[%0d] = %08h, expected %08h", i, dut.u_dmem.mem[i], exp_mem[i]);
                errors = errors + 1;
            end
        $display("cycles=%0d instructions=%0d CPI=%0d.%02d", cycles, instret, (cycles*100/instret)/100, (cycles*100/instret)%100);
        if (errors == 0) $display("*** REGRESS PASS (%0s) ***", hexfile);
        else             $display("*** REGRESS FAIL (%0s): %0d error(s) ***", hexfile, errors);
        $finish;
    end
endmodule
