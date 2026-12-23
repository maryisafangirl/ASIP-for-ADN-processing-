; p4: flag-urile Z N C O si salturile conditionate (luate si neluate)
; daca toate verificarile trec, MEM[0x120] = 1; altfel MEM[0x120] = numarul testului picat
        MOVI  5
        CMPI  5           ; 5 - 5 = 0: Z = 1
        BRZ   t1
        MOVI  1
        BRA   fail
t1:     MOVI  5           ; MOVI pune Z si N dupa valoare (5: Z = 0)
        CMPI  6           ; 5 - 6 = -1: Z = 0, N = 1, C = 1 (imprumut), O = 0
        BRZ   f2
        BRN   t2
f2:     MOVI  2
        BRA   fail
t2:     BRC   t3
        MOVI  3
        BRA   fail
t3:     BRO   f4
        CMPI  4           ; 5 - 4 = 1: Z = 0, N = 0, C = 0
        BRN   f4
        BRC   f4
        BRZ   f4
        BRA   t4
f4:     MOVI  4
        BRA   fail
t4:     MOVI  -1          ; 0xFFFF
        LSR               ; 0x7FFF
        INC               ; 0x8000: depasire, O = 1, N = 1
        BRO   t5
        MOVI  5
        BRA   fail
t5:     MOVI  0           ; Z = 1
        LOAD  X, unu      ; LOAD nu modifica flag-urile
        STORE X, 0x121
        MOVR  Y           ; nici MOVR
        BRZ   t6
        MOVI  6
        BRA   fail
t6:     MOVI  0xF0
        TSTI  0x0F        ; 0xF0 & 0x0F = 0: Z = 1, AC nu se schimba
        BRZ   t7
        MOVI  7
        BRA   fail
t7:     TST   X           ; 0xF0 & 1 = 0: Z = 1
        BRZ   t8
        MOVI  8
        BRA   fail
t8:     TSTI  0x10        ; 0xF0 & 0x10 != 0: Z = 0
        BRZ   f9
        CMPI  0xF0        ; AC a ramas 0xF0 dupa TST / CMP
        BRZ   ok
f9:     MOVI  9
        BRA   fail
ok:     MOVI  1
fail:   MOVR  X
        STORE X, 0x120
        HLT

unu:    .word 1
