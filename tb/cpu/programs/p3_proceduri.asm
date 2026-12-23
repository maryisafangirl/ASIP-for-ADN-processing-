; p3: apeluri de proceduri cu JMP / RET (stiva), inclusiv apel imbricat
        MOVI  5
        JMP   dublu       ; AC = 10
        MOVR  X
        STORE X, 0x120    ; 10
        MOVI  3
        JMP   patru       ; patru apeleaza dublu de doua ori: AC = 12
        MOVR  X
        STORE X, 0x121    ; 12
        MOVI  1
        JMP   fact3       ; recursiv: AC = 2^3 = 8
        MOVR  X
        STORE X, 0x122
        HLT

; AC <- 2 * AC (strica Y)
dublu:  MOVR  Y
        ADD   Y
        RET

; AC <- 4 * AC: procedura care apeleaza alta procedura
patru:  JMP   dublu
        JMP   dublu
        RET

; AC <- AC * 2^n, n in memorie (n = 3); recursiv, contorul scade la fiecare apel
fact3:  LOAD  X, n
        MOVR  Y           ; Y = AC (salvare)
        MOV   X
        BRZ   gata        ; n = 0 -> intoarcere (MOV a pus Z)
        DEC
        MOVR  X
        STORE X, n        ; n = n - 1
        MOV   Y           ; AC refacut
        ADD   Y           ; AC = 2 * AC
        JMP   fact3
        RET
gata:   MOV   Y
        RET

        .org  0x140
n:      .word 3
