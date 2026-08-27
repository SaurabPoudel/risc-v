// ============================================================================
// Module: Data Memory
// Description: Simple 32-bit read/write data memory for LW/SW.
//              Word-addressed: addr[31:2] selects the 32-bit word.
//              This is a simplified memory for academic demonstration.
//              Size: 256 words = 1 KB.
//
// Addressing: The CPU provides a byte address. We use addr[9:2] to
//             index into the word array (ignoring the lower 2 bits).
//             This means all accesses must be word-aligned.
// ============================================================================

module data_memory (
    input  wire        clk,
    input  wire        mem_read,    // Read enable
    input  wire        mem_write,   // Write enable
    input  wire [31:0] addr,        // Byte address
    input  wire [31:0] write_data,  // Data to write (SW)
    output wire [31:0] read_data    // Data read (LW)
);

    // 256 x 32-bit data memory (1 KB)
    reg [31:0] mem [0:255];

    // Synchronous write
    always @(posedge clk) begin
        if (mem_write)
            mem[addr[9:2]] <= write_data;
    end

    // Asynchronous read (single-cycle design requirement)
    assign read_data = (mem_read) ? mem[addr[9:2]] : 32'd0;

    // Initialize memory to 0 for simulation
    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'd0;
    end

endmodule
