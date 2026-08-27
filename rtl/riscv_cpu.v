// ============================================================================
// Module: riscv_cpu (Top-Level)
// Description: Single-cycle 32-bit RISC-V CPU implementing RV32I subset.
//
// Datapath:
//   PC → Instruction Memory → Decode → Register File → ALU → Data Memory → Write-Back
//                                                        ↑
//                                            Branch/Jump → Next PC
//
// Supported instructions:
//   R-type: ADD, SUB, AND, OR, XOR, SLT, SLL, SRL, SRA, SLTU
//   I-type: ADDI, ANDI, ORI, XORI, SLTI, SLLI, SRLI, SRAI, SLTIU, LW
//   S-type: SW
//   B-type: BEQ, BNE
//   U-type: LUI
//   J-type: JAL
// ============================================================================

module riscv_cpu (
    input wire clk,
    input wire reset
);

    // ======================================================================
    // Internal wires
    // ======================================================================

    // Program Counter
    wire [31:0] pc_current;       // Current PC
    wire [31:0] pc_plus4;         // PC + 4
    wire [31:0] pc_branch_target; // PC + immediate (branch/jump target)
    wire [31:0] pc_next;          // Next PC (selected by pc_src)

    // Instruction
    wire [31:0] instruction;

    // Instruction fields
    wire [6:0]  opcode  = instruction[6:0];
    wire [4:0]  rd      = instruction[11:7];
    wire [2:0]  funct3  = instruction[14:12];
    wire [4:0]  rs1     = instruction[19:15];
    wire [4:0]  rs2     = instruction[24:20];
    wire [6:0]  funct7  = instruction[31:25];

    // Control signals
    wire        reg_write;
    wire        mem_read;
    wire        mem_write;
    wire        mem_to_reg;
    wire        alu_src;
    wire        branch;
    wire        jump;
    wire [3:0]  alu_ctrl;
    wire        lui;

    // Register file outputs
    wire [31:0] rs1_data;
    wire [31:0] rs2_data;

    // Immediate
    wire [31:0] imm;

    // ALU
    wire [31:0] alu_operand_b;
    wire [31:0] alu_result;
    wire        zero;

    // Data memory
    wire [31:0] mem_read_data;

    // Write-back data
    wire [31:0] write_back_data;

    // Branch/Jump
    wire        pc_src;

    // ======================================================================
    // PC Logic
    // ======================================================================

    // PC + 4: next sequential instruction
    assign pc_plus4 = pc_current + 32'd4;

    // Branch/Jump target: PC + sign-extended immediate
    assign pc_branch_target = pc_current + imm;

    // Next PC multiplexer: select branch/jump target or PC+4
    assign pc_next = (pc_src) ? pc_branch_target : pc_plus4;

    // Program Counter register
    program_counter u_pc (
        .clk    (clk),
        .reset  (reset),
        .pc_next(pc_next),
        .pc     (pc_current)
    );

    // ======================================================================
    // Instruction Fetch
    // ======================================================================

    instruction_memory u_imem (
        .addr       (pc_current),
        .instruction(instruction)
    );

    // ======================================================================
    // Control Unit
    // ======================================================================

    control_unit u_ctrl (
        .opcode   (opcode),
        .funct3   (funct3),
        .funct7   (funct7),
        .reg_write(reg_write),
        .mem_read (mem_read),
        .mem_write(mem_write),
        .mem_to_reg(mem_to_reg),
        .alu_src  (alu_src),
        .branch   (branch),
        .jump     (jump),
        .alu_ctrl (alu_ctrl),
        .lui      (lui)
    );

    // ======================================================================
    // Immediate Generator
    // ======================================================================

    immediate_generator u_immgen (
        .instruction(instruction),
        .imm_out    (imm)
    );

    // ======================================================================
    // Register File
    // ======================================================================

    register_file u_regfile (
        .clk      (clk),
        .reg_write(reg_write),
        .rs1_addr (rs1),
        .rs2_addr (rs2),
        .rd_addr  (rd),
        .rd_data  (write_back_data),
        .rs1_data (rs1_data),
        .rs2_data (rs2_data)
    );

    // ======================================================================
    // ALU
    // ======================================================================

    // ALU operand B multiplexer: immediate or rs2
    assign alu_operand_b = (alu_src) ? imm : rs2_data;

    alu u_alu (
        .a       (rs1_data),
        .b       (alu_operand_b),
        .alu_ctrl(alu_ctrl),
        .result  (alu_result),
        .zero    (zero)
    );

    // ======================================================================
    // Data Memory
    // ======================================================================

    data_memory u_dmem (
        .clk       (clk),
        .mem_read  (mem_read),
        .mem_write (mem_write),
        .addr      (alu_result),
        .write_data(rs2_data),
        .read_data (mem_read_data)
    );

    // ======================================================================
    // Branch Unit
    // ======================================================================

    branch_unit u_branch (
        .branch(branch),
        .jump  (jump),
        .zero  (zero),
        .funct3(funct3),
        .pc_src(pc_src)
    );

    // ======================================================================
    // Write-Back Multiplexer
    // ======================================================================
    // Select write-back data:
    //   - LUI:       immediate value directly
    //   - JAL:       PC + 4 (return address)
    //   - LW:        data memory output
    //   - Otherwise: ALU result
    assign write_back_data = (lui)        ? imm :
                             (jump)       ? pc_plus4 :
                             (mem_to_reg) ? mem_read_data :
                                            alu_result;

endmodule
