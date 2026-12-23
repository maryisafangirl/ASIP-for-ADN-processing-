; programul tau: scrie aici si ruleaza in ModelSim cu
;     do scripts/sim_cpu.do programul_meu
; (vezi sintaxa in scripts/asm.py si instructiunile in docs/unitate_control.md)

        LOAD  X, a        ; X = MEM[a]
        LOAD  Y, b        ; Y = MEM[b]
        MOV   X           ; AC = X
        CMP   Y           ; AC - Y, doar flag-uri
        BRN   y_mare      ; X < Y ?
        BRA   scrie       ; nu: maximul e in AC (X)
y_mare: MOV   Y           ; da: AC = Y
scrie:  MOVR  X
        STORE X, max      ; MEM[max] = max(a, b)
        HLT

        .org  0x100
a:      .word 17
b:      .word 42
max:    .word 0
