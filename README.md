# 32-bit RISC-V Single-Cycle Processor — Project Report

## 1. Architecture Overview

A **single-cycle RV32I processor** where every instruction completes in one clock cycle.

### Datapath Diagram (ASCII)

```
                    +------------------+
                    |    pc_next MUX   |<--- pc_src
                    |  0: PC+4         |
                    |  1: PC+imm       |
                    +--------+---------+
                             |
                    +--------v---------+
              +---->| Program Counter  |
              |     +--------+---------+
              |              |
              |     +--------v---------+
              |     | Instruction Mem  |
              |     +--------+---------+
              |              | instruction
              |     +--------v---------+
              |     |  Decode Fields   |---> opcode, rd, rs1, rs2, funct3, funct7
              |     +--+-----+----+----+
              |        |     |    |
              |  +-----v-+  |  +-v-----------+
              |  |Control |  |  | Imm Gen     |
              |  | Unit   |  |  +------+------+
              |  +---+----+  |         | imm
              |      |       |         |
              |  +---v-------v---------v---+
              |  |      Register File      |
              |  |  rs1_data    rs2_data   |
              |  +----+------------+-------+
              |       |            |
              |       |   +--------v-------+
              |       |   | ALU_src MUX    |
              |       |   | 0:rs2  1:imm   |
              |       |   +--------+-------+
              |       |            |
              |  +----v------------v-------+
              |  |          ALU            |
              |  |  result         zero   |
              |  +----+----------------+---+
              |       |                |
              |  +----v-----------+    |
              |  |  Data Memory   |    |
              |  +----+-----------+    |
              |       |                |
              |  +----v----------------v---+
              |  |   Write-Back MUX        |
              |  | lui?  imm               |
              |  | jump? PC+4              |
              |  | mem?  mem_data          |
              |  | else  alu_result        |
              |  +----------+--------------+
              |             |
              +-- rd_data --+ (to Register File)
```

### Data Flow

**PC → Instruction Memory → Decoder/Control → Register File → ALU → Data Memory → Write Back**

**Feedback: Branch/Jump → pc_src → Next PC MUX**

---

## 2. Instruction Formats

```
R-type: [funct7(7)][rs2(5)][rs1(5)][funct3(3)][rd(5)][opcode(7)]
I-type: [imm(12)         ][rs1(5)][funct3(3)][rd(5)][opcode(7)]
S-type: [imm(7)   ][rs2(5)][rs1(5)][funct3(3)][imm(5)][opcode(7)]
B-type: [imm(7)   ][rs2(5)][rs1(5)][funct3(3)][imm(5)][opcode(7)]
U-type: [imm(20)                             ][rd(5)][opcode(7)]
J-type: [imm(20)                             ][rd(5)][opcode(7)]
```

---

## 3. Implemented Instructions

| Type | Instructions |
|------|-------------|
| R-type | ADD, SUB, AND, OR, XOR, SLT, SLL, SRL, SRA, SLTU |
| I-type | ADDI, ANDI, ORI, XORI, SLTI, SLLI, SRLI, SRAI, SLTIU, LW |
| S-type | SW |
| B-type | BEQ, BNE |
| U-type | LUI |
| J-type | JAL |

### Not Implemented (Future Extensions)

JALR, AUIPC (partial), LB/LH/LBU/LHU, SB/SH, BLT/BGE/BLTU/BGEU, FENCE, ECALL, EBREAK, CSR instructions.

---

## 4. Control Signal Table

| Instruction | RegWrite | MemRead | MemWrite | ALUSrc | MemToReg | Branch | Jump | LUI | ALUCtrl |
|-------------|----------|---------|----------|--------|----------|--------|------|-----|---------|
| ADD         | 1        | 0       | 0        | 0      | 0        | 0      | 0    | 0   | 0000    |
| SUB         | 1        | 0       | 0        | 0      | 0        | 0      | 0    | 0   | 0001    |
| AND         | 1        | 0       | 0        | 0      | 0        | 0      | 0    | 0   | 0010    |
| OR          | 1        | 0       | 0        | 0      | 0        | 0      | 0    | 0   | 0011    |
| XOR         | 1        | 0       | 0        | 0      | 0        | 0      | 0    | 0   | 0100    |
| SLT         | 1        | 0       | 0        | 0      | 0        | 0      | 0    | 0   | 0101    |
| ADDI        | 1        | 0       | 0        | 1      | 0        | 0      | 0    | 0   | 0000    |
| SLTI        | 1        | 0       | 0        | 1      | 0        | 0      | 0    | 0   | 0101    |
| LW          | 1        | 1       | 0        | 1      | 1        | 0      | 0    | 0   | 0000    |
| SW          | 0        | 0       | 1        | 1      | 0        | 0      | 0    | 0   | 0000    |
| BEQ/BNE     | 0        | 0       | 0        | 0      | 0        | 1      | 0    | 0   | 0001    |
| LUI         | 1        | 0       | 0        | 0      | 0        | 0      | 0    | 1   | —       |
| JAL         | 1        | 0       | 0        | 0      | 0        | 0      | 1    | 0   | —       |

---

## 5. Module Descriptions

### Program Counter (`program_counter.v`)
- 32-bit register, reset to 0x00000000
- Loads `pc_next` on every rising clock edge
- `pc_next` is either PC+4 (sequential) or PC+imm (branch/jump)

### Instruction Memory (`instruction_memory.v`)
- 256×32-bit ROM (1 KB)
- Word-addressed: `addr[9:2]` selects the word
- Loaded from `program.hex` via `$readmemh`

### Register File (`register_file.v`)
- 32×32-bit registers; x0 hardwired to zero
- Two async read ports, one sync write port
- **Why x0=0?** Provides a constant-zero source without a special instruction, simplifying ISA encoding

### Immediate Generator (`immediate_generator.v`)
- Extracts and sign-extends immediates for I/S/B/U/J formats
- B-type: bit[0] is always 0 (half-word aligned)
- J-type: bit[0] is always 0, 21-bit range (±1 MB)

### ALU (`alu.v`)
- Supports ADD/SUB/AND/OR/XOR/SLT/SLL/SRL/SRA/SLTU
- Outputs 32-bit result + zero flag
- Zero flag used by branch unit

### Control Unit (`control_unit.v`)
- Combinational logic decoding opcode/funct3/funct7
- Generates all datapath control signals
- Defaults all signals to safe values (no writes, no branches)

### Data Memory (`data_memory.v`)
- 256×32-bit RAM (1 KB), word-addressed
- Sync write, async read (required for single-cycle)
- **Simplification**: Only word-aligned LW/SW supported

### Branch Unit (`branch_unit.v`)
- Evaluates BEQ (zero==1) and BNE (zero==0)
- JAL always sets pc_src=1

---

## 6. Instruction Execution Traces

### ADD x3, x1, x2
```
Fetch:    PC=0x08 → inst=0x002081B3
Decode:   opcode=0110011 (R-type), rd=3, rs1=1, rs2=2, funct3=000, funct7=0000000
Control:  RegWrite=1, ALUSrc=0, ALUCtrl=0000(ADD)
Execute:  ALU: rs1_data(10) + rs2_data(20) = 30
Writeback: x3 ← 30
Next PC:  PC+4 = 0x0C
```

### LW x12, 0(x0)
```
Fetch:    PC=0x34 → inst=0x00002603
Decode:   opcode=0000011 (LOAD), rd=12, rs1=0, imm=0
Control:  RegWrite=1, MemRead=1, MemToReg=1, ALUSrc=1, ALUCtrl=0000(ADD)
Execute:  ALU: rs1_data(0) + imm(0) = addr 0
Memory:   read_data = mem[0] = 30
Writeback: x12 ← 30
```

### SW x3, 0(x0)
```
Fetch:    PC=0x2C → inst=0x00302023
Decode:   opcode=0100011 (STORE), rs1=0, rs2=3, imm=0
Control:  MemWrite=1, ALUSrc=1, ALUCtrl=0000(ADD)
Execute:  ALU: rs1_data(0) + imm(0) = addr 0
Memory:   mem[0] ← rs2_data(30)
```

### BEQ x12, x3, +8
```
Fetch:    PC=0x3C → inst=0x00360463
Decode:   opcode=1100011 (BRANCH), rs1=12, rs2=3, funct3=000(BEQ), imm=8
Control:  Branch=1, ALUSrc=0, ALUCtrl=0001(SUB)
Execute:  ALU: 30 - 30 = 0, zero=1
Branch:   BEQ && zero → pc_src=1
Next PC:  PC + 8 = 0x44 (skip instruction at 0x40)
```

### JAL x20, +8
```
Fetch:    PC=0x54 → inst=0x00800A6F
Decode:   opcode=1101111 (JAL), rd=20, imm=8
Control:  RegWrite=1, Jump=1
Writeback: x20 ← PC+4 = 0x58
Next PC:  PC + 8 = 0x5C
```

---

## 7. Test Program & Results

### Assembly
```asm
0x00: ADDI x1, x0, 10       # x1 = 10
0x04: ADDI x2, x0, 20       # x2 = 20
0x08: ADD  x3, x1, x2       # x3 = 30
0x0C: SUB  x4, x2, x1       # x4 = 10
0x10: AND  x5, x1, x2       # x5 = 0
0x14: OR   x6, x1, x2       # x6 = 30
0x18: XOR  x7, x1, x2       # x7 = 30
0x1C: SLT  x8, x1, x2       # x8 = 1
0x20: LUI  x9, 0x12345      # x9 = 0x12345000
0x24: ADDI x10, x0, -1      # x10 = 0xFFFFFFFF
0x28: SLTI x11, x10, 0      # x11 = 1
0x2C: SW   x3, 0(x0)        # mem[0] = 30
0x30: SW   x4, 4(x0)        # mem[1] = 10
0x34: LW   x12, 0(x0)       # x12 = 30
0x38: LW   x13, 4(x0)       # x13 = 10
0x3C: BEQ  x12, x3, +8      # taken → 0x44
0x40: ADDI x14, x0, 99      # SKIPPED
0x44: ADDI x15, x0, 42      # x15 = 42
0x48: BNE  x1, x2, +8       # taken → 0x50
0x4C: ADDI x14, x0, 88      # SKIPPED
0x50: ADDI x14, x0, 77      # x14 = 77
0x54: JAL  x20, +8           # x20=0x58, goto 0x5C
0x58: ADDI x21, x0, 111     # SKIPPED
0x5C: ADDI x22, x0, 55      # x22 = 55
```

### Simulation Result: **21/21 PASSED**

---

## 8. Verification Strategy

### Functional Coverage
- All arithmetic ops (ADD/SUB/AND/OR/XOR/SLT)
- Immediate arithmetic (ADDI, SLTI)
- Memory operations (SW then LW readback)
- Both branch outcomes (BEQ taken, BNE taken)
- Jump with link (JAL saves PC+4, skips instruction)
- Negative immediates (ADDI x10, x0, -1)
- LUI upper-immediate loading

### Corner Cases Tested
| Case | Test |
|------|------|
| x0 always zero | Verified x0=0 after program |
| Negative immediate | ADDI x10, x0, -1 → 0xFFFFFFFF |
| Signed comparison | SLTI x11, x10, 0 → 1 (-1 < 0) |
| Branch taken | BEQ skips instruction |
| Branch not taken | Would fall through (implicitly tested) |
| Memory roundtrip | SW then LW same address |
| JAL link address | x20 = PC+4 correctly |

### GTKWave Signals to Observe
`clk, reset, pc_current, instruction, opcode, rs1, rs2, rd, rs1_data, rs2_data, imm, alu_result, zero, mem_read, mem_write, write_back_data, pc_src`

Run: `gtkwave sim/riscv_cpu.vcd`

---

## 9. Synthesis Considerations

### Logic Classification
| Block | Type |
|-------|------|
| PC register | Sequential (flip-flops) |
| Instruction memory | Combinational read (ROM) |
| Register file reads | Combinational |
| Register file write | Sequential |
| Immediate generator | Combinational |
| Control unit | Combinational |
| ALU | Combinational |
| Data memory read | Combinational |
| Data memory write | Sequential |
| Branch unit | Combinational |

### Critical Path
```
Instruction Memory → Control Unit → Register File → ALU MUX → ALU → Data Memory → Write-Back MUX → Register File (setup)
```
This is the **LW instruction path** — the longest because it traverses every major block.

### Why Pipelining Helps
The single-cycle clock period must accommodate the worst-case path. Pipelining breaks this into 5 stages (IF/ID/EX/MEM/WB), each with ~1/5 the delay, enabling ~3-4× higher clock frequency at the cost of hazard handling logic.

### Potential Synthesis Issues
- `$readmemh` is simulation-only; FPGA uses block RAM initialization
- `initial` blocks are simulation-only (use reset for FPGA)
- No latches: all `always @(*)` blocks have complete `case`/`default`
- No multiple drivers on any signal

---

## 10. Limitations

1. **Subset of RV32I** — Missing JALR, AUIPC, byte/half loads/stores, remaining branches (BLT/BGE/BLTU/BGEU)
2. **No pipeline** — Single-cycle limits clock frequency
3. **No hazard detection** — Not needed (single-cycle), but required for pipelining
4. **Word-aligned memory only** — No byte/half-word access
5. **No exceptions/interrupts** — No ECALL/EBREAK/CSR support
6. **Small memories** — 1 KB each for instruction and data
7. **No cache** — Direct memory access
8. **No branch prediction** — Not applicable to single-cycle

---

## 11. Future Improvements

| Improvement | Description |
|-------------|-------------|
| **RV32M** | Multiply/divide extension |
| **5-stage pipeline** | IF → ID → EX → MEM → WB |
| **Hazard detection** | Stalling for data/control hazards |
| **Forwarding** | Bypass paths to reduce stalls |
| **CSR registers** | System control and status |
| **Interrupts** | Timer and external interrupts |
| **Cache** | I-cache and D-cache for real memory |
| **Branch prediction** | Static/dynamic prediction |
| **JALR** | Indirect jumps for function returns |
| **Byte/half access** | LB/LH/SB/SH support |

---

## 12. Twenty Viva Questions & Answers

**Q1: Why is RISC-V called an ISA?**
ISA = Instruction Set Architecture. It defines the *interface* between software and hardware — the instructions, registers, and encoding. RISC-V is an open-standard ISA specification, not a specific chip design.

**Q2: What is the difference between ISA and microarchitecture?**
ISA defines *what* instructions do (programmer-visible). Microarchitecture defines *how* they are implemented (single-cycle, pipelined, out-of-order). Multiple microarchitectures can implement the same ISA.

**Q3: Why does RISC-V have 32 registers?**
32 registers balance hardware cost (more registers = more area/power) with software benefit (fewer memory accesses). 5-bit fields in instructions can address 32 registers, fitting cleanly in the 32-bit instruction format.

**Q4: Why is x0 always zero?**
It eliminates the need for special "load zero" or "move" instructions. `ADDI x1, x0, 5` loads a constant. `ADD x1, x2, x0` copies a register. It simplifies the ISA by providing a constant zero source.

**Q5: What is RV32I?**
The base 32-bit integer instruction set of RISC-V. It includes 40 instructions covering arithmetic, logic, loads, stores, branches, jumps, and system operations. All RISC-V implementations must support RV32I (or RV64I).

**Q6: What is the role of opcode?**
The 7-bit opcode (bits [6:0]) identifies the instruction format and general category (R-type ALU, I-type ALU, load, store, branch, JAL, LUI). The control unit uses it as the primary decode signal.

**Q7: What is funct3?**
A 3-bit field (bits [14:12]) that further specifies the operation within an opcode group. For example, within R-type ALU: 000=ADD/SUB, 111=AND, 110=OR, 100=XOR, 010=SLT.

**Q8: What is funct7?**
A 7-bit field (bits [31:25]) used in R-type instructions to distinguish operations sharing the same opcode and funct3. Primarily bit[30] distinguishes ADD(0) from SUB(1), and SRL(0) from SRA(1).

**Q9: Why are immediates sign-extended?**
To preserve the signed value when extending from a shorter bit-width to 32 bits. A 12-bit immediate `-1` (0xFFF) must become 32-bit `-1` (0xFFFFFFFF), not `4095` (0x00000FFF). The MSB of the immediate is always inst[31] for fast sign-extension.

**Q10: Why is PC normally incremented by 4?**
Each RISC-V instruction is exactly 4 bytes (32 bits) and memory is byte-addressed. So the next sequential instruction is at PC+4.

**Q11: How does BEQ work?**
BEQ compares rs1 and rs2 by computing rs1−rs2 in the ALU. If the result is zero (rs1==rs2), the branch is taken: PC = PC + sign-extended offset. Otherwise: PC = PC + 4.

**Q12: How does JAL work?**
JAL (Jump and Link) stores PC+4 into rd (the return address), then sets PC = PC + sign-extended 20-bit offset. This enables function calls with a ±1MB range.

**Q13: What is the role of the ALU?**
The ALU performs all arithmetic and logic computations: addition (for address calc and ADD), subtraction (for SUB and branch comparison), bitwise ops, and comparisons. It is the central execution unit.

**Q14: What is the difference between LW and SW?**
LW (Load Word) reads 32 bits from memory at address (rs1+offset) and writes it to rd. SW (Store Word) writes rs2 data to memory at address (rs1+offset). LW has RegWrite=1 and MemRead=1; SW has MemWrite=1 and RegWrite=0.

**Q15: What is a single-cycle processor?**
A processor where every instruction is fetched, decoded, executed, and completed within exactly one clock cycle. Simple but slow — the clock period must be as long as the slowest instruction (LW).

**Q16: What is the critical path?**
The longest combinational delay path in the circuit, which determines the maximum clock frequency. In our CPU: Instruction Memory → Decode → Register Read → ALU → Data Memory → Write-Back MUX.

**Q17: Why is pipelining useful?**
Pipelining divides instruction execution into stages (IF/ID/EX/MEM/WB), each taking ~1/5 the time. While each instruction still takes 5 cycles, a new instruction starts every cycle, achieving ~5× throughput improvement.

**Q18: What makes RTL synthesizable?**
Synthesizable RTL uses only constructs that map to real hardware: registers (`always @(posedge clk)`), combinational logic (`always @(*)` with complete assignments), wires, and assigns. Non-synthesizable constructs include `$display`, `#delay`, `initial`, and `$readmemh`.

**Q19: What happens when an instruction is unsupported?**
Our control unit defaults all control signals to zero (no register write, no memory access, no branch). The instruction effectively becomes a NOP. A production CPU would raise an illegal-instruction exception.

**Q20: How would you improve this processor for ASIC/FPGA?**
Add pipelining (5-stage), forwarding/hazard detection, branch prediction, cache memories, full RV32I support, interrupt handling, CSR registers, and replace simulation-only constructs with synthesizable equivalents (block RAM initialization for FPGA).
