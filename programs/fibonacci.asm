; Iterative Fibonacci Sequence Generator (Computes F_7 = 13)
; Target ISA: Extended 4-Bit 32-Bit Accumulator RISC CPU

START:
    LDA COUNT       ; Check remaining loop iterations
    SKZ             ; Skip JMP if COUNT == 0
    JMP LOOP_BODY
    JMP DONE

LOOP_BODY:
    DEC             ; COUNT = COUNT - 1
    STO COUNT
    LDA FIB_CURR
    ADD FIB_PREV    ; next = curr + prev
    STO FIB_NEXT
    LDA FIB_CURR
    STO FIB_PREV
    LDA FIB_NEXT
    STO FIB_CURR
    JMP START

DONE:
    LDA FIB_CURR    ; Final Fibonacci result loaded onto acc_val[31:0]
    HLT

.org 24
COUNT:    .word 6
FIB_PREV: .word 0
FIB_CURR: .word 1
FIB_NEXT: .word 0
