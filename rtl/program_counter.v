// ============================================================================
// Module: Program Counter (PC)
// Description: 32-bit program counter with synchronous reset.
//              Increments by 4 each cycle (word-aligned instructions).
//              Supports branch/jump target via pc_next input.
// ============================================================================

module program_counter (
    input  wire        clk,
    input  wire        reset,
    input  wire [31:0] pc_next,   // Next PC value (PC+4, branch, or jump target)
    output reg  [31:0] pc         // Current program counter
);

    always @(posedge clk or posedge reset) begin
        if (reset)
            pc <= 32'h0000_0000;  // Reset vector at address 0
        else
            pc <= pc_next;
    end

endmodule
