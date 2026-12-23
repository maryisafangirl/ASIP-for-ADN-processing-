; p6: parcurgerea vectorilor cu adresare indexata (LOADX / STOREX, X = index)
; v are N = 8 elemente

; suma elementelor -> MEM[suma]
        MOVI  0
        MOVR  X           ; X = i = 0
        MOVR  Y
        STORE Y, suma     ; suma = 0
s_bucla: LOADX Y, v       ; Y = v[i]
        LOAD  X, suma     ; (X e folosit ca temporar; i e salvat in idx)
        MOV   X
        ADD   Y
        MOVR  X
        STORE X, suma     ; suma = suma + v[i]
        LOAD  X, idx
        MOV   X
        INC
        MOVR  X           ; i = i + 1
        STORE X, idx
        CMPI  8
        BRZ   s_gata
        BRA   s_bucla
s_gata:

; maximul (cu semn) -> MEM[max]
        MOVI  1
        MOVR  X           ; i = 1
        LOAD  Y, v
        STORE Y, max      ; max = v[0]
m_bucla: LOADX Y, v       ; Y = v[i]
        STORE X, idx      ; salvam i
        LOAD  X, max
        MOV   X           ; AC = max
        CMP   Y           ; max - v[i]
        BRN   m_nou       ; max < v[i]
        BRA   m_urm
m_nou:  STORE Y, max      ; max = v[i]
m_urm:  LOAD  X, idx
        MOV   X
        INC
        MOVR  X           ; i = i + 1
        CMPI  8
        BRZ   m_gata
        BRA   m_bucla
m_gata:

; inversarea: w[7 - i] = v[i]
        MOVI  0
        MOVR  X
        STORE X, idx      ; i = 0
r_bucla: LOADX Y, v       ; Y = v[i]
        MOVI  7
        SUB   X           ; AC = 7 - i
        MOVR  X           ; X = 7 - i
        STOREX Y, w       ; w[7 - i] = v[i]
        LOAD  X, idx
        MOV   X
        INC
        MOVR  X
        STORE X, idx      ; i = i + 1
        CMPI  8
        BRZ   r_gata
        BRA   r_bucla
r_gata:

; adresa efectiva peste 511: MEM[0x1FF + 2] = MEM[0x201]
        MOVI  2
        MOVR  X
        MOVI  0x77
        MOVR  Y
        STOREX Y, 0x1FF   ; scrie la 0x201
        LOADX X, 0x1FF    ; X = MEM[0x201] (citire inapoi, X e si index si destinatie)
        STORE X, 0x130    ; 0x77
        HLT

        .org  0x100
v:      .word 5, -3, 12, 7, 40, -20, 0, 9
w:      .word 0, 0, 0, 0, 0, 0, 0, 0
suma:   .word 0
max:    .word 0
idx:    .word 0
