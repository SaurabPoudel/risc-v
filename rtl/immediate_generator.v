// ============================================================================
// Module: Immediate Generator
// Description: Extracts and sign-extends the immediate value from the
//              32-bit instruction based on instruction type.
//
// Immediate formats (from RISC-V spec):
//   I-type: imm[11:0]                          = inst[31:20]
//   S-type: imm[11:5|4:0]                      = {inst[31:25], inst[11:7]}
//   B-type: imm[12|10:5|4:1|11]                = {inst[31], inst[7], inst[30:25], inst[11:8], 1'b0}
//   U-type: imm[31:12]                         = {inst[31:12], 12'b0}
//   J-type: imm[20|10:1|11|19:12]              = {inst[31], inst[19:12], inst[20], inst[30:21], 1'b0}
//
// All immediates are sign-extended to 32 bits.
// ============================================================================

module immediate_generator (
    input  wire [31:0] instruction,
    output reg  [31:0] imm_out
);

    wire [6:0] opcode = instruction[6:0];

    always @(*) begin
        case (opcode)
            // I-type: ADDI, ANDI, ORI, XORI, SLTI, LW, JALR
            7'b0010011, // OP-IMM (ADDI, ANDI, etc.)
            7'b0000011: // LOAD (LW)
                imm_out = {{20{instruction[31]}}, instruction[31:20]};

            // S-type: SW
            7'b0100011: // STORE
                imm_out = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};

            // B-type: BEQ, BNE
            7'b1100011: // BRANCH
                imm_out = {{19{instruction[31]}}, instruction[31], instruction[7],
                           instruction[30:25], instruction[11:8], 1'b0};

            // U-type: LUI, AUIPC
            7'b0110111, // LUI
            7'b0010111: // AUIPC
                imm_out = {instruction[31:12], 12'b0};

            // J-type: JAL
            7'b1101111: // JAL
                imm_out = {{11{instruction[31]}}, instruction[31], instruction[19:12],
                           instruction[20], instruction[30:21], 1'b0};

            default:
                imm_out = 32'd0;
        endcase
    end

endmodule
