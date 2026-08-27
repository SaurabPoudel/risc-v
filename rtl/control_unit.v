// ============================================================================
// Module: Control Unit
// Description: Decodes opcode, funct3, and funct7 fields to generate
//              control signals for the datapath.
//
// Control Signals:
//   reg_write  — Enable register file write
//   mem_read   — Enable data memory read
//   mem_write  — Enable data memory write
//   mem_to_reg — Select memory data (1) or ALU result (0) for write-back
//   alu_src    — Select immediate (1) or rs2 (0) as ALU operand B
//   branch     — Instruction is a branch
//   jump       — Instruction is JAL
//   alu_ctrl   — 4-bit ALU control
//   lui        — Instruction is LUI (pass immediate directly)
// ============================================================================

module control_unit (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,
    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg        mem_to_reg,
    output reg        alu_src,
    output reg        branch,
    output reg        jump,
    output reg  [3:0] alu_ctrl,
    output reg        lui
);

    always @(*) begin
        // Safe defaults: no writes, no reads, no branches
        reg_write  = 1'b0;
        mem_read   = 1'b0;
        mem_write  = 1'b0;
        mem_to_reg = 1'b0;
        alu_src    = 1'b0;
        branch     = 1'b0;
        jump       = 1'b0;
        alu_ctrl   = 4'b0000;
        lui        = 1'b0;

        case (opcode)
            // ---- R-type: ADD, SUB, AND, OR, XOR, SLT, SLL, SRL, SRA, SLTU ----
            7'b0110011: begin
                reg_write = 1'b1;
                alu_src   = 1'b0;  // rs2 as operand B
                case (funct3)
                    3'b000: alu_ctrl = (funct7[5]) ? 4'b0001 : 4'b0000; // SUB : ADD
                    3'b111: alu_ctrl = 4'b0010; // AND
                    3'b110: alu_ctrl = 4'b0011; // OR
                    3'b100: alu_ctrl = 4'b0100; // XOR
                    3'b010: alu_ctrl = 4'b0101; // SLT
                    3'b001: alu_ctrl = 4'b0110; // SLL
                    3'b101: alu_ctrl = (funct7[5]) ? 4'b1000 : 4'b0111; // SRA : SRL
                    3'b011: alu_ctrl = 4'b1001; // SLTU
                    default: alu_ctrl = 4'b0000;
                endcase
            end

            // ---- I-type ALU: ADDI, ANDI, ORI, XORI, SLTI, SLLI, SRLI, SRAI, SLTIU ----
            7'b0010011: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;  // Immediate as operand B
                case (funct3)
                    3'b000: alu_ctrl = 4'b0000; // ADDI
                    3'b111: alu_ctrl = 4'b0010; // ANDI
                    3'b110: alu_ctrl = 4'b0011; // ORI
                    3'b100: alu_ctrl = 4'b0100; // XORI
                    3'b010: alu_ctrl = 4'b0101; // SLTI
                    3'b001: alu_ctrl = 4'b0110; // SLLI
                    3'b101: alu_ctrl = (funct7[5]) ? 4'b1000 : 4'b0111; // SRAI : SRLI
                    3'b011: alu_ctrl = 4'b1001; // SLTIU
                    default: alu_ctrl = 4'b0000;
                endcase
            end

            // ---- LW (I-type load) ----
            7'b0000011: begin
                reg_write  = 1'b1;
                mem_read   = 1'b1;
                mem_to_reg = 1'b1;
                alu_src    = 1'b1;  // base + offset
                alu_ctrl   = 4'b0000; // ADD for address calculation
            end

            // ---- SW (S-type store) ----
            7'b0100011: begin
                mem_write = 1'b1;
                alu_src   = 1'b1;  // base + offset
                alu_ctrl  = 4'b0000; // ADD for address calculation
            end

            // ---- B-type: BEQ, BNE ----
            7'b1100011: begin
                branch   = 1'b1;
                alu_src  = 1'b0;   // Compare rs1 and rs2
                alu_ctrl = 4'b0001; // SUB to compute (rs1 - rs2), check zero
            end

            // ---- LUI (U-type) ----
            7'b0110111: begin
                reg_write = 1'b1;
                lui       = 1'b1;
            end

            // ---- JAL (J-type) ----
            7'b1101111: begin
                reg_write = 1'b1;
                jump      = 1'b1;
            end

            default: begin
                // All signals remain at safe defaults (NOPs)
            end
        endcase
    end

endmodule
