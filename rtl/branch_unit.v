// ============================================================================
// Module: Branch Unit
// Description: Determines whether a branch is taken based on funct3
//              and the ALU zero flag. Also handles JAL.
//
// Branch conditions (funct3):
//   3'b000 : BEQ  — branch if rs1 == rs2 (zero == 1)
//   3'b001 : BNE  — branch if rs1 != rs2 (zero == 0)
//
// Output:
//   pc_src — Selects branch/jump target (1) or PC+4 (0)
// ============================================================================

module branch_unit (
    input  wire        branch,     // Branch instruction signal
    input  wire        jump,       // Jump instruction signal (JAL)
    input  wire        zero,       // ALU zero flag
    input  wire [2:0]  funct3,     // Branch type selector
    output reg         pc_src      // 1 = take branch/jump, 0 = PC+4
);

    always @(*) begin
        if (jump) begin
            pc_src = 1'b1;  // JAL always jumps
        end
        else if (branch) begin
            case (funct3)
                3'b000:  pc_src = zero;   // BEQ: taken if equal (zero == 1)
                3'b001:  pc_src = ~zero;  // BNE: taken if not equal (zero == 0)
                default: pc_src = 1'b0;   // Unsupported branch: not taken
            endcase
        end
        else begin
            pc_src = 1'b0;  // No branch or jump
        end
    end

endmodule
