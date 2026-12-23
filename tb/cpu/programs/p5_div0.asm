; p5: impartirea la 0 opreste procesorul in microrutina ERR
        MOVI  0
        MOVR  X           ; X = 0
        MOVI  100
        DIV   X           ; impartire la 0 -> ERR
        MOVR  Y           ; nu se mai executa
        STORE Y, 0x120
        HLT

        .org  0x120
        .word 0x5555
