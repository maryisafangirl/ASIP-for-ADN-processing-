# Arhitectura procesorului general - parte cu parte

Documentul explica ce face fiecare bloc si fiecare fisier. Detaliile unitatii de control (opcode-uri, formatul microinstructiunii, microprogramul) sunt in `docs/unitate_control.md`.

---

## 0. Imaginea de ansamblu

Procesorul are doua jumatati, ca orice procesor microprogramat:

```
                 +---------------------------+
                 |      cpu.v (top)          |
                 |                           |
 opcode, r,      |  +---------------------+  |
 ready, div0,    |  |  control_unit.v     |  |   "creierul": decide in fiecare ciclu
 Z N C O  ------>|  |  (microprogramata)  |  |   ce semnale se activeaza
                 |  +----------+----------+  |
                 |             | ~25 semnale de control
                 |  +----------v----------+  |
                 |  |  datapath.v         |  |   "muschii": registre, ALU,
                 |  |  (calea de date)    |  |   memorie, mux-uri
                 |  +---------------------+  |
                 +---------------------------+
```

Unitatea de control nu atinge datele. Ea doar spune "incarca AR", "alege X", "scrie in memorie". Calea de date nu decide nimic, doar executa.

---

## 1. Caramizile: `rtl/common/`

Modulele din care e construit tot restul (majoritatea sunt codul echipei).

| Fisier | Ce este | Unde e folosit |
|---|---|---|
| `register.v` | registru cu load si reset: la frontul de ceas, daca `load` = 1, `q <= d`. Parametrul `RST` da valoarea dupa reset (implicit 0). | IR, X, Y, AC, flag-uri, PC, SP, CAR, AR |
| `mux2_1.v` | multiplexor 2:1: `out = sel ? i1 : i0`. Mux-urile mai mari sunt arbori din acestea. | toate selectiile (BSel, inputSel, PCSel ...) |
| `rca.v` + `fac.v` | sumator ripple-carry din sumatoare complete | ALU, PC + 1, SP +/- 1, CAR + 1, sumatorul de index |
| `dff_reset.v` | bistabil D cu reset | ALU (detecteaza pornirea MUL / DIV) |
| `counter_5bit.v` | numarator | inmultitorul si impartitorul (16 pasi) |
| `sign_extend.v` | extinde imediatul de 9 biti la 16 biti copiind bitul de semn: `-5` (9 biti) devine `FFFB`. E cerinta din specificatie si blocul "Padding immediate" din schema. | calea de date, pentru ADDI, SUBI ... |

---

## 2. ALU: `rtl/alu/`

| Fisier | Ce face |
|---|---|
| `alu.v` | calculeaza `rez = a op b` si flag-urile Z N C O. `a` e mereu AC, `b` vine din mux-ul BSel. |
| `multiplier.v` | inmultire Booth cu semn, 16 cicluri |
| `divider.v` | impartire si rest fara semn, 16 cicluri |

ALU are patru grupuri, alese de `op[4:3]`:

```
op = IR[14:10] = { grup[1:0], sel[2:0] }

00 aritmetic  -- un singur sumator rca pentru ADD SUB CMP INC DEC
01 logic      -- & | ^ ~  (AND OR XOR NOT TST MOV)
10 deplasari  -- LSR LSL RSR RSL (fire mutate, cu 1 bit)
11 lungi      -- multiplier / divider (MUL DIV MOD)
```

La final un arbore de mux-uri alege rezultatul grupului cerut.

- **Un singur sumator face toata aritmetica**: SUB = `a + ~b + 1`, INC = `a + 0 + 1`, DEC = `a + FFFF`. Se schimba doar operandul b si transportul de intrare.
- **`ready`** e 0 cat timp lucreaza MUL / DIV; unitatea de control il asteapta.
- **`div_zero_err`** e 1 la impartirea la 0.

---

## 3. Memoria: `rtl/memory/`

| Fisier | Ce face |
|---|---|
| `ram.v` | memoria de 1024 x 16 biti. Citeste asincron (iesirea urmeaza adresa), scrie pe frontul de ceas. La pornire incarca programul din fisierul `.hex`. |
| `memory_unit.v` | blocul de memorie din schema: AR, DR si mux-urile lor |

```
         PC ──┐
   imm (+X) ──┼─ ARSel ──► AR (10 biti) ──► adresa RAM
         SP ──┘
                                             RAM ──┐
   X, Y, AC, PC ────────────────── DRSel ──────────┴──► DR (16 biti)
                                                     │
                                  DR ──► RAM (la mem_wr = 1)
```

- **AR** tine adresa, **DR** tine data.
- Orice acces la memorie trece prin ele: intai se incarca AR, iar in ciclul urmator se citeste in DR (sau se scrie din DR).

---

## 4. Calea de date: `rtl/cpu/datapath.v`

Leaga ALU, memory unit si registrele, dupa schema. Pe bucati:

**a) IR si imediatul.** IR primeste instructiunea din DR. Bitii lui se folosesc asa:
- `IR[14:10]` -> operatia ALU
- `IR[9]` = `r` -> X sau Y
- `IR[8:0]` -> imediatul, care merge:
  - prin `sign_extend` spre ALU (ADDI si celelalte cu imediat)
  - prin **sumatorul de index** spre memorie: `imm + X` la LOADX / STOREX, doar `imm` la LOAD / STORE
- `IR[9:0]` -> adresa de salt

**b) X si Y.** Intrarea lor vine din mux-ul **inputSel**: DR (la LOAD) sau AC (la MOVR). Unitatea de control incarca doar unul dintre ele, dupa `r`.

**c) BSel -> ALU.** Operandul B este X, Y sau imediatul extins. Operandul A e mereu AC. Operatia e `IR[14:10]`, fortata la 0 (NOP) cand unitatea de control da `alu_en` = 0.

**d) ResSel -> AC si FLAG.** Rezultatul vine din ALU sau (mai tarziu) din unitatea ASIP, legata acum la 0. AC se incarca la `ac_ld`. Registrul de flag-uri ZNCO se incarca **doar la `flag_wr`**, deci LOAD, STORE si salturile nu le modifica (cerinta din specificatie).

**e) PC.**

```
PC + 1 ──┐
         ├─ mux ──► PC        PC.INR -> PC + 1
salt ────┘                    PC.LD  -> PCSel: adresa din IR (salt) sau DR (RET)
```

**f) SP.** Un sumator face SP + 1 sau SP - 1. Dupa reset SP = 0x3FF (sus in memorie); stiva creste in jos.

**g) Memory unit**, legat la PC, SP, X, Y, AC si la imediat.

---

## 5. Unitatea de control: `rtl/control/control_unit.v`

Partea microprogramata, construita ca la laborator.

```
          opcode (DR[15:10])
                 │
          ROM mapare (64x6)  ──► adresa microrutinei
                 │
 BA ──┐          │
      ├─ alegere urmatoarea adresa ◄── CS + conditia (ready, div0, Z, N, C, O)
CAR+1─┘          │
                 ▼
                CAR (6 biti) ──► ROM microprogram (64x20) ──► microinstructiunea
                                                                   │
                                     decodare campuri ──► semnalele spre calea de date
```

**CAR** (control address register) tine adresa microinstructiunii curente. In fiecare ciclu:
1. ROM-ul de microprogram da microinstructiunea de la adresa CAR.
2. Campurile ei se decodeaza in semnale:
   - **AR** -> `ar_ld`, `ar_sel`
   - **DR** -> `dr_ld`, `dr_sel`, `mem_wr`
   - **DEST** -> `ir_ld`, `x_ld`, `y_ld`, `ac_ld`, `flag_wr`
   - **PC** si **SP** -> comenzile lor
   - **ALU**, **B** si **IDX** -> operatia, operandul B si adresarea indexata
3. Campul **CS** alege unde se merge mai departe:
   - CAR + 1
   - ROM-ul de mapare (DISPATCH)
   - 0 (FETCH)
   - ramane pe loc (HALT)
   - BA, daca conditia testata e adevarata
4. La frontul de ceas CAR primeste noua adresa.

**Campul comun BA / CF:** CS[3] spune daca cei 12 biti sunt comenzi (CF) sau adresa de salt (BA). Cand sunt BA, comenzile sunt fortate pe 0, ca sa nu porneasca nimic din greseala.

Decodarea e facuta cu `&` / `|`, cateva `rca` si `mux2_1`, fara `case`.

---

## 6. Microprogramul: `microcode/`

| Fisier | Ce contine |
|---|---|
| `microprogram.hex` | cele 64 de microinstructiuni, una pe linie, cu comentariu: campurile in binar si notatia de transfer (`AR := PC` ...). E tabelul de la laborator, in forma pe care o incarca ROM-ul. |
| `map.hex` | pentru fiecare din cele 64 de opcode-uri, adresa microrutinei. Opcode-urile nefolosite duc la ERR (13). |

Harta microprogramului:

```
 0- 2  FETCH      (comun pentru toate instructiunile)
 3- 5  LOAD       6- 7  STORE
 8     ALU        9     CMP / TST     10-12  MUL / DIV / MOD (cu bucla pe ready)
13     ERR       14     HLT
15-19  variantele cu imediat
20-28  BRA, BRZ, BRN, BRC, BRO
29-30  JMP        31-34  RET          35  MOVR
36-40  LOADX, STOREX
41-63  libere -> ASIP
```

---

## 7. Top-ul: `rtl/cpu/cpu.v`

Contine doar doua instante, `control_unit` si `datapath`, si firele dintre ele. Semnalele de control coboara spre calea de date. `opcode`, `r`, `ready`, `div0` si flag-urile urca spre unitatea de control.

---

## 8. O instructiune urmarita: `ADD Y`

| Ciclu | CAR | Unitatea de control spune | Ce se intampla in calea de date |
|---|---|---|---|
| 1 | 0 | AR: PC | AR <- PC |
| 2 | 1 | DR: MEM, PC: +1 | DR <- instructiunea, PC <- PC + 1 |
| 3 | 2 | DEST: IR, CS: DISPATCH | IR <- DR; ROM-ul de mapare vede opcode 0x01 si da 8 |
| 4 | 8 | ALU = 1, B = R, DEST: AC + flag-uri, CS: go to FETCH | ALU face AC + Y (`r` = 1); se incarca AC si ZNCO |

Apoi CAR = 0 din nou si incepe urmatoarea instructiune.

---

## 9. Testele: `tb/`

| Fisier | Ce verifica |
|---|---|
| `tb/alu/alu_tb.v` | ALU singur: 4617 teste comparate cu un model de referinta |
| `tb/memory/tb_ram.v`, `tb_memory_unit.v` | memoria si unitatea AR / DR |
| `tb/control/tb_control_unit.v` | unitatea de control singura: testbench-ul da opcode-ul si conditiile si verifica, ciclu cu ciclu, ca CAR urmeaza drumul corect si ca semnalele corecte sunt active |
| `tb/cpu/tb_cpu.v` | procesorul intreg: incarca un program, il ruleaza pana la HLT si compara memoria cu fisierul `.exp`. Cu `+trace` afiseaza fiecare instructiune. |
| `tb/cpu/programs/*.asm` | programele de test (p1 - p6) si exemplul tau; `.hex` e codul asamblat, `.exp` valorile asteptate |

---

## 10. Scripturile: `scripts/`

| Fisier | Ce face |
|---|---|
| `asm.py` | asamblorul: transforma `ADD Y` in `0600`, rezolva etichetele, `.word` si `.org`, prinde greselile (de exemplu imediat in afara intervalului) |
| `sim_cpu.do` | in ModelSim: asambleaza un program, il ruleaza cu urmarire si deschide formele de unda |
| `test_cpu.do` | ruleaza toate cele 6 programe si arata doar rezultatele |
| `sim_control.do`, `sim_alu.do`, `sim_memory.do` | testul fiecarei unitati, separat |

---

## 11. Ordinea recomandata de citire

1. `rtl/cpu/cpu.v` - imaginea de ansamblu
2. `rtl/cpu/datapath.v` - langa schema de arhitectura
3. `rtl/control/control_unit.v` - langa `microcode/microprogram.hex`
4. `do scripts/sim_cpu.do programul_meu` in ModelSim, urmarind CAR in formele de unda

---

## 12. Drumul unui program: de la text la executie

```
 ┌──────────────────────────┐
 │ 1. programul_meu.asm     │   tu scrii programul ca text:
 │                          │       LOAD  X, a
 │    (tb/cpu/programs/)    │       ADD   Y
 └────────────┬─────────────┘       BRN   y_mare
              │
              │   do scripts/sim_cpu.do programul_meu
              ▼
 ┌──────────────────────────────────────────────────────────────┐
 │ 2. ASAMBLORUL  scripts/asm.py                                │
 │                                                              │
 │   trecerea 1: numara instructiunile si afla adresele         │
 │               etichetelor                                    │
 │                   a -> 0x100,  y_mare -> 6,  ...             │
 │                                                              │
 │   trecerea 2: pentru fiecare linie                           │
 │     mnemonic ──► tabel ──► opcode (6 biti)                   │
 │     operanzi ──► r (X = 0, Y = 1), imm (9 biti) sau adresa   │
 │     le pune pe pozitiile lor in cuvantul de 16 biti          │
 │                                                              │
 │   verifica greselile: instructiune necunoscuta, registru     │
 │   gresit, imediat in afara -256 .. 255, adresa prea mare ... │
 └────────────┬─────────────────────────────────────────────────┘
              ▼
 ┌──────────────────────────┐
 │ 3. programul_meu.hex     │   cod masina, cate o locatie pe linie:
 │                          │       @000 8100      (adresa, valoare)
 │                          │       @001 8301
 │                          │       @100 0011      (datele de la .word)
 └────────────┬─────────────┘
              │   acelasi script de ModelSim:
              │     vlog  ... compileaza tot Verilog-ul
              │     vsim  -gPROG=programul_meu.hex
              ▼
 ┌──────────────────────────────────────────────────────────────┐
 │ 4. SIMULAREA  tb/cpu/tb_cpu.v                                │
 │                                                              │
 │   ram.v ── $readmemh ──► memoria de 1024 x 16 primeste       │
 │                          programul la pornirea simularii     │
 │                                                              │
 │   reset: PC = 0, SP = 0x3FF, CAR = 0                         │
 │                                                              │
 │   procesorul ruleaza:  FETCH ──► DISPATCH ──► microrutina    │
 │                          ▲                        │          │
 │                          └────────────────────────┘          │
 │                        pana la HLT (sau ERR)                 │
 │                                                              │
 │   +trace: la fiecare instructiune afiseaza PC, instr,        │
 │           AC, X, Y, ZNCO, SP                                 │
 └────────────┬─────────────────────────────────────────────────┘
              ▼
 ┌──────────────────────────────────────────────────────────────┐
 │ 5. VERIFICAREA                                               │
 │                                                              │
 │   daca exista programul_meu.exp (@adresa valoare):           │
 │       compara memoria de la final cu valorile asteptate      │
 │   verifica si: s-a oprit in HLT? SP a revenit la 0x3FF?      │
 │                                                              │
 │   --Done: 9 instructiuni, 41 cicluri, ... 0 erori--          │
 │   + formele de unda: CAR, microinstructiunea, registrele     │
 └──────────────────────────────────────────────────────────────┘
```

### Cum asambleaza o linie (trecerea 2)

Fiecare instructiune are un format; asamblorul doar muta campurile la locul lor (`<<` = deplasare la stanga):

```
LOAD  Y, 0x100        (memorie: opcode | r | adresa 9)

    opcode LOAD = 0x20 = 100000 ──► biti 15..10
    r       Y   = 1             ──► bit  9
    adresa      = 0x100         ──► biti 8..0

    100000  1  100000000  =  1000 0011 0000 0000  =  0x8300


ADDI  -5              (imediat: opcode | 0 | imm 9 cu semn)

    opcode ADDI = 0x21 = 100001 ──► biti 15..10
    -5 pe 9 biti (complement fata de 2) = 1 1111 1011

    100001  0  111111011  =  1000 0101 1111 1011  =  0x85FB
    (in procesor, sign_extend il face inapoi -5 = 0xFFFB)


BRN   y_mare          (salt: opcode | adresa 10)

    opcode BRN = 0x27 = 100111  ──► biti 15..10
    y_mare = 6 (aflata in trecerea 1)

    100111  0000000110  =  1001 1100 0000 0110  =  0x9C06
```

### De ce doua treceri

O eticheta poate fi folosita **inainte** sa fie definita:

```
        BRN   y_mare     ; aici asamblorul inca nu stie unde e y_mare
        ...
y_mare: MOV   Y          ; abia aici apare
```

In trecerea 1 se afla doar adresele tuturor etichetelor; in trecerea 2, cand se genereaza codul, toate sunt deja cunoscute.

### Ce face fiecare fisier in acest drum

| Pas | Fisier | Rol |
|---|---|---|
| 1 | `tb/cpu/programs/*.asm` | programul tau, text |
| 2 | `scripts/asm.py` | asamblorul (tabelele de opcode-uri sunt la inceputul fisierului) |
| 3 | `tb/cpu/programs/*.hex` | codul masina generat |
| 4 | `scripts/sim_cpu.do` | ruleaza asamblorul, compileaza, porneste simularea, deschide formele de unda |
| 4 | `rtl/memory/ram.v` | incarca `.hex` in memorie (`$readmemh`) |
| 4 | `rtl/cpu/cpu.v` si restul | procesorul care executa |
| 5 | `tb/cpu/tb_cpu.v` | asteapta oprirea, afiseaza urmarirea, compara cu `.exp` |
| 5 | `tb/cpu/programs/*.exp` | valorile asteptate (optional) |
