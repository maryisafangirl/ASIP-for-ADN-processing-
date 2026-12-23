; suma patratelor 1*1 + 2*2 + ... + n*n
; bucla apeleaza procedura adauga, care apeleaza procedura patrat
; deci pe stiva ajung doua adrese de intoarcere una peste alta

        LOAD  X, n
        STORE X, i        ; i = n, numaram in jos

bucla:  LOAD  X, i
        MOV   X           ; AC = i
        JMP   adauga      ; suma = suma + i*i
        LOAD  X, i
        MOV   X
        DEC               ; i = i - 1, Z = 1 cand ajunge la 0
        MOVR  X
        STORE X, i        ; STORE nu schimba flag-urile
        BRZ   gata
        BRA   bucla

gata:   HLT

; adauga: suma = suma + AC*AC
adauga: JMP   patrat      ; AC = AC*AC (al doilea nivel pe stiva)
        LOAD  X, suma
        ADD   X
        MOVR  X
        STORE X, suma
        RET

; patrat: AC = AC*AC (strica Y)
patrat: MOVR  Y
        MUL   Y
        RET

        .org  0x100
n:      .word 5
i:      .word 0
suma:   .word 0
