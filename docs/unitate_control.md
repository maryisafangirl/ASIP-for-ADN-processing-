# Unitatea de control microprogramata - opcode-uri si microprogram

Documentul descrie setul de instructiuni (opcode-urile), formatul microinstructiunii si microprogramul pentru instructiunile cu ALU si memorie. Instructiunile ASIP au opcode, dar microrutinele lor se scriu in etapa ASIP.

Semnalele si unitatile sunt cele din schema de arhitectura (`Flow_instructiuni_ASIP.pdf`).

---

## 1. Formatul instructiunilor (16 biti)

Din specificatia proiectului:

| Tip | Biti 15..10 | Bit 9 | Biti 8..0 |
|---|---|---|---|
| ALU, memorie, ASIP | opcode (6 biti) | `r`: 0 = X, 1 = Y | imm (9 biti) |
| Salturi | opcode (6 biti) | adresa (10 biti) | |

- **R** inseamna registrul ales de bitul `r`: X sau Y.
- **imm** are 9 biti. Pentru ALU se extinde cu semn la 16 biti (blocul "Padding immediate" din schema), deci are valori intre -256 si 255. Pentru LOAD / STORE este adresa (primele 512 locatii). Pentru LOADX / STOREX este adresa de baza a vectorului; adresa efectiva e `imm + X` (10 biti, toata memoria).
- **adresa** la salturi are 10 biti (toata memoria, 1024 locatii).

---

## 2. Regula opcode-urilor

```
opcode[5] = 0  ->  instructiune ALU cu registru:  opcode = 0 + codul ALU
opcode[5] = 1  ->  instructiune ALU cu imediat:   opcode = 1 + codul ALU
                   sau memorie / salt / ASIP / HLT (in codurile ramase libere)
```

Pentru toate instructiunile ALU, **`op` al ALU = `IR[14:10]`**, fara nicio traducere. Diferenta dintre `ADD Y` si `ADDI 5` este doar intrarea B a ALU: R (registru) sau IMM (imediat), aleasa de microprogram.

Codul ALU are forma `op = {grup[1:0], sel[2:0]}`:

| grup | Bloc | Operatii (op) |
|---|---|---|
| 00 | aritmetic (sumatorul) | NOP 0, ADD 1, SUB 2, CMP 3, INC 4, DEC 5 |
| 01 | logic | AND 8, OR 9, XOR 10, NOT 11, TST 12, MOV 13 |
| 10 | deplasari | LSR 16, LSL 17, RSR 18, RSL 19 |
| 11 | operatii lungi (16 cicluri) | MUL 24, DIV 25, MOD 26 |

---

## 3. Toate opcode-urile

Coloana **µ-rutina** este adresa din microprogram la care sare unitatea de control dupa FETCH (vezi sectiunile 6 si 7).

### 3.1 ALU cu registru (opcode = `0` + cod ALU)

| Opcode | Binar | Instructiune | Operatie | Flag-uri | µ-rutina |
|---|---|---|---|---|---|
| 0x00 | 000000 | NOP | - | nu | 0 |
| 0x01 | 000001 | ADD r | AC <- AC + R | ZNCO | 8 |
| 0x02 | 000010 | SUB r | AC <- AC - R | ZNCO | 8 |
| 0x03 | 000011 | CMP r | AC - R, doar flag-uri | ZNCO | 9 |
| 0x04 | 000100 | INC | AC <- AC + 1 | ZNCO | 8 |
| 0x05 | 000101 | DEC | AC <- AC - 1 | ZNCO | 8 |
| 0x08 | 001000 | AND r | AC <- AC & R | ZN | 8 |
| 0x09 | 001001 | OR r | AC <- AC \| R | ZN | 8 |
| 0x0A | 001010 | XOR r | AC <- AC ^ R | ZN | 8 |
| 0x0B | 001011 | NOT | AC <- ~AC | ZN | 8 |
| 0x0C | 001100 | TST r | AC & R, doar flag-uri | ZN | 9 |
| 0x0D | 001101 | MOV r | AC <- R | ZN | 8 |
| 0x10 | 010000 | LSR | AC <- AC >> 1 (logic) | ZNC | 8 |
| 0x11 | 010001 | LSL | AC <- AC << 1 | ZNC | 8 |
| 0x12 | 010010 | RSR | AC <- AC rotit la dreapta | ZNC | 8 |
| 0x13 | 010011 | RSL | AC <- AC rotit la stanga | ZNC | 8 |
| 0x18 | 011000 | MUL r | AC <- (AC * R)[15:0], cu semn | ZNCO | 10 |
| 0x19 | 011001 | DIV r | AC <- AC / R, fara semn | ZN | 10 |
| 0x1A | 011010 | MOD r | AC <- AC % R, fara semn | ZN | 10 |

Libere: 0x06, 0x07, 0x0E, 0x0F, 0x14 - 0x17, 0x1B - 0x1D. Codurile 0x1E si 0x1F sunt folosite de LOADX / STOREX (sectiunea 3.3); microrutinele lor nu folosesc ALU.

### 3.2 ALU cu imediat (opcode = `1` + cod ALU; bitul `r` e ignorat)

| Opcode | Binar | Instructiune | Operatie | Flag-uri | µ-rutina |
|---|---|---|---|---|---|
| 0x21 | 100001 | ADDI imm | AC <- AC + imm | ZNCO | 15 |
| 0x22 | 100010 | SUBI imm | AC <- AC - imm | ZNCO | 15 |
| 0x23 | 100011 | CMPI imm | AC - imm, doar flag-uri | ZNCO | 16 |
| 0x28 | 101000 | ANDI imm | AC <- AC & imm | ZN | 15 |
| 0x29 | 101001 | ORI imm | AC <- AC \| imm | ZN | 15 |
| 0x2A | 101010 | XORI imm | AC <- AC ^ imm | ZN | 15 |
| 0x2C | 101100 | TSTI imm | AC & imm, doar flag-uri | ZN | 16 |
| 0x2D | 101101 | MOVI imm | AC <- imm (incarcare constanta) | ZN | 15 |
| 0x38 | 111000 | MULI imm | AC <- (AC * imm)[15:0] | ZNCO | 17 |
| 0x39 | 111001 | DIVI imm | AC <- AC / imm | ZN | 17 |
| 0x3A | 111010 | MODI imm | AC <- AC % imm | ZN | 17 |

Operatiile cu un singur operand (INC, DEC, NOT, deplasarile) nu au varianta cu imediat.

### 3.3 Memorie (nu modifica flag-urile)

| Opcode | Binar | Instructiune | Operatie | µ-rutina |
|---|---|---|---|---|
| 0x20 | 100000 | LOAD r, a | R <- MEM[a] | 3 |
| 0x24 | 100100 | STORE r, a | MEM[a] <- R | 6 |
| 0x3D | 111101 | MOVR r | R <- AC (drumul inputSel = AC din schema) | 35 |
| 0x1E | 011110 | LOADX r, v | R <- MEM[v + X] (adresare indexata) | 36 |
| 0x1F | 011111 | STOREX r, v | MEM[v + X] <- R (adresare indexata) | 39 |

Adresa `a` are 9 biti, deci LOAD / STORE ajung doar la locatiile 0 - 511. Stiva (de la 0x3FF in jos) e in cealalta jumatate.

**Adresare indexata.** La LOADX / STOREX, X este registrul index: adresa efectiva = `v + X`, calculata de un sumator pe 10 biti in fata intrarii `imm` a memory unit. Asa se parcurge un vector intr-o bucla (X = 0, 1, 2, ...) si se ajunge si la locatiile 512 - 1023. `r` poate fi si X (`LOADX X, v` citeste cu indexul vechi si apoi il inlocuieste).

`MOVR` e necesar pentru ca STORE scrie doar X sau Y: un rezultat din AC se salveaza cu `MOVR Y` urmat de `STORE Y, a`. Nu modifica flag-urile.

### 3.4 Salturi (format `opcode | adresa[9:0]`, nu modifica flag-urile)

| Opcode | Binar | Instructiune | Operatie | µ-rutina |
|---|---|---|---|---|
| 0x25 | 100101 | BRA a | PC <- a | 20 |
| 0x26 | 100110 | BRZ a | daca Z: PC <- a | 21 |
| 0x27 | 100111 | BRN a | daca N: PC <- a | 23 |
| 0x2B | 101011 | BRC a | daca C: PC <- a | 25 |
| 0x2E | 101110 | BRO a | daca O: PC <- a | 27 |
| 0x2F | 101111 | JMP a | MEM[SP] <- PC, SP <- SP - 1, PC <- a | 29 |
| 0x30 | 110000 | RET | SP <- SP + 1, PC <- MEM[SP] | 31 |

Stiva creste in jos: SP arata spre prima locatie libera. Dupa reset SP = 0x3FF (ultima locatie din memorie).

### 3.5 ASIP - procesare ADN (scriu Z si N)

| Opcode | Binar | Instructiune | Operatie | Unitate din schema |
|---|---|---|---|---|
| 0x31 | 110001 | HAMD r, k | AC <- nr. baze diferite intre AC si R (primele k) | comparator baze, masca, popcount |
| 0x32 | 110010 | BMATCH r, k | AC <- nr. baze egale (primele k) | comparator, NOT, masca, popcount |
| 0x33 | 110011 | WIN r, k | AC <- fereastra de 8 baze din {X, Y} de la baza k | funnel shifter |
| 0x34 | 110100 | REVC r, k | AC <- reverse-complement | RECV |
| 0x35 | 110101 | GCCNT r, k | AC <- nr. baze G sau C | detector G/C, popcount |
| 0x36 | 110110 | POPCNT r, k | AC <- nr. biti de 1 din R | popcount |
| 0x37 | 110111 | SWALL m, mm, g | HMAX, AC <- scor Smith-Waterman (16 cicluri) | SQ1, SQ2, P0 - P7, scor maxim |
| 0x3B | 111011 | RDMAX | AC <- HMAX | HMAX |
| 0x3C | 111100 | SETSC | regulile de scor (match, mismatch, gap) | SC |

Microrutinele ASIP se scriu in etapa ASIP.

### 3.6 Altele

| Opcode | Binar | Instructiune | µ-rutina |
|---|---|---|---|
| 0x3F | 111111 | HLT (oprire) | 14 |
| 0x3E si codurile libere din 3.1 | - | nefolosite: eroare, oprire | 13 |

---

## 4. Formatul microinstructiunii (20 de biti)

Codificare **pe functii** (fiecare camp grupeaza comenzi care se exclud, codificate binar) cu **camp comun BA / CF** (acelasi camp tine fie adresa de salt, fie comenzile).

```
 19    18 .. 15   14    13..12   11 ............................................ 0
+-----+---------+-----+--------+------------------------------------------------+
| IDX |   CS    | ALU |   B    |              camp comun BA / CF                |
+-----+---------+-----+--------+------------------------------------------------+

CS[3] = 0 (CF):          | AR [11:10] | DR [9:7] | DEST [6:4] | PC [3:2] | SP [1:0] |
CS[3] = 1 (BA):          |        nefolosit [11:6]         |      BA [5:0]          |
```

- **CS** (condition select) spune ce se testeaza si **cum se citeste campul comun**: CS[3] = 0 inseamna CF, CS[3] = 1 inseamna BA. Nu e nevoie de un bit separat de format.
- **ALU** si **B** sunt in afara campului comun, deci raman valabile si in microinstructiunile de salt. Asta e necesar la MUL / DIV / MOD: in bucla de asteptare (un salt) operatia ALU trebuie tinuta constanta.
- **IDX** (adresare indexata) e o comanda CF: are efect doar cand CS[3] = 0. IDX = 1 face ca adresa trimisa spre AR (ARSel = IMM) sa fie `imm + X` in loc de `imm`. Bitul a fost pus deasupra lui CS ca toate microinstructiunile existente sa ramana cu acelasi cod (IDX = 0).
- BA are 6 biti, deci microprogramul are cel mult 64 de microinstructiuni.

### 4.1 Campul CS

| CS | Conditie | Campul comun e | Urmatoarea adresa (CAR) |
|---|---|---|---|
| 0000 | nu testeaza | CF | CAR + 1 |
| 0001 | DISPATCH | CF | adresa din ROM-ul de mapare (dupa opcode) |
| 0010 | sfarsit de instructiune | CF | 0 (FETCH) |
| 0011 | HALT | CF | CAR (ramane pe loc) |
| 1000 | mereu (salt neconditionat) | BA | BA |
| 1001 | !READY (ALU ocupat) | BA | daca ready = 0: BA, altfel CAR + 1 |
| 1010 | DIV0 (impartire la 0) | BA | daca div_zero_err = 1: BA, altfel CAR + 1 |
| 1011 | Z | BA | daca Z = 1: BA, altfel CAR + 1 |
| 1100 | N | BA | daca N = 1: BA, altfel CAR + 1 |
| 1101 | C | BA | daca C = 1: BA, altfel CAR + 1 |
| 1110 | O | BA | daca O = 1: BA, altfel CAR + 1 |
| 0100 - 0111, 1111 | rezervat | | |

Codurile 0001, 0010 si 0011 sunt salturi care **nu au nevoie de adresa** (o iau din ROM-ul de mapare, e 0, sau e CAR). De aceea campul comun ramane CF si microinstructiunea poate da si comenzi in acelasi ciclu, de exemplu "IR <- DR si DISPATCH".

### 4.2 Campurile ALU si B (mereu valabile)

| Camp | Cod | Efect | Semnal din schema |
|---|---|---|---|
| ALU | 0 | NOP (ALU nu calculeaza nimic folosit) | `op` = 0 |
| ALU | 1 | operatia din instructiune | `op` = IR[14:10] |
| B | 00 | R (X sau Y, dupa bitul `r`) | BSel = 0 / 1 |
| B | 01 | IMM (imediatul extins cu semn) | BSel = 2 |
| B | 10 | X | BSel = 0 |
| B | 11 | Y | BSel = 1 |

### 4.3 Campurile CF (doar cand CS[3] = 0)

| Camp | Cod | Efect | Semnale din schema |
|---|---|---|---|
| AR | 00 | - | |
| AR | 01 | AR <- PC | AR.LD, ARSel = 0 |
| AR | 10 | AR <- IMM | AR.LD, ARSel = 1 |
| AR | 11 | AR <- SP | AR.LD, ARSel = 2 |
| IDX | 1 | cu AR = 10: AR <- IMM + X | sumatorul de index |
| DR | 000 | - | |
| DR | 001 | DR <- X | DR.LD, DRSel = 0 |
| DR | 010 | DR <- Y | DR.LD, DRSel = 1 |
| DR | 011 | DR <- AC | DR.LD, DRSel = 2 |
| DR | 100 | DR <- PC | DR.LD, DRSel = 3 |
| DR | 101 | DR <- MEM[AR] | DR.LD, DRSel = 4 |
| DR | 110 | MEM[AR] <- DR (scriere) | MEM.WR |
| DR | 111 | DR <- R (X sau Y, dupa bitul `r`) | DR.LD, DRSel = 0 / 1 |
| DEST | 000 | - | |
| DEST | 001 | IR <- DR | IR.LD |
| DEST | 010 | R <- DR | X.LD / Y.LD, inputSel = DR |
| DEST | 011 | R <- AC | X.LD / Y.LD, inputSel = AC |
| DEST | 100 | AC <- rezultat ALU, flag-uri | AC.LD, ResSel = 0, FlagWrite |
| DEST | 101 | doar flag-uri (CMP, TST) | FlagWrite |
| DEST | 110 | AC <- rezultat ASIP, flag-uri | AC.LD, ResSel = 1, FlagWrite |
| DEST | 111 | rezervat | |
| PC | 00 | - | |
| PC | 01 | PC <- PC + 1 | PC.INR |
| PC | 10 | PC <- IMM (adresa de salt) | PC.LD, PCSel = salt |
| PC | 11 | PC <- DR (RET, din stiva) | PC.LD, PCSel = pop |
| SP | 00 | - | |
| SP | 01 | SP <- SP + 1 (pop) | |
| SP | 10 | SP <- SP - 1 (push) | |
| SP | 11 | rezervat | |

Codificarea pe functii face imposibile doua greseli de timp: scrierea in memorie si incarcarea lui DR sunt coduri ale aceluiasi camp (DR), deci nu pot fi in acelasi ciclu; la fel, doua destinatii in DEST.

---

## 5. Unitatea de control in hardware

```
                        opcode = DR[15:10]
                               |
                      +--------v--------+
                      | ROM de mapare   |  64 x 6
                      | opcode -> adresa|
                      +--------+--------+
                               | adresa microrutinei
   BA[5:0] ----+               |
               |   +-----------v-----------+
               |   | alegere adresa salt:  |
               +-->| BA / mapare / 0 / CAR |<-- CS
                   +-----------+-----------+
                               | adresa de salt
             +-----------+     |
   CAR + 1 ->| mux 2:1   |<----+     sel = salt (CS si conditia aleasa)
             +-----+-----+
                   | urmatoarea adresa
             +-----v-----+
             |    CAR    |  registru pe 6 biti
             +-----+-----+
                   |
         +---------+----------+
         |                    |
   +-----v-----+   +----------v----------+
   | CAR + 1   |   | ROM microprogram    |  64 x 20
   | (sumator) |   +----------+----------+
   +-----------+              | microinstructiunea
                              v
   IDX | CS | ALU | B | AR | DR | DEST | PC | SP   (decodate in semnalele din schema)
```

- **CAR** (control address register) tine adresa microinstructiunii curente.
- **ROM-ul de microprogram** se citeste asincron: microinstructiunea e valabila in acelasi ciclu in care CAR se schimba.
- **ROM-ul de mapare** inlocuieste blocul DEC din schema (decodorul 6 -> 64): in loc de 64 de linii, da direct adresa microrutinei.
- **Conditiile** testate vin din ALU (`ready`, `div_zero_err`) si din registrul de flag-uri (Z, N, C, O).

---

## 6. Microprogramul (ALU si memorie)

### 6.1 In notatie de transfer

```
0   FETCH:  AR := PC
1           DR := MEM[AR],  PC := PC + 1
2           IR := DR,  go to (opcode)                         ; DISPATCH
3   LOAD:   AR := IMM
4           DR := MEM[AR]
5           R := DR,  go to FETCH
6   STORE:  AR := IMM,  DR := R
7           MEM[AR] := DR,  go to FETCH
8   ALU:    AC := AC op R,  FLAG := ZNCO,  go to FETCH
9   ALUF:   FLAG := ZNCO (din AC op R),  go to FETCH          ; CMP, TST
10  LUNG:   op (AC, R),  if DIV0 then go to ERR               ; MUL, DIV, MOD: ciclul de start
11          op (AC, R),  if !READY then go to 11              ; asteptare
12          AC := AC op R,  FLAG := ZNCO,  go to FETCH
13  ERR:    go to ERR                                          ; oprire (impartire la 0, opcode nefolosit)
14  HLT:    go to HLT                                          ; oprire
15  ALUI:   AC := AC op IMM,  FLAG := ZNCO,  go to FETCH
16  ALUFI:  FLAG := ZNCO (din AC op IMM),  go to FETCH        ; CMPI, TSTI
17  LUNGI:  op (AC, IMM),  if DIV0 then go to ERR             ; MULI, DIVI, MODI
18          op (AC, IMM),  if !READY then go to 18
19          AC := AC op IMM,  FLAG := ZNCO,  go to FETCH
20  BRA:    PC := adresa,  go to FETCH
21  BRZ:    if Z then go to BRA
22          go to FETCH
23  BRN:    if N then go to BRA
24          go to FETCH
25  BRC:    if C then go to BRA
26          go to FETCH
27  BRO:    if O then go to BRA
28          go to FETCH
29  JMP:    AR := SP,  DR := PC                               ; PC e deja adresa de intoarcere
30          MEM[AR] := DR,  SP := SP - 1,  PC := adresa,  go to FETCH
31  RET:    SP := SP + 1
32          AR := SP
33          DR := MEM[AR]
34          PC := DR,  go to FETCH
35  MOVR:   R := AC,  go to FETCH
36  LOADX:  AR := IMM + X
37          DR := MEM[AR]
38          R := DR,  go to FETCH
39  STOREX: AR := IMM + X,  DR := R
40          MEM[AR] := DR,  go to FETCH
```

La JMP, PC a fost deja incrementat in FETCH, deci pe stiva se pune adresa instructiunii de dupa JMP. RET o scoate in ordine inversa (SP + 1 inainte de citire, pentru ca SP arata spre locul liber).

### 6.2 In binar (continutul ROM-ului de microprogram)

CF = `AR DR DEST PC SP`; cand CS[3] = 1, campul comun este `nefolosit BA`. IDX (bitul 19) e 0 peste tot, in afara de adresele 36 si 39.

| Adr | Eticheta | CS | ALU | B | BA / CF | Hex |
|---|---|---|---|---|---|---|
| 0 | FETCH | 0000 | 0 | 00 | 01 000 000 00 00 | 00400 |
| 1 | | 0000 | 0 | 00 | 00 101 000 01 00 | 00284 |
| 2 | | 0001 | 0 | 00 | 00 000 001 00 00 | 08010 |
| 3 | LOAD | 0000 | 0 | 00 | 10 000 000 00 00 | 00800 |
| 4 | | 0000 | 0 | 00 | 00 101 000 00 00 | 00280 |
| 5 | | 0010 | 0 | 00 | 00 000 010 00 00 | 10020 |
| 6 | STORE | 0000 | 0 | 00 | 10 111 000 00 00 | 00B80 |
| 7 | | 0010 | 0 | 00 | 00 110 000 00 00 | 10300 |
| 8 | ALU | 0010 | 1 | 00 | 00 000 100 00 00 | 14040 |
| 9 | ALUF | 0010 | 1 | 00 | 00 000 101 00 00 | 14050 |
| 10 | LUNG | 1010 | 1 | 00 | 000000 001101 (BA = 13) | 5400D |
| 11 | | 1001 | 1 | 00 | 000000 001011 (BA = 11) | 4C00B |
| 12 | | 0010 | 1 | 00 | 00 000 100 00 00 | 14040 |
| 13 | ERR | 0011 | 0 | 00 | 00 000 000 00 00 | 18000 |
| 14 | HLT | 0011 | 0 | 00 | 00 000 000 00 00 | 18000 |
| 15 | ALUI | 0010 | 1 | 01 | 00 000 100 00 00 | 15040 |
| 16 | ALUFI | 0010 | 1 | 01 | 00 000 101 00 00 | 15050 |
| 17 | LUNGI | 1010 | 1 | 01 | 000000 001101 (BA = 13) | 5500D |
| 18 | | 1001 | 1 | 01 | 000000 010010 (BA = 18) | 4D012 |
| 19 | | 0010 | 1 | 01 | 00 000 100 00 00 | 15040 |
| 20 | BRA | 0010 | 0 | 00 | 00 000 000 10 00 | 10008 |
| 21 | BRZ | 1011 | 0 | 00 | 000000 010100 (BA = 20) | 58014 |
| 22 | | 0010 | 0 | 00 | 00 000 000 00 00 | 10000 |
| 23 | BRN | 1100 | 0 | 00 | 000000 010100 (BA = 20) | 60014 |
| 24 | | 0010 | 0 | 00 | 00 000 000 00 00 | 10000 |
| 25 | BRC | 1101 | 0 | 00 | 000000 010100 (BA = 20) | 68014 |
| 26 | | 0010 | 0 | 00 | 00 000 000 00 00 | 10000 |
| 27 | BRO | 1110 | 0 | 00 | 000000 010100 (BA = 20) | 70014 |
| 28 | | 0010 | 0 | 00 | 00 000 000 00 00 | 10000 |
| 29 | JMP | 0000 | 0 | 00 | 11 100 000 00 00 | 00E00 |
| 30 | | 0010 | 0 | 00 | 00 110 000 10 10 | 1030A |
| 31 | RET | 0000 | 0 | 00 | 00 000 000 00 01 | 00001 |
| 32 | | 0000 | 0 | 00 | 11 000 000 00 00 | 00C00 |
| 33 | | 0000 | 0 | 00 | 00 101 000 00 00 | 00280 |
| 34 | | 0010 | 0 | 00 | 00 000 000 11 00 | 1000C |
| 35 | MOVR | 0010 | 0 | 00 | 00 000 011 00 00 | 10030 |
| 36 | LOADX (IDX = 1) | 0000 | 0 | 00 | 10 000 000 00 00 | 80800 |
| 37 | | 0000 | 0 | 00 | 00 101 000 00 00 | 00280 |
| 38 | | 0010 | 0 | 00 | 00 000 010 00 00 | 10020 |
| 39 | STOREX (IDX = 1) | 0000 | 0 | 00 | 10 111 000 00 00 | 80B80 |
| 40 | | 0010 | 0 | 00 | 00 110 000 00 00 | 10300 |

Adresele 41 - 63 sunt libere (pentru ASIP); in ROM contin HALT (18000). Fisierul ROM-ului: `microcode/microprogram.hex`.

---

## 7. ROM-ul de mapare (opcode -> adresa microrutinei)

| Opcode | Adresa | Microrutina |
|---|---|---|
| 0x00 (NOP) | 0 | FETCH |
| 0x01, 0x02, 0x04, 0x05, 0x08 - 0x0B, 0x0D, 0x10 - 0x13 | 8 | ALU |
| 0x03 (CMP), 0x0C (TST) | 9 | ALUF |
| 0x18 - 0x1A (MUL, DIV, MOD) | 10 | LUNG |
| 0x20 (LOAD) | 3 | LOAD |
| 0x24 (STORE) | 6 | STORE |
| 0x21, 0x22, 0x28 - 0x2A, 0x2D | 15 | ALUI |
| 0x23 (CMPI), 0x2C (TSTI) | 16 | ALUFI |
| 0x38 - 0x3A (MULI, DIVI, MODI) | 17 | LUNGI |
| 0x25 (BRA) | 20 | BRA |
| 0x26 (BRZ) | 21 | BRZ |
| 0x27 (BRN) | 23 | BRN |
| 0x2B (BRC) | 25 | BRC |
| 0x2E (BRO) | 27 | BRO |
| 0x2F (JMP) | 29 | JMP |
| 0x30 (RET) | 31 | RET |
| 0x3D (MOVR) | 35 | MOVR |
| 0x1E (LOADX) | 36 | LOADX |
| 0x1F (STOREX) | 39 | STOREX |
| 0x3F (HLT) | 14 | HLT |
| ASIP | - | se adauga in etapa ASIP |
| restul | 13 | ERR |

Fisierul ROM-ului: `microcode/map.hex`.

---

## 8. Exemple ciclu cu ciclu

### 8.1 `ADD Y` (opcode 0x01, r = 1): 4 cicluri

| Ciclu | CAR | Ce se intampla |
|---|---|---|
| 1 | 0 | AR <- PC |
| 2 | 1 | DR <- MEM[AR] (instructiunea), PC <- PC + 1 |
| 3 | 2 | IR <- DR; opcode 0x01 -> ROM-ul de mapare da 8 -> CAR <- 8 |
| 4 | 8 | ALU face AC + Y (op = 1, B = R = Y); AC <- rezultat, flag-uri <- ZNCO; CAR <- 0 |

### 8.2 `LOAD X, 0x100` (opcode 0x20, r = 0): 6 cicluri

| Ciclu | CAR | Ce se intampla |
|---|---|---|
| 1 - 3 | 0, 1, 2 | FETCH; ROM-ul de mapare da 3 |
| 4 | 3 | AR <- 0x100 |
| 5 | 4 | DR <- MEM[0x100] |
| 6 | 5 | X <- DR; CAR <- 0 |

Citirea din memorie are nevoie de doua cicluri: memoria citeste de la adresa care e **deja** in AR, iar AR primeste adresa noua abia la frontul de ceas de la sfarsitul ciclului 4.

### 8.3 `MUL Y` (opcode 0x18): 22 de cicluri

| Ciclu | CAR | Ce se intampla |
|---|---|---|
| 1 - 3 | 0, 1, 2 | FETCH; ROM-ul de mapare da 10 |
| 4 | 10 | op = MUL porneste inmultirea; DIV0 = 0 (nu e impartire), deci CAR <- 11 |
| 5 - 20 | 11 | ready = 0, CAR ramane 11 (bucla) |
| 21 | 11 | ready = 1, deci CAR <- 12 |
| 22 | 12 | AC <- produsul, flag-uri; CAR <- 0 |

In toate aceste cicluri campul ALU = 1, deci `op` ramane MUL, cum cere ALU. Intre doua instructiuni lungi, FETCH tine `op` = NOP trei cicluri, deci urmatoarea inmultire porneste corect (pornirea se face pe front).

---

## 9. Fisierele

| Fisier | Ce contine |
|---|---|
| `rtl/control/control_unit.v` | unitatea de control: CAR, ROM-urile, decodarea campurilor, alegerea urmatoarei adrese |
| `microcode/microprogram.hex` | ROM-ul de microprogram (sectiunea 6.2), cu comentariu pe fiecare linie |
| `microcode/map.hex` | ROM-ul de mapare (sectiunea 7) |
| `rtl/cpu/datapath.v` | calea de date: IR, X, Y, AC, flag-uri, PC, SP, mux-urile inputSel / BSel / ResSel / PCSel, sumatorul de index, ALU, memory unit |
| `rtl/cpu/cpu.v` | procesorul: unitatea de control + calea de date |
| `rtl/common/sign_extend.v` | extensia semnului (imm 9 -> 16 biti) |
| `tb/control/tb_control_unit.v` | testul unitatii de control singure (CAR si semnalele, ciclu cu ciclu) |
| `tb/cpu/tb_cpu.v` | testul procesorului: ruleaza un program si verifica memoria |
| `tb/cpu/programs/` | programele de test (`.asm`), codul masina (`.hex`), valorile asteptate (`.exp`) |
| `scripts/asm.py` | asamblorul |

## 10. Cum scrii si rulezi propriul program

1. Scrii programul in `tb/cpu/programs/numele_tau.asm` (exemplu: `programul_meu.asm`; sintaxa e la inceputul `scripts/asm.py`).
2. In ModelSim: `do scripts/sim_cpu.do numele_tau`.
   - il asambleaza (`.asm` -> `.hex`), il incarca in memorie si il ruleaza pana la HLT;
   - afiseaza fiecare instructiune executata, cu registrele (PC, AC, X, Y, ZNCO, SP);
   - deschide formele de unda (CAR, microinstructiunea, registrele, AR, DR).
3. Optional, `numele_tau.exp` cu valorile asteptate in memorie (`@adresa valoare`, in hex): testbench-ul le verifica si afiseaza erorile.

Toate testele: `do scripts/test_cpu.do` (cele 6 programe), `do scripts/sim_control.do` (unitatea de control).

| Program | Ce testeaza |
|---|---|
| `p1_alu` | toate operatiile ALU, cu registru si cu imediat, extensia semnului |
| `p2_bucle` | bucle cu BRZ / BRA: suma 1..10, factorial 6, Fibonacci; LOAD nu modifica flag-urile |
| `p3_proceduri` | JMP / RET, apel imbricat si recursiv; SP revine la 0x3FF |
| `p4_flaguri` | Z N C O, salturi luate si neluate, CMP / TST nu modifica AC |
| `p5_div0` | impartirea la 0 opreste procesorul in ERR |
| `p6_vectori` | LOADX / STOREX: suma, maximul si inversarea unui vector; adresa efectiva peste 511 |

## 11. Ce urmeaza

1. Etapa ASIP: unitatea ADN din schema, campurile ei in CF si microrutinele instructiunilor ADN (adresele 41 - 63).
