// ============================================================================
// Module: ALU (Arithmetic Logic Unit)
// Description: 32-bit ALU supporting RV32I operations.
//
// ALU Control Encoding:
//   4'b0000 : ADD   (a + b)
//   4'b0001 : SUB   (a - b)
//   4'b0010 : AND   (a & b)
//   4'b0011 : OR    (a | b)
//   4'b0100 : XOR   (a ^ b)
//   4'b0101 : SLT   (signed a < signed b ? 1 : 0)
//   4'b0110 : SLL   (a << b[4:0])       — shift left logical
//   4'b0111 : SRL   (a >> b[4:0])       — shift right logical
//   4'b1000 : SRA   (a >>> b[4:0])      — shift right arithmetic
//   4'b1001 : SLTU  (unsigned a < unsigned b ? 1 : 0)
//
// Outputs:
//   result : 32-bit result
//   zero   : 1 if result == 0 (used by branch logic)
// ============================================================================

module alu (
    input  wire [31:0] a,          // Operand A (rs1 data)
    input  wire [31:0] b,          // Operand B (rs2 data or immediate)
    input  wire [3:0]  alu_ctrl,   // ALU control signal
    output reg  [31:0] result,     // ALU result
    output wire        zero        // Zero flag
);

    // Zero flag: asserted when result is zero
    assign zero = (result == 32'd0);

    always @(*) begin
        case (alu_ctrl)
            4'b0000: result = a + b;                              // ADD
            4'b0001: result = a - b;                              // SUB
            4'b0010: result = a & b;                              // AND
            4'b0011: result = a | b;                              // OR
            4'b0100: result = a ^ b;                              // XOR
            4'b0101: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0; // SLT
            4'b0110: result = a << b[4:0];                        // SLL
            4'b0111: result = a >> b[4:0];                        // SRL
            4'b1000: result = $signed(a) >>> b[4:0];              // SRA
            4'b1001: result = (a < b) ? 32'd1 : 32'd0;           // SLTU
            default: result = 32'd0;
        endcase
    end

endmodule
