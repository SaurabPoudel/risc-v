// ============================================================================
// Module: Register File
// Description: 32 x 32-bit RISC-V register file.
//              - Two asynchronous read ports (rs1, rs2)
//              - One synchronous write port (rd)
//              - Register x0 is hardwired to zero
// ============================================================================

module register_file (
    input  wire        clk,
    input  wire        reg_write,   // Write enable
    input  wire [4:0]  rs1_addr,    // Read port 1 address
    input  wire [4:0]  rs2_addr,    // Read port 2 address
    input  wire [4:0]  rd_addr,     // Write port address
    input  wire [31:0] rd_data,     // Write data
    output wire [31:0] rs1_data,    // Read data 1
    output wire [31:0] rs2_data     // Read data 2
);

    // 32 registers, each 32 bits wide
    reg [31:0] registers [0:31];

    // Asynchronous reads — x0 always returns 0
    assign rs1_data = (rs1_addr == 5'd0) ? 32'd0 : registers[rs1_addr];
    assign rs2_data = (rs2_addr == 5'd0) ? 32'd0 : registers[rs2_addr];

    // Synchronous write — writes to x0 are silently ignored
    always @(posedge clk) begin
        if (reg_write && (rd_addr != 5'd0)) begin
            registers[rd_addr] <= rd_data;
        end
    end

    // Initialize all registers to 0 for simulation
    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1)
            registers[i] = 32'd0;
    end

endmodule
