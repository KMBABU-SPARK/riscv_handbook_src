// Top level for simulation: core + instruction memory + data memory
module riscv_top #(
    parameter IMEM_FILE = "program.hex"
)(
    input wire clk,
    input wire rst
);
    wire [31:0] imem_addr, imem_rdata, dmem_addr, dmem_wdata, dmem_rdata;
    wire        dmem_we, dmem_re;
    wire [2:0]  dmem_funct3;

    riscv_core u_core (.clk(clk), .rst(rst),
        .imem_addr(imem_addr), .imem_rdata(imem_rdata),
        .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_we(dmem_we),
        .dmem_re(dmem_re), .dmem_funct3(dmem_funct3), .dmem_rdata(dmem_rdata));

    imem #(.DEPTH(256), .INIT_FILE(IMEM_FILE)) u_imem (.addr(imem_addr), .instr(imem_rdata));

    dmem #(.DEPTH(256)) u_dmem (.clk(clk), .mem_read(dmem_re), .mem_write(dmem_we),
        .funct3(dmem_funct3), .addr(dmem_addr), .wdata(dmem_wdata), .rdata(dmem_rdata));
endmodule
