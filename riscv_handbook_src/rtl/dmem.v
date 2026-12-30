// Data memory: byte-addressable view of a word array.
// Supports LB/LH/LW/LBU/LHU and SB/SH/SW. Accesses must be naturally aligned.
module dmem #(
    parameter DEPTH = 256                      // words
)(
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [2:0]  funct3,                 // access size / signedness
    input  wire [31:0] addr,                   // byte address
    input  wire [31:0] wdata,
    output reg  [31:0] rdata
);
    localparam AW = $clog2(DEPTH);
    reg [31:0] mem [0:DEPTH-1];
    integer i;
    initial begin
        for (i = 0; i < DEPTH; i = i + 1) mem[i] = 32'b0;
    end

    wire [AW-1:0] widx = addr[AW+1:2];
    wire [1:0]    boff = addr[1:0];
    wire [31:0]   word = mem[widx];

    // ---------- write: build a byte-lane mask, then read-modify-write the word ----------
    reg [31:0] wmask, wdata_sh;
    always @(*) begin
        case (funct3[1:0])
            2'b00:   begin wmask = 32'h0000_00FF << (8*boff); wdata_sh = wdata << (8*boff); end // SB
            2'b01:   begin wmask = 32'h0000_FFFF << (8*boff); wdata_sh = wdata << (8*boff); end // SH
            default: begin wmask = 32'hFFFF_FFFF;             wdata_sh = wdata;             end // SW
        endcase
    end
    always @(posedge clk) begin
        if (mem_write) mem[widx] <= (word & ~wmask) | (wdata_sh & wmask);
    end

    // ---------- read: shift the addressed byte/half to bit 0, then extend ----------
    wire [31:0] sh = word >> (8*boff);
    always @(*) begin
        rdata = 32'b0;
        if (mem_read) begin
            case (funct3)
                3'b000:  rdata = {{24{sh[7]}},  sh[7:0]};     // LB
                3'b001:  rdata = {{16{sh[15]}}, sh[15:0]};    // LH
                3'b010:  rdata = word;                        // LW
                3'b100:  rdata = {24'b0, sh[7:0]};            // LBU
                3'b101:  rdata = {16'b0, sh[15:0]};           // LHU
                default: rdata = word;
            endcase
        end
    end
endmodule
