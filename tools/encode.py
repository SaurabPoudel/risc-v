#!/usr/bin/env python3
"""RISC-V RV32I instruction encoder for generating test program hex files."""

def r_type(funct7, rs2, rs1, funct3, rd):
    opcode = 0b0110011
    inst = (funct7 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode
    return inst

def i_type(imm12, rs1, funct3, rd, opcode):
    imm12 = imm12 & 0xFFF
    inst = (imm12 << 20) | (rs1 << 15) | (funct3 << 12) | (rd << 7) | opcode
    return inst

def s_type(imm12, rs2, rs1, funct3):
    opcode = 0b0100011
    imm12 = imm12 & 0xFFF
    imm_11_5 = (imm12 >> 5) & 0x7F
    imm_4_0  = imm12 & 0x1F
    inst = (imm_11_5 << 25) | (rs2 << 20) | (rs1 << 15) | (funct3 << 12) | (imm_4_0 << 7) | opcode
    return inst

def b_type(imm13, rs2, rs1, funct3):
    opcode = 0b1100011
    imm13 = imm13 & 0x1FFF
    imm_12   = (imm13 >> 12) & 1
    imm_10_5 = (imm13 >> 5) & 0x3F
    imm_4_1  = (imm13 >> 1) & 0xF
    imm_11   = (imm13 >> 11) & 1
    inst = (imm_12 << 31) | (imm_10_5 << 25) | (rs2 << 20) | (rs1 << 15) | \
           (funct3 << 12) | (imm_4_1 << 8) | (imm_11 << 7) | opcode
    return inst

def u_type(imm20, rd, opcode):
    inst = (imm20 << 12) | (rd << 7) | opcode
    return inst

def j_type(imm21, rd):
    opcode = 0b1101111
    imm21 = imm21 & 0x1FFFFF
    imm_20    = (imm21 >> 20) & 1
    imm_10_1  = (imm21 >> 1) & 0x3FF
    imm_11    = (imm21 >> 11) & 1
    imm_19_12 = (imm21 >> 12) & 0xFF
    inst = (imm_20 << 31) | (imm_10_1 << 21) | (imm_11 << 20) | (imm_19_12 << 12) | \
           (rd << 7) | opcode
    return inst

program = []
program.append(("ADDI x1, x0, 10",    i_type(10, 0, 0b000, 1, 0b0010011)))
program.append(("ADDI x2, x0, 20",    i_type(20, 0, 0b000, 2, 0b0010011)))
program.append(("ADD  x3, x1, x2",    r_type(0b0000000, 2, 1, 0b000, 3)))
program.append(("SUB  x4, x2, x1",    r_type(0b0100000, 1, 2, 0b000, 4)))
program.append(("AND  x5, x1, x2",    r_type(0b0000000, 2, 1, 0b111, 5)))
program.append(("OR   x6, x1, x2",    r_type(0b0000000, 2, 1, 0b110, 6)))
program.append(("XOR  x7, x1, x2",    r_type(0b0000000, 2, 1, 0b100, 7)))
program.append(("SLT  x8, x1, x2",    r_type(0b0000000, 2, 1, 0b010, 8)))
program.append(("LUI  x9, 0x12345",   u_type(0x12345, 9, 0b0110111)))
program.append(("ADDI x10, x0, -1",   i_type(-1, 0, 0b000, 10, 0b0010011)))
program.append(("SLTI x11, x10, 0",   i_type(0, 10, 0b010, 11, 0b0010011)))
program.append(("SW   x3, 0(x0)",     s_type(0, 3, 0, 0b010)))
program.append(("SW   x4, 4(x0)",     s_type(4, 4, 0, 0b010)))
program.append(("LW   x12, 0(x0)",    i_type(0, 0, 0b010, 12, 0b0000011)))
program.append(("LW   x13, 4(x0)",    i_type(4, 0, 0b010, 13, 0b0000011)))
program.append(("BEQ  x12, x3, +8",   b_type(8, 3, 12, 0b000)))
program.append(("ADDI x14, x0, 99",   i_type(99, 0, 0b000, 14, 0b0010011)))
program.append(("ADDI x15, x0, 42",   i_type(42, 0, 0b000, 15, 0b0010011)))
program.append(("BNE  x1, x2, +8",    b_type(8, 2, 1, 0b001)))
program.append(("ADDI x14, x0, 88",   i_type(88, 0, 0b000, 14, 0b0010011)))
program.append(("ADDI x14, x0, 77",   i_type(77, 0, 0b000, 14, 0b0010011)))
program.append(("JAL  x20, +8",       j_type(8, 20)))
program.append(("ADDI x21, x0, 111",  i_type(111, 0, 0b000, 21, 0b0010011)))
program.append(("ADDI x22, x0, 55",   i_type(55, 0, 0b000, 22, 0b0010011)))
program.append(("NOP",                 i_type(0, 0, 0b000, 0, 0b0010011)))
for _ in range(8):
    program.append(("NOP",             i_type(0, 0, 0b000, 0, 0b0010011)))

print("// RISC-V Test Program - Machine Code Listing")
print("// " + "=" * 70)
for i, (name, code) in enumerate(program):
    addr = i * 4
    print(f"// 0x{addr:04X}:  {code:08X}    {name}")
print("// " + "=" * 70)

with open("/home/sp/dev/risc-v/sim/program.hex", "w") as f:
    for name, code in program:
        f.write(f"{code:08X}\n")

print(f"\nGenerated {len(program)} instructions to sim/program.hex")
