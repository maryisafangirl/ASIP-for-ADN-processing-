#!/usr/bin/env python3
"""Asamblor pentru procesorul general (vezi docs/unitate_control.md).

Utilizare:  python3 scripts/asm.py program.asm program.hex

Sintaxa:
    ; comentariu
    eticheta:
        LOAD  X, a        ; R <- MEM[a]          (a: 0 .. 511, numar sau eticheta)
        STORE Y, a        ; MEM[a] <- R
        LOADX Y, v        ; R <- MEM[v + X]      (adresare indexata, X = index)
        STOREX Y, v       ; MEM[v + X] <- R
        ADD   X           ; AC <- AC + X
        ADDI  -5          ; AC <- AC + (-5)      (imm: -256 .. 255)
        INC               ; AC <- AC + 1
        MOVR  Y           ; Y <- AC
        BRZ   eticheta    ; daca Z: PC <- eticheta (0 .. 1023)
        JMP   procedura   ; apel (pune PC pe stiva)
        RET
        HLT
    .org  0x100           ; urmatoarele cuvinte incep de la adresa 0x100
    .word 5, -3, 0x1234   ; date

Numere: zecimal, 0x.. (hex) sau 0b.. (binar).
"""
import re
import sys

# instructiuni cu registru (format: opcode | r | 000000000)
REG = {"ADD": 0x01, "SUB": 0x02, "CMP": 0x03, "AND": 0x08, "OR": 0x09, "XOR": 0x0A,
       "TST": 0x0C, "MOV": 0x0D, "MUL": 0x18, "DIV": 0x19, "MOD": 0x1A, "MOVR": 0x3D}
# fara operand
NONE = {"NOP": 0x00, "INC": 0x04, "DEC": 0x05, "NOT": 0x0B, "LSR": 0x10, "LSL": 0x11,
        "RSR": 0x12, "RSL": 0x13, "RET": 0x30, "HLT": 0x3F}
# cu imediat (format: opcode | 0 | imm9 cu semn)
IMM = {"ADDI": 0x21, "SUBI": 0x22, "CMPI": 0x23, "ANDI": 0x28, "ORI": 0x29, "XORI": 0x2A,
       "TSTI": 0x2C, "MOVI": 0x2D, "MULI": 0x38, "DIVI": 0x39, "MODI": 0x3A}
# memorie (format: opcode | r | adresa9)
MEM = {"LOAD": 0x20, "STORE": 0x24, "LOADX": 0x1E, "STOREX": 0x1F}
# salturi (format: opcode | adresa10)
BR = {"BRA": 0x25, "BRZ": 0x26, "BRN": 0x27, "BRC": 0x2B, "BRO": 0x2E, "JMP": 0x2F}


class AsmError(Exception):
    pass


def numar(text, etichete):
    text = text.strip()
    if text in etichete:
        return etichete[text]
    try:
        return int(text, 0)
    except ValueError:
        raise AsmError(f"numar sau eticheta necunoscuta: '{text}'")


def registru(text):
    t = text.strip().upper()
    if t not in ("X", "Y"):
        raise AsmError(f"registrul trebuie sa fie X sau Y, nu '{text}'")
    return 1 if t == "Y" else 0


def in_interval(v, lo, hi, ce):
    if not lo <= v <= hi:
        raise AsmError(f"{ce} = {v} nu e in intervalul {lo} .. {hi}")
    return v


def parse(sursa):
    """Imparte sursa in (nr_linie, eticheta, mnemonic, operanzi)."""
    linii = []
    for nr, linie in enumerate(sursa.splitlines(), 1):
        linie = linie.split(";")[0].strip()
        eticheta = None
        m = re.match(r"^([A-Za-z_]\w*)\s*:(.*)$", linie)
        if m:
            eticheta, linie = m.group(1), m.group(2).strip()
        if not linie:
            linii.append((nr, eticheta, None, []))
            continue
        parti = linie.split(None, 1)
        mnem = parti[0].upper()
        ops = [o.strip() for o in parti[1].split(",")] if len(parti) > 1 else []
        linii.append((nr, eticheta, mnem, ops))
    return linii


def asambleaza(sursa):
    linii = parse(sursa)

    # trecerea 1: adresele etichetelor
    etichete, adr = {}, 0
    for nr, et, mnem, ops in linii:
        if et:
            if et in etichete:
                raise AsmError(f"linia {nr}: eticheta '{et}' definita de doua ori")
            etichete[et] = adr
        if mnem == ".ORG":
            adr = int(ops[0], 0)
        elif mnem == ".WORD":
            adr += len(ops)
        elif mnem:
            adr += 1

    # trecerea 2: codurile
    memorie, adr = {}, 0
    for nr, et, mnem, ops in linii:
        if not mnem:
            continue
        try:
            def nr_ops(n):
                if len(ops) != n:
                    raise AsmError(f"{mnem} are {n} operanzi, nu {len(ops)}")

            if mnem == ".ORG":
                adr = numar(ops[0], etichete)
                continue
            if mnem == ".WORD":
                for o in ops:
                    v = in_interval(numar(o, etichete), -32768, 65535, "valoarea")
                    memorie[adr] = v & 0xFFFF
                    adr += 1
                continue

            if mnem in REG:
                nr_ops(1)
                cod = REG[mnem] << 10 | registru(ops[0]) << 9
            elif mnem in NONE:
                nr_ops(0)
                cod = NONE[mnem] << 10
            elif mnem in IMM:
                nr_ops(1)
                v = in_interval(numar(ops[0], etichete), -256, 255, "imediatul")
                cod = IMM[mnem] << 10 | (v & 0x1FF)
            elif mnem in MEM:
                nr_ops(2)
                a = in_interval(numar(ops[1], etichete), 0, 511, "adresa")
                cod = MEM[mnem] << 10 | registru(ops[0]) << 9 | a
            elif mnem in BR:
                nr_ops(1)
                a = in_interval(numar(ops[0], etichete), 0, 1023, "adresa")
                cod = BR[mnem] << 10 | a
            else:
                raise AsmError(f"instructiune necunoscuta '{mnem}'")
        except AsmError as e:
            raise AsmError(f"linia {nr}: {e}")

        if adr in memorie:
            raise AsmError(f"linia {nr}: adresa {adr} e deja folosita")
        memorie[adr] = cod
        adr += 1
    return memorie


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)
    with open(sys.argv[1]) as f:
        sursa = f.read()
    try:
        memorie = asambleaza(sursa)
    except AsmError as e:
        print(f"{sys.argv[1]}: eroare: {e}")
        sys.exit(1)
    with open(sys.argv[2], "w") as f:
        f.write(f"// generat din {sys.argv[1]} de scripts/asm.py\n")
        for a in sorted(memorie):
            f.write(f"@{a:03X} {memorie[a]:04X}\n")


if __name__ == "__main__":
    main()
