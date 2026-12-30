// Next-PC selection: PC+4, PC+imm (branch/JAL) or (rs1+imm)&~1 (JALR)
module next_pc_logic (
    input  wire [31:0] pc,
    input  wire [31:0] imm,
    input  wire [31:0] alu_result,    // rs1 + imm when the instruction is JALR
    input  wire        branch_taken,
    input  wire        jump,
    input  wire        jalr,
    output wire [31:0] pc_plus4,
    output wire [31:0] next_pc
);
    wire [31:0] pc_target = pc + imm;
    wire [31:0] pc_jalr   = {alu_result[31:1], 1'b0};
    assign pc_plus4 = pc + 32'd4;
    assign next_pc  = jalr                    ? pc_jalr   :
                      (jump | branch_taken)   ? pc_target :
                                                pc_plus4;
endmodule
