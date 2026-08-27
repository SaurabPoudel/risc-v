// ============================================================================
// Module: Instruction Memory (ROM)
// Description: Read-only memory holding the program instructions.
//              Word-addressed: addr[31:2] selects the word.
//              Initialized from external hex file "program.hex".
//              Size: 256 words = 1 KB (sufficient for academic demos).
// ============================================================================

module instruction_memory (
    input  wire [31:0] addr,        // Byte address from PC
    output wire [31:0] instruction  // 32-bit fetched instruction
);

    // 256 x 32-bit instruction memory (1 KB)
    reg [31:0] mem [0:255];

    // Word-aligned read: ignore lower 2 bits (byte offset)
    assign instruction = mem[addr[9:2]];

    // Load program from hex file at simulation start
    initial begin
        $readmemh("program.hex", mem);
    end

endmodule
