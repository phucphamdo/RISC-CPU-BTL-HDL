; Software Shift-and-Add Multiplier (Computes 13 * 6 = 78)
; Demonstrates algorithmic multiplication on the Extended 4-Bit 32-Bit RISC ALU
; using SHL, SHR, AND, ADD, SKZ, and JMP without dedicated hardware multiplier.

MULT_LOOP:
    LDA MULTIPLIER
    SKZ                 ; If MULTIPLIER == 0, finish
    JMP CHECK_LSB
    JMP MULT_DONE

CHECK_LSB:
    AND CONST_ONE       ; Isolate LSB: (MULTIPLIER & 1)
    SKZ                 ; Skip addition if LSB == 0
    JMP DO_ADD
    JMP SHIFT_STEP

DO_ADD:
    LDA PRODUCT
    ADD MULTIPLICAND    ; PRODUCT += MULTIPLICAND
    STO PRODUCT

SHIFT_STEP:
    LDA MULTIPLICAND
    SHL                 ; MULTIPLICAND <<= 1
    STO MULTIPLICAND
    LDA MULTIPLIER
    SHR                 ; MULTIPLIER >>= 1
    STO MULTIPLIER
    JMP MULT_LOOP

MULT_DONE:
    LDA PRODUCT         ; Load final product (78) onto acc_val[31:0]
    HLT

.org 24
MULTIPLICAND: .word 13
MULTIPLIER:   .word 6
PRODUCT:      .word 0
CONST_ONE:    .word 1
