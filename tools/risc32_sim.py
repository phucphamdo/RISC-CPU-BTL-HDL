#!/usr/bin/env python3
"""
Golden Reference Instruction Set Architecture (ISA) Simulator for 32-Bit RISC CPU
==================================================================================
Bit-exact Python behavioral model of the Extended 4-Bit Opcode (15-Instruction)
Accumulator-Based RISC Microprocessor matching:
  - ALU_levelup.v            (32-bit combinational ALU, zero flag from ACC)
  - controller_levelup.v     (8-cycle hardwired FSM execution semantics)
  - memory_levelup.v         (256-word x 32-bit synchronous RAM)
  - program_counter_levelup.v (ld_pc overrides inc_pc on JMP)

Enables differential co-simulation verification against Verilog RTL (tb_CPU_programs.v).
"""

import argparse
from pathlib import Path
import sys
from typing import Dict, List, Optional, Tuple

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from risc32_asm import INV_OPCODES, assemble, disassemble_word

MASK32 = 0xFFFFFFFF


class Risc32Simulator:
    def __init__(self, memory_image: Dict[int, int]):
        self.ram: List[int] = [0] * 256
        for addr, word in memory_image.items():
            if 0 <= addr < 256:
                self.ram[addr] = word & MASK32
        self.pc: int = 0
        self.acc: int = 0
        self.halted: bool = False
        self.steps: int = 0

    def step(self, trace: bool = False) -> bool:
        """Executes one complete 8-cycle instruction. Returns False when halted."""
        if self.halted:
            return False

        cur_pc = self.pc & 0xFF
        inst = self.ram[cur_pc]
        opcode = (inst >> 28) & 0xF
        addr = inst & 0x0FFFFFFF
        ram_idx = addr & 0xFF
        is_zero = (self.acc == 0)

        if trace:
            print(f"[STEP {self.steps:04d}] PC=0x{cur_pc:02X} | INST=0x{inst:08X} ({disassemble_word(inst):<14}) | ACC_IN={self.acc} (Z={int(is_zero)})")

        next_pc = (cur_pc + 1) & 0xFF
        self.steps += 1

        if opcode == 0x0:      # HLT
            self.halted = True
        elif opcode == 0x1:    # SKZ: if ACC == 0, increment PC once extra in ALU_OP + once in STORE
            if is_zero:
                next_pc = (cur_pc + 2) & 0xFF
        elif opcode == 0x2:    # ADD
            self.acc = (self.acc + self.ram[ram_idx]) & MASK32
        elif opcode == 0x3:    # AND
            self.acc = self.acc & self.ram[ram_idx]
        elif opcode == 0x4:    # XOR
            self.acc = self.acc ^ self.ram[ram_idx]
        elif opcode == 0x5:    # LDA
            self.acc = self.ram[ram_idx]
        elif opcode == 0x6:    # STO
            self.ram[ram_idx] = self.acc
        elif opcode == 0x7:    # JMP (ld_pc overrides inc_pc in program_counter_levelup.v)
            next_pc = ram_idx
        elif opcode == 0x8:    # SUB
            self.acc = (self.acc - self.ram[ram_idx]) & MASK32
        elif opcode == 0x9:    # SHL
            self.acc = (self.acc << 1) & MASK32
        elif opcode == 0xA:    # SHR
            self.acc = (self.acc >> 1) & MASK32
        elif opcode == 0xB:    # OR
            self.acc = self.acc | self.ram[ram_idx]
        elif opcode == 0xC:    # NOT
            self.acc = (~self.acc) & MASK32
        elif opcode == 0xD:    # INC
            self.acc = (self.acc + 1) & MASK32
        elif opcode == 0xE:    # DEC
            self.acc = (self.acc - 1) & MASK32
        else:
            # Default ALU pass-through (4'b1111)
            self.acc = self.acc & MASK32

        self.pc = next_pc
        return not self.halted

    def run(self, max_steps: int = 5000, trace: bool = False) -> Tuple[int, int]:
        while not self.halted and self.steps < max_steps:
            self.step(trace=trace)
        if not self.halted:
            raise RuntimeError(f"Execution exceeded max_steps={max_steps} without HLT")
        return self.acc, self.steps


def run_verify_suite() -> int:
    repo_root = SCRIPT_DIR.parent
    cases = [
        ("programs/fibonacci.asm", 13, 26),
        ("programs/shift_add_multiply.asm", 78, 26),
    ]
    print("=== RISC-32 Golden Reference ISA Simulator Verification Suite ===")
    for rel_path, exp_acc, check_ram_addr in cases:
        asm_path = repo_root / rel_path
        src = asm_path.read_text(encoding="utf-8")
        mem = assemble(src)
        sim = Risc32Simulator(mem)
        acc, steps = sim.run()
        ram_val = sim.ram[check_ram_addr]
        cycles = steps * 8
        print(f"[RUN] {rel_path:<36} | ACC={acc:>4} (exp {exp_acc}) | RAM[{check_ram_addr}]={ram_val:>4} | {steps} inst ({cycles} cycles)")
        if acc != exp_acc or ram_val != exp_acc:
            print(f"FAIL: {rel_path} mismatch!", file=sys.stderr)
            return 1
    print("PASS: All assembly programs match expected Golden ISA results.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Golden Reference Python ISA Simulator for Extended 32-Bit RISC CPU")
    parser.add_argument("input", nargs="?", help="Input .asm assembly file")
    parser.add_argument("--trace", action="store_true", help="Print cycle-by-cycle instruction trace")
    parser.add_argument("--max-steps", type=int, default=5000, help="Maximum instructions before timeout")
    parser.add_argument("--verify-suite", action="store_true", help="Verify fibonacci.asm & shift_add_multiply.asm")
    args = parser.parse_args()

    if args.verify_suite:
        return run_verify_suite()

    if not args.input:
        parser.print_help()
        return 1

    src = Path(args.input).read_text(encoding="utf-8")
    mem = assemble(src)
    sim = Risc32Simulator(mem)
    acc, steps = sim.run(max_steps=args.max_steps, trace=args.trace)
    print(f"HALTED after {steps} instructions ({steps * 8} clock cycles) | ACC = {acc} (0x{acc:08X})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
