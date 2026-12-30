// Concurrent assertions (SystemVerilog). Works in Verilator (--assert) and QuestaSim.
module core_sva (
    input logic        clk, rst,
    input logic [31:0] pc,
    input logic [31:0] instr,
    input logic        reg_write,
    input logic [4:0]  rd,
    input logic [31:0] x0_value
);
    // PC is always word aligned once out of reset
    a_pc_aligned: assert property (@(posedge clk) disable iff (rst) pc[1:0] == 2'b00)
        else $error("PC misaligned: %h", pc);
    // x0 never changes
    a_x0_zero:    assert property (@(posedge clk) disable iff (rst) x0_value == 32'b0)
        else $error("x0 corrupted");
    // PC resets to 0
    a_reset_pc:   assert property (@(posedge clk) rst |=> pc == 32'b0)
        else $error("PC not 0 after reset");
    // No X/Z on the instruction bus after reset
    a_instr_known: assert property (@(posedge clk) disable iff (rst) !$isunknown(instr))
        else $error("instruction contains X");
endmodule
