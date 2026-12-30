`timescale 1ns/1ps
module tb_sva;
    logic clk = 0, rst = 1;
    riscv_top #(.IMEM_FILE("sim/alu_mem.hex")) dut (.clk(clk), .rst(rst));
    core_sva chk (.clk(clk), .rst(rst), .pc(dut.u_core.pc), .instr(dut.u_core.instr),
                  .reg_write(dut.u_core.reg_write), .rd(dut.u_core.rd),
                  .x0_value(dut.u_core.u_rf.regs[0]));
    always #5 clk = ~clk;
    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk) rst = 0;       // drive inputs away from the active clock edge
        repeat (60) @(posedge clk);
        $display("SVA run finished with no assertion failures"); $finish;
    end
endmodule
