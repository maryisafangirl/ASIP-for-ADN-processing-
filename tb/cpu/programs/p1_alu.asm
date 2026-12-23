; p1: toate instructiunile ALU, cu registru si cu imediat
; fiecare rezultat: AC -> Y (MOVR) -> memorie (STORE), la adresele 0x120 ...
        LOAD  X, va       ; X = 12 (din memorie)
        MOVI  100         ; AC = 100
        ADD   X           ; 112
        MOVR  Y
        STORE Y, 0x120
        SUB   X           ; 100
        MOVR  Y
        STORE Y, 0x121
        MOVI  15
        AND   X           ; 15 & 12 = 12
        MOVR  Y
        STORE Y, 0x122
        MOVI  3
        OR    X           ; 3 | 12 = 15
        MOVR  Y
        STORE Y, 0x123
        XOR   X           ; 15 ^ 12 = 3
        MOVR  Y
        STORE Y, 0x124
        NOT               ; 0xFFFC
        MOVR  Y
        STORE Y, 0x125
        LSR               ; 0x7FFE
        MOVR  Y
        STORE Y, 0x126
        LSL               ; 0xFFFC
        MOVR  Y
        STORE Y, 0x127
        RSL               ; 0xFFF9
        MOVR  Y
        STORE Y, 0x128
        RSR               ; 0xFFFC
        MOVR  Y
        STORE Y, 0x129
        INC               ; 0xFFFD
        DEC
        DEC               ; 0xFFFB
        MOVR  Y
        STORE Y, 0x12A
        ADDI  -5          ; 0xFFF6
        MOVR  Y
        STORE Y, 0x12B
        SUBI  -10         ; 0
        MOVR  Y
        STORE Y, 0x12C
        MOVI  7
        MUL   X           ; 7 * 12 = 84
        MOVR  Y
        STORE Y, 0x12D
        DIVI  5           ; 84 / 5 = 16
        MOVR  Y
        STORE Y, 0x12E
        MODI  5           ; 16 % 5 = 1
        MOVR  Y
        STORE Y, 0x12F
        MOVI  100
        MULI  3           ; 300
        MOVR  Y
        STORE Y, 0x130
        DIV   X           ; 300 / 12 = 25
        MOVR  Y
        STORE Y, 0x131
        MOVI  100
        MOD   X           ; 100 % 12 = 4
        MOVR  Y
        STORE Y, 0x132
        MOVI  -7          ; imediatul extins cu semn: 0xFFF9
        MOVR  Y
        STORE Y, 0x133
        MOV   X           ; AC = X = 12
        ORI   0x30        ; 0x3C
        XORI  0xFF        ; 0xC3
        ANDI  0xF0        ; 0xC0
        MOVR  Y
        STORE Y, 0x134
        MOVI  -3
        MUL   X           ; -3 * 12 = -36 = 0xFFDC (inmultire cu semn)
        MOVR  Y
        STORE Y, 0x135
        HLT

va:     .word 12
