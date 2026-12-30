// Program Counter: 32-bit register, synchronous active-high reset to 0
module pc_reg (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] next_pc,
    output reg  [31:0] pc
);
    always @(posedge clk) begin
        if (rst) pc <= 32'h0000_0000;
        else     pc <= next_pc;
    end
endmodule
