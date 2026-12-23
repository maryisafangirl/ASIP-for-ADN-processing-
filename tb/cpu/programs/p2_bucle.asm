; p2: bucle cu BRZ / BRA
; suma 1 + 2 + ... + 10, factorial 6, Fibonacci (cu contor in memorie)

; suma: X = suma, Y = contor
        MOVI  10
        MOVR  Y           ; Y = 10
        MOVI  0
        MOVR  X           ; X = 0
suma:   MOV   X
        ADD   Y           ; suma + contor
        MOVR  X
        MOV   Y
        DEC               ; contor - 1; Z = 1 la 0
        MOVR  Y           ; MOVR nu modifica flag-urile
        BRZ   gata1
        BRA   suma
gata1:  STORE X, 0x120    ; 55

; factorial 6: X = produs, Y = contor
        MOVI  6
        MOVR  Y
        MOVI  1
        MOVR  X
fact:   MOV   X
        MUL   Y
        MOVR  X
        MOV   Y
        DEC
        MOVR  Y
        BRZ   gata2
        BRA   fact
gata2:  STORE X, 0x121    ; 720

; Fibonacci: X += Y, Y += X de 10 ori -> X = F(20), Y = F(21)
; contorul e in memorie; LOAD si STORE nu modifica flag-urile
        MOVI  10
        MOVR  X
        STORE X, cnt
        MOVI  0
        MOVR  X           ; X = 0
        MOVI  1
        MOVR  Y           ; Y = 1
fib:    MOV   X
        ADD   Y
        MOVR  X           ; X = X + Y
        ADD   Y           ; AC = X + Y (noul X + Y)
        MOVR  Y           ; Y = X + Y
        STORE X, tmp      ; salvam X
        LOAD  X, cnt
        MOV   X
        DEC               ; contor - 1
        MOVR  X
        STORE X, cnt
        LOAD  X, tmp      ; refacem X; flag-urile raman de la DEC
        BRZ   gata3
        BRA   fib
gata3:  STORE X, 0x122    ; F(20) = 6765
        STORE Y, 0x123    ; F(21) = 10946
        HLT

        .org  0x140
cnt:    .word 0
tmp:    .word 0
