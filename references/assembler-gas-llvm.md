# RISC-V assembler language: GNU as and LLVM (RV64, Linux)

Markers: `[S#]` = quoted in `sources/asm.sources.md`; `[E]` = proven with the toolchain here (command or adjacent example shows it); `unverified` = neither.

Local assembler: **GNU as 2.42**, default `-march` rv64g (no C), relaxation on [E] (bare `as`; the gcc driver passes other defaults, section 12). The online GNU manual pages track master and are newer than 2.42: where they differ, the 2.42 behaviour is shown with its evidence. Also installed: clang/llvm-mc 18.1.3 (Ubuntu) and riscv64-linux-gnu-gcc 13.3.0 [E] (`llvm-mc-18 --version`, `riscv64-linux-gnu-gcc --version`). LLVM statements marked `[S22]`..`[S29]` come from LLVM main source at commit 97f7027; where llvm-mc 18.1.3 was run and behaves differently, this is noted. LLVM main and 18 can differ.

Sections: 1 Syntax basics; 2 Pseudo-instruction table; 3 `li` expansions; 4 Addresses (`la`/`lla`/`lga`, PIC, `call`/`tail`/`jump`); 5 CSR and FP-CSR pseudos; 6 Directives; 7 Relocation operators; 8 `-march`/`-mabi`/CLI; 9 GNU as vs LLVM; 10 Error messages decoder; 11 Pitfalls; 12 `.s` vs `.S`: C preprocessing.

Disassembly used throughout: `riscv64-linux-gnu-objdump -dr -M no-aliases x.o` (`-M no-aliases` prints canonical instructions; default prints pseudos and hides RVC-vs-32-bit) [S15].

## 1. Syntax basics

| Item | Fact |
|---|---|
| Comment | `#` to end of line; statement separator `;` [S17] (`nop; nop` = two nops [E]) |
| Local-label prefix | `.L` symbols are normally not kept in the symbol table [S11] (`.Lfoo:` absent from `readelf -s` [E]); `.L` labels a relocation needs stay as local symbols (the `la` temp `.L0`, a numeric label used by a relaxable `j 1b`: `.L1^B1`) [E] |
| Numeric local labels | `N:` define; `Nb` nearest previous, `Nf` next. Reusable. Internal names look like `.L1^B1` in objdump [S11][E] |
| Registers | `x0..x31`, ABI names (`zero ra sp gp tp t0-t6 s0/fp s1 a0-a7 s2-s11`; roles: `abi-calling-convention.md` section 1), `f0..f31`/`ft* fs* fa*` [S1] |
| 12-bit signed immediates | accept `[-2048, 2047]`; negatives may also be written `0xfffffffffffff800..0xffffffffffffffff` (RV32 also `0xfffff800..0xffffffff`) [S1]. On RV64 `addi a0,a0,2048`, `-2049` and `0xfffff800` are `illegal operands`; on RV32 `0xfffff800` assembles [E] |
| `lui` immediate | `[0, 0xfffff]` [S1]; `lui a0,-1` and `lui a0,0x100000` fail with `lui expression not in range 0..1048575` [E][S17]; `lui a0,0x100000` also prints `value of 0000000100000000 too large for field of 4 bytes` [E] |
| ALU reg-imm aliases | `add/and/or/xor/slt/sltu/sll/srl/sra/addw/sllw...` with an immediate third operand assemble as the `...i` form (`add a0,a1,5` = `addi`); `sub a0,a1,5` is illegal [E][S18]. LLVM has the same aliases [S23] |
| FP rounding mode | extra last operand, **lowercase** only: `rne rtz rdn rup rmm dyn`; default `dyn` [S1]. `fcvt.w.s a0,fa0,RTZ` is `illegal operands` [E] |
| FP literals | the manual says C-style decimal or hex-float [S1]. 2.42: hex-float is accepted as a `fli.*` operand (`fli.s fa0,0x1p-4`) but **not** by `.float/.double`: `.float 0x1p-4` = `junk at end of line, first unrecognized character is 'p'`; decimal (`.float 3.14159`) works [E][S7] |
| Instruction alignment | the assembler does **not** realign after data in `.text`: `.byte 1` then `nop` assembles with no diagnostic and a misaligned `nop` [E]. Insert `.p2align 2` (or 1 with RVC) yourself |

## 2. Pseudo-instruction table

Rows from the asm-manual table [S1]. Every row was also assembled with 2.42 (`-march=rv64g`; `.h`/`.q` rows with `rv64gc_zfh_q`) and compared with `objdump -M no-aliases`; only deviations are noted [E]. `rd rs rt` are GPRs, `frd frs` FPRs.

| Pseudo | Expansion | Notes |
|---|---|---|
| `nop` | `addi x0, x0, 0` | RVC: `c.nop` (prints `c.addi zero,0` under no-aliases) |
| `li rd, imm` | "Myriad sequences" | section 3 |
| `mv rd, rs` | `addi rd, rs, 0` | |
| `not rd, rs` | `xori rd, rs, -1` | |
| `neg rd, rs` | `sub rd, x0, rs` | |
| `negw rd, rs` | `subw rd, x0, rs` | RV64 only |
| `sext.w rd, rs` | `addiw rd, rs, 0` | RV64 only |
| `sext.b rd, rs` / `sext.h` | `slli rd,rs,XLEN-8` ; `srai rd,rd,XLEN-8` (16 for `.h`) | one instruction with Zbb [E: shifts 0x38/0x30 on rv64g] |
| `zext.b rd, rs` | `andi rd, rs, 255` | |
| `zext.h rd, rs` | `slli rd,rs,XLEN-16` ; `srli rd,rd,XLEN-16` | single `zext.h` with Zbb [E] |
| `zext.w rd, rs` | `slli rd,rs,XLEN-32` ; `srli rd,rd,XLEN-32`; with Zba: `add.uw rd, rs, x0` | [E] both forms seen |
| `seqz rd, rs` | `sltiu rd, rs, 1` | |
| `snez rd, rs` | `sltu rd, x0, rs` | |
| `sltz rd, rs` | `slt rd, rs, x0` | |
| `sgtz rd, rs` | `slt rd, x0, rs` | |
| `sgt rd, rs, rt` / `sgtu` | `slt rd, rt, rs` / `sltu rd, rt, rs` | |
| `beqz rs, off` / `bnez` | `beq rs, x0, off` / `bne rs, x0, off` | |
| `blez rs, off` / `bgez` | `bge x0, rs, off` / `bge rs, x0, off` | |
| `bltz rs, off` / `bgtz` | `blt rs, x0, off` / `blt x0, rs, off` | |
| `bgt rs, rt, off` / `ble` | `blt rt, rs, off` / `bge rt, rs, off` | operands swapped |
| `bgtu rs, rt, off` / `bleu` | `bltu rt, rs, off` / `bgeu rt, rs, off` | |
| `j off` | `jal x0, off` | |
| `jal off` | `jal x1, off` | |
| `jr rs` / `jr off(rs)` | `jalr x0, 0(rs)` / `jalr x0, off(rs)` | |
| `jalr rs` / `jalr off(rs)` / `jalr rd, rs` | `jalr x1, 0(rs)` / `jalr x1, off(rs)` / `jalr rd, 0(rs)` | |
| `ret` | `jalr x0, 0(x1)` | RVC: `c.jr ra` |
| `call off` | `auipc x1, off[31:12]` ; `jalr x1, off[11:0](x1)` | R_RISCV_CALL_PLT + R_RISCV_RELAX [E] |
| `call rt, off` | manual: `auipc rt, off[31:12]` ; `jalr rt, off[11:0](rt)` | 2.42 differs: `call t0,f` = `auipc t1,0` ; `jalr t0,0(t1)` (t1 is the temp, rt is the link reg) [S1][S18][E] |
| `tail off` | `auipc x6, ...` ; `jalr x0, ...(x6)` | clobbers **t1** (t2 only with Zicfilp, not in 2.42) [S1][S18][E]; LLVM: "Annoyingly we have to clobber X6 and X7 because the assembler may use Zicfilp to decide which register to use." [S23] |
| `jump off, rt` | `auipc rt, off[31:12]` ; `jalr x0, off[11:0](rt)` | the form with explicit scratch |
| `tail off, rt` | same with `rt` scratch | in asm-manual [S1] but `illegal operands` in 2.42 [E]; LLVM main has `PseudoTAILReg` [S23], llvm-mc 18.1.3 rejects it (`operand must be a bare symbol name`) [E] |
| `fmv.s/.d/.h/.q frd,frs` | `fsgnj.X frd, frs, frs` | |
| `fabs.X frd, frs` | `fsgnjx.X frd, frs, frs` | |
| `fneg.X frd, frs` | `fsgnjn.X frd, frs, frs` | |
| `fgt.X rd,frs,frt` / `fge.X` | `flt.X rd,frt,frs` / `fle.X rd,frt,frs` | |
| `fence` | `fence iorw, iorw` | |
| `pause` | `fence w, 0` | needs `zihintpause` in 2.42: else `unrecognized opcode ... extension zihintpause required` [S18][E] |
| `unimp` | `c.unimp` = `0000` with C; else `csrrw x0, cycle, x0` = `0xC0001073` | [S1]; 2.42 without C printed `c0001073 unimp` [E] |
| `la/lla/lga`, `lb..ld`, `sb..sd`, `fl*/fs*` | `auipc` + op with `%pcrel_*` | section 4 |
| CSR pseudos | `csrrs/csrrw/csrrc[i]` with `x0` | section 5 |

With C/Zca enabled the assembler compresses whenever possible (`mv`→`c.mv`, `ret`→`c.jr ra`, `li a0,5`→`c.li`, `li a0,0x12000`→`c.lui`) [S15][E]. Compression is suppressed by `.option norvc` (C and all Zc*; the next `mv` stays 4 bytes, also with `-march=rv64g_zca`) [E]. `.option arch,-c` works only when C is the only source of Zca: with `-march=rv64gc` the next `mv` stays 4 bytes, with `rv64g_zca` or `rv64gc_zcb` it is still `c.mv` [E].

## 3. `li` expansions

Source of truth for GNU 2.42 is `load_const` in `tc-riscv.c` [S17]. Algorithm [S17][E]:

```text
sext32(v):  lui  rd, hi20 ; addi[w] rd, rd, lo12      (lui omitted if hi20==0; addi[w] omitted if lo12==0 and lui used)
            addiw on RV64, addi on RV32. Sign-extension makes lui 0x80000 -> 0xffffffff80000000.
other (RV64): lo = signext12(v); up = v - lo
            shift = lowest set bit of up at or above bit 12
            li rd, up >> shift   (recursive) ; slli rd, rd, shift ; addi rd, rd, lo (if lo != 0)
```

Empirical (`riscv64-linux-gnu-as -march=rv64g`, then `objdump -d -M no-aliases`) [E]:

| `li a0, ...` | RV64 sequence |
|---|---|
| `0`, `-1`, `2047`, `-2048` | `addi a0,zero,imm` |
| `2048` | `lui a0,0x1` ; `addiw a0,a0,-2048` |
| `0x12345` | `lui a0,0x12` ; `addiw a0,a0,837` |
| `0x7fffffff` | `lui a0,0x80000` ; `addiw a0,a0,-1` |
| `-0x80000000` / `0xffffffff80000000` | `lui a0,0x80000` |
| `0x80000000` | `addiw a0,zero,1` ; `slli a0,a0,0x1f` |
| `0xffffffff` | `addiw a0,zero,1` ; `slli a0,a0,0x20` ; `addi a0,a0,-1` |
| `0xdeadbeef` | `lui a0,0x38` ; `addiw a0,a0,-1353` ; `slli a0,a0,0xe` ; `addi a0,a0,-273` |
| `0x100000000` | `addiw a0,zero,1` ; `slli a0,a0,0x20` |
| `0x8000000000000000` | `addiw a0,zero,-1` ; `slli a0,a0,0x3f` |
| `0x7fffffffffffffff` | `addiw a0,zero,-1` ; `slli a0,a0,0x3f` ; `addi a0,a0,-1` |
| `0x1234567800000000` | `lui a0,0x2469` ; `addiw a0,a0,-1329` ; `slli a0,a0,0x23` |
| `0x123456789abcdef0` | `lui 0x247; addiw -1875; slli 0xe; addi -947; slli 0xc; addi 1511; slli 0xd; addi -272` (8 insns, worst case) |

RV32 (`-march=rv32g -mabi=ilp32`): `0xdeadbeef` = `lui a0,0xdeadc` ; `addi a0,a0,-273` (matches the asm-manual example [S1]); `-1` and `0xffffffff` = `addi a0,zero,-1`; `0x80000000` = `lui a0,0x80000` [E].

- GNU 2.42 ignores Zba/Zbs/Zbb when choosing a sequence: `-march=rv64gc_zba_zbb_zbs` gave the same sequences apart from RVC compression (`slli`→`c.slli`, `addi`→`c.addi` where it fits; `li a0,0xffffffff` = `addiw a0,zero,1` ; `c.slli a0,0x20` ; `c.addi a0,-1`) [E].
- **RV32 silent truncation (2.42):** `li a0, 0x100000000` with `-march=rv32g` assembles with rc=0 to a lone `lui a0,0x0` [E]. RV64 rejects values beyond 64 bits with `unsupported large constant` [E]. LLVM rejects on RV32 with `immediate must be an integer in the range [-2147483648, 4294967295]` [S22].
- `li rd, symbol` is `illegal operands`; use `la`/`lla` (address) or `lui`+`%hi`. `li a0, %lo(sym)` assembles as `addi a0,zero,0` + `R_RISCV_LO12_I` [E]. Constant expressions of `.equ` symbols work (`li a0, N*2+1`) [E].
- **LLVM differs:** `li` is expanded by `RISCVMatInt::generateMCInstSeq` [S22] which is feature-aware: it uses `BSETI` for a lone power-of-two bit with Zbs, `SH*ADD`/`SLLI.UW`/`ADD.UW` tricks with Zba, [S25]. It also differs from GNU with no Zb* at all: llvm-mc 18.1.3 `-triple=riscv64` gives `li a0,0xffffffff` = `addi a0,zero,-1` ; `srli a0,a0,32` (GNU: 3 insns) and `li a0,0xdeadbeef` = `lui a0,228023` ; `slli a0,a0,2` ; `addi a0,a0,-273` (GNU: 4 insns); with `-mattr=+zbs`, `li a0,0x8000000000000000` = `bseti a0,zero,63` [E]. Do not compare listings across the two assemblers byte-for-byte.

```asm
# check: run exit=0 march=rv64g
# li on RV64: values equal hand-built sequences, and label distances give the GNU 2.42 sequence lengths (exit 0 = all hold)
        .globl _start
_start: li      t0, 0xdeadbeef           # lui+addiw+slli+addi: 16 B
e1:     lui     t1, 0xdeadc
        addiw   t1, t1, -273             # sign-extended 0xffffffffdeadbeef
        slli    t1, t1, 32
        srli    t1, t1, 32               # back to 32 bits
        bne     t0, t1, fail
s2:     li      t2, 0x123456789abcdef0   # 8 insns: 32 B
e2:     li      t3, 0x12345678
        slli    t3, t3, 32
        li      t4, 0x9abcdef0
        add     t3, t3, t4
        bne     t2, t3, fail
        la      t5, e1
        la      t6, _start
        sub     t5, t5, t6
        li      t6, 16
        bne     t5, t6, fail
        la      t5, e2
        la      t6, s2
        sub     t5, t5, t6
        li      t6, 32
        bne     t5, t6, fail
        li      a0, 0
        j       out
fail:   li      a0, 1
out:    li      a7, 93
        ecall
```

## 4. Addresses, PIC, calls

### `la` / `lla` / `lga` [S1]

| Pseudo | Expansion | Relocs |
|---|---|---|
| `lla rd, sym` | `auipc rd, %pcrel_hi(sym)` ; `addi rd, rd, %pcrel_lo(1b)` | `PCREL_HI20`, `PCREL_LO12_I` |
| `lga rd, sym` | `auipc rd, %got_pcrel_hi(sym)` ; `l{w|d} rd, %pcrel_lo(1b)(rd)` | `GOT_HI20`, `PCREL_LO12_I` |
| `la rd, sym`, `.option nopic` (default) | alias of `lla` | |
| `la rd, sym`, `.option pic` / `-fpic` | alias of `lga` | |

- `la`/`lla`/`lga` use `rd` as the `auipc` temp; `la zero,x` is `illegal operands` (`match_rd_nonzero` [S18]); an addend outside signed 32 bits gives `offset too large` (`sym+0x7fffffff` and `sym-0x80000000` assemble; `sym+0x80000000` and `sym-0x80000001` fail) [E][S17]. `la a0, 0x1234` (constant) degrades to `li` [E].
- **GNU `la` under PIC loads from the GOT for every symbol, local ones included** (`la a1, loc` with `.option pic` emitted `GOT_HI20`) [E]. Use `lla` when you want the PC-relative form regardless of mode. `-fpic` on the `as` command line has the same effect as `.option pic` [E].
- LLVM: `la` picks `lga` when `ParserOptions.IsPicEnabled`, else `lla`; the flag starts from `MCObjectFileInfo::isPositionIndependent()` and is toggled by `.option pic/nopic` [S22].
- The operand of `%pcrel_lo` is the **label of the auipc**, not the target symbol (section 7). `la` hides this by generating an internal label (`.L0` in listings) [S1][E].

### Global load/store pseudos

| Form | Expansion | Scratch |
|---|---|---|
| `l{b,h,w,d} rd, sym` and `l{bu,hu,wu}` | `auipc rd, %pcrel_hi(sym)` ; `lX rd, %pcrel_lo(1b)(rd)` | `rd` itself |
| `s{b,h,w,d} rd, sym, rt` | `auipc rt, ...` ; `sX rd, %pcrel_lo(1b)(rt)` | `rt` (clobbered) |
| `fl{h,w,d,q} frd, sym, rt` / `fs{h,w,d,q} frs, sym, rt` | `auipc rt, ...` ; `flX frd, ...(rt)` / `fsX frs, ...(rt)` | `rt` |

[S1]. `sw a0, sym` without `rt` is `illegal operands` [E].

### Calls

- `call sym` / `call sym@plt` both give `auipc ra,0` + `jalr ra,0(ra)` with `R_RISCV_CALL_PLT` and (relax on) `R_RISCV_RELAX` in 2.42 [E]. The psABI says `R_RISCV_CALL` is deprecated and the two are interchangeable; relaxation turns the pair into `jal` within ±1 MiB [S16]. LLVM also emits `R_RISCV_CALL_PLT` [S27].
- **GNU widens conditional branches itself.** `beq a0,a1,far` with `far` out of range (also with `-mno-relax`) or undefined became `bne a0,a1,8` + `jal zero,far` (`R_RISCV_JAL`) [E][S1]. So `relocation truncated to fit: R_RISCV_BRANCH` is rare in GNU output; the failing reloc is `R_RISCV_JAL` (±1 MiB) [E]. LLVM at 97f7027 does the same via `PseudoLongB*` (and `c.beqz/c.bnez`->`beq/bne`, `c.j/c.jal`->`jal`) [S24][S29]; `jal` is relaxable only with Xqcilb [S24]. llvm-mc 18.1.3 [E]: `beq a0,a1,far` with `far` 8 KiB away became `bne a0,a1,8` ; `jal zero,far`; an undefined target gave `bne` + `jal` with `R_RISCV_JAL`; `j far` 2 MiB away = `error: fixup value out of range`.

```asm
# check: run exit=0 stdout="hello\n"
# la/lla/%pcrel_hi+%pcrel_lo reach the same non-PIC symbol; `lw rd, sym` global-load pseudo
        .globl _start
_start: la      a1, msg
        lla     a2, msg
        bne     a1, a2, fail
1:      auipc   a3, %pcrel_hi(msg)
        addi    a3, a3, %pcrel_lo(1b)    # label of the auipc, not the symbol
        bne     a1, a3, fail
        lw      t0, var                  # auipc t0 ; lw t0, %pcrel_lo(..)(t0)
        li      t1, 42
        bne     t0, t1, fail
        li      a0, 1                    # write(1, msg, 6)
        li      a2, 6
        li      a7, 64
        ecall
        li      a0, 0
        j       out
fail:   li      a0, 1
out:    li      a7, 93
        ecall
        .section .rodata
msg:    .string "hello\n"
        .p2align 2
var:    .word 42
```

## 5. CSR and FP-CSR pseudos [S1]

| Pseudo | Expansion |
|---|---|
| `csrr rd, csr` | `csrrs rd, csr, x0` |
| `csrw csr, rs` | `csrrw x0, csr, rs` |
| `csrs csr, rs` / `csrc csr, rs` | `csrrs x0, csr, rs` / `csrrc x0, csr, rs` |
| `csrwi/csrsi/csrci csr, imm` | `csrrwi/csrrsi/csrrci x0, csr, imm` (imm 0..31) |
| `rdcycle rd` / `rdtime rd` / `rdinstret rd` | `csrrs rd, cycle/time/instret, x0` (`...h` variants are RV32-only; `rdcycleh` on rv64 = `unrecognized opcode` [E]) |
| `frcsr rd` / `fscsr rd, rs` / `fscsr rs` | `csrrs rd,fcsr,x0` / `csrrw rd,fcsr,rs` / `csrrw x0,fcsr,rs` |
| `frrm rd` / `fsrm rd, rs` / `fsrm rs` / `fsrmi [rd,] imm` | same pattern on `frm` |
| `frflags rd` / `fsflags [rd,] rs` / `fsflagsi [rd,] imm` | same pattern on `fflags` |

All of the above matched `objdump -M no-aliases` on 2.42 [E]. `csrw mstatus, 8` and `csrrw a0,mstatus,8` (immediate in the register slot) assemble as `csrrwi` [E]; LLVM defines the same aliases [S23].

CSR operand: a known name, or an absolute number `0..4095`. `csrr a0, 0x1000` = `improper CSR address (4096)`; unknown identifier = `unknown CSR 'x'`; `csrwi mstatus, 32` = `improper CSRxI immediate (32)` [E][S17]. By default GNU does **not** validate CSR vs ISA/privileged spec: `csrw cycle, a0` assembled silently; with `-mcsr-check` (or `.option csr-check`) it warns `read-only CSR is written` / `invalid CSR 'hstatus', needs 'h' extension` [E][S2]. LLVM accepts all CSR names without gating on extensions [S21].

```asm
# check: run exit=0
# FP CSR pseudos: fsrm swaps frm, frrm/frflags read, csrr = csrrs rd,csr,x0
        .globl _start
_start: li      t0, 1                    # RTZ
        fsrm    t1, t0                   # t1 = old frm (0 = RNE)
        bnez    t1, bad
        frrm    t2
        bne     t2, t0, bad
        fsflagsi 0
        frflags t3
        bnez    t3, bad
        csrr    t4, frm
        bne     t4, t0, bad
        li      a0, 0
        j       out
bad:    li      a0, 1
out:    li      a7, 93
        ecall
```

## 6. Directives

### `.option` [S1][S3]

| Argument | Effect | Notes verified on 2.42 |
|---|---|---|
| `push` / `pop` | save/restore the option stack (incl. arch subset list) | `.option pop` unmatched = `Error: .option pop with no .option push` [E] |
| `rvc` / `norvc` | enable C / disable C **and all Zc\*** codegen | manual says "will be deprecated" in favour of `arch` [S1] |
| `arch, +ext[ver],-ext` / `arch, rv64...` | enable/disable extension(s) or reset to a full ISA string for a code region | `+` also enables implied extensions (`+d` on rv64i accepts `fadd.s`); `-` only removes that one, then implied ones are re-added; use inside `push`/`pop` [S1]. 2.42: after `-march=rv64g` the kept `g` re-adds m/a/f/d, so `.option arch,-d` still accepts `fadd.d` (works after `-march=rv64imafd`); `-m` leaves `zmmul` so `mul` still assembles; `-c` and `-zbb` do take effect [E][S28]. Unknown ext: `unknown ISA extension 'zzz' in .option arch '+zzz'` [E] |
| `pic` / `nopic` | changes `la` expansion | put at top of file [S3] |
| `relax` / `norelax` | emit / suppress `R_RISCV_RELAX` + `R_RISCV_ALIGN` | after `.option relax` they are emitted even if the linker cannot relax [S1]. Idiom: `push; norelax; ...; pop` |
| `csr-check` / `no-csr-check` | CSR validation (section 5) | [S3] |
| `exact` / `noexact` | no assembler compression/branch relaxation and implies `norelax` | **not in 2.42**: `Warning: unrecognized .option directive: exact` and nothing changes (any unknown `.option` is only a warning, LLVM too) [E][S17][S22]. LLVM main implements `exact` [S22]; llvm-mc 18.1.3 does not: `warning: unknown option, expected 'push', 'pop', 'rvc', 'norvc', 'arch', 'relax' or 'norelax'` [E] |

- EF_RISCV_RVC: manual says `.option arch,+c` "won't set EF_RISCV_RVC" [S1]. **2.42 does set it** (`-march=rv64g` + `.option arch,+c`: `Flags: 0x5, RVC` vs `0x4`; `.option rvc` too) [E][S17]. `Tag_RISCV_arch` is unchanged only if `.option pop` closes the change; unbalanced, it shows `..._c2p0_...` [E].
- GP init must not be relaxed (`push; norelax; la gp, __global_pointer$; pop` [S1][S3], used in the example below); why: `abi-calling-convention.md` section 9 "Linker relaxation and gp".

```asm
# check: run exit=0 march=rv64gc
# .option push/pop scoping: Zbb for one function, norvc/norelax for one region; label distances prove it
        .globl  _start
        .text
_start: li      a1, 0xff
        li      a2, 0x0f
        jal     ra, f_zbb
        li      t0, 0xf0
        bne     a0, t0, fail
        li      t0, 4
        bne     a3, t0, fail
        la      t1, c_end
        la      t2, c_beg
        sub     t1, t1, t2
        li      t0, 2                    # outside norvc: mv compresses to c.mv
        bne     t1, t0, fail
        la      t1, f_end
        la      t2, f_fixed
        sub     t1, t1, t2
        li      t0, 12                   # mv stays 4 B, la gp stays auipc+addi (8 B)
        bne     t1, t0, fail
        li      a0, 0
        j       out
fail:   li      a0, 1
out:    li      a7, 93
        ecall
        .option push
        .option arch, +zbb
f_zbb:  andn    a0, a1, a2
        cpop    a3, a0
        ret
        .option pop
c_beg:  mv      a0, a1
c_end:
        .option push
        .option norvc
        .option norelax
f_fixed: mv     a0, a1
        la      gp, __global_pointer$    # GP init must not be relaxed
f_end:
        .option pop
        .attribute stack_align, 16
```

### Alignment [S1][S8][S9][S10]

- `.align n`: **on RISC-V an alias of `.p2align`**, `2^n` bytes (`.align 3` = 8 B [E][S1]; the GAS doc says the meaning "varies by architecture" [S8]); LLVM also treats it as a power of two [S26]. `.p2align p2[, fill[, max]]`: `2^p2` bytes, `max` = skip limit [S9]. `.balign b[, fill[, max]]`: `b` bytes [S10].
- In a code section with relaxation on, GNU always inserts `N - IALIGN` bytes of NOPs (12 for `.p2align 4` without C, even when only 4 are needed) and puts `R_RISCV_ALIGN` at the first pad byte with that count as addend; the linker deletes the excess [E][S16]. With `norelax` (or `-mno-relax`) exactly the needed NOPs are emitted and no reloc [E]. NOP mix: at most one `c.nop`, rest 4-byte `nop` [S17].
- Data sections: plain fill, `.balign 4, 0xaa` pads with `0xaa`, `.p2align 3, 0x55` with `0x55` [E].

```asm
# check: run exit=0
# .align is 2^n on RISC-V, .balign is bytes; label distances prove it (exit 0 = all three hold)
        .globl _start
_start: j       go
        .balign 16
a16:    nop
        .align  3
a8:     nop
        .balign 4
a4:     nop
go:     la      t0, a16
        la      t1, a8
        la      t2, a4
        andi    a0, t0, 15               # a16 is 16-aligned
        sub     t3, t1, t0
        addi    t3, t3, -8               # .align 3 = 8 bytes: a8 = a16 + 8
        or      a0, a0, t3
        sub     t4, t2, t1
        addi    t4, t4, -4               # .balign 4 = 4 bytes: a4 = a8 + 4
        or      a0, a0, t4
        li      a7, 93
        ecall
```

### Sections, symbols, data, macros [S1][S13]

- `.section name[, "flags"[, @type[, args]]]`; flags `a w x M S G T R ...`; e.g. `.section .rodata.str1.1,"aMS",@progbits,1` [S13] (`as` + `readelf -SW` lists flags `AMS`, entsize 1 [E]). Shorthands `.text .data .rodata .bss` [S1].
- `.type sym, @function`, `.size sym, .-sym`, `.globl`, `.local`, `.comm`, `.equ`, `.string/.asciz`, `.zero n` [S1]. LLVM accepts `.half/.hword`→`.2byte`, `.word`→`.4byte`, `.dword`→`.8byte` aliases [S22].
- Data: `.byte .2byte/.half/.short .4byte/.word/.long .8byte/.dword/.quad .float .double .dtprelword .dtpreldword .sleb128 .uleb128 .variant_cc` [S1]. `.uleb128/.sleb128` take only constant expressions (symbol differences allowed for `.uleb128`) [S3]; 2.42: `.sleb128 b-a` = `non-constant .sleb128 is not supported` plus an internal error, `.uleb128 b-a` assembles [E]. `.bfloat16` is in the master doc [S3] but `unknown pseudo-op` on 2.42 [E].
- `.macro name a, b=default, c:req, rest:vararg` ... `.endm`; use `\a`; invoke by position or `key=value`; `.purgem` to redefine (a second `.macro m` without it = `Macro 'm' was already defined`) [S14][E]; a missing `:req` argument = `Missing value for required parameter 'c' of macro 'm'` [E]. Example in the `.insn` block above.
- `.attribute tag, value` with `tag` name or number; names `Tag_RISCV_{arch,stack_align,unaligned_access,priv_spec,priv_spec_minor,priv_spec_revision}`, prefix may be dropped [S1][S3]. `.attribute arch, "rv64i2p1_m2p0_c2p0"` overrides the recorded arch string (2.42 still adds implied extensions: readelf shows `rv64i2p1_m2p0_c2p0_zmmul1p0`) [E]; `-mno-arch-attr` suppresses the default attribute section [S2][E].

### `.insn` [S1][S3][S5]

| Form | Example | Result [E] |
|---|---|---|
| `.insn <type> fields` | `.insn r 0x33, 0, 0, a0, a1, a2` | `add a0,a1,a2` |
| symbolic opcode | `.insn r OP, 0, 0x20, a0, a1, a2` | `sub a0,a1,a2` |
| I / S / U | `.insn i OP_IMM, 0, a0, a1, 5` ; `.insn s STORE, 3, a2, 16(a1)` ; `.insn u LUI, a0, 0x12345` | `addi` / `sd` / `lui` |
| custom space | `.insn r CUSTOM_0, 0, 0, a0, a1, a2` | `.insn 4, 0x00c5850b` |
| raw | `.insn 0xc58533` or `.insn 4, 0xc58533` | `add a0,a1,a2`; length mismatch: `.insn 2, 0xc58533` = `value conflicts with instruction length` |
| compressed | `.insn cr 2, 9, a0, a1` ; `.insn ci 1, 0, a0, 5` | `c.add` / `c.addi` |

Field order: group by opcode, function, register, immediate fields, each listed LSB to MSB (`opcode7, funct3, funct7, rd, rs1, rs2`) [S1]. Format letters `r r4 i s sb/b u uj/j cr ci ciw css cl cs ca cb cj`, opcode names `OP OP_IMM LOAD STORE BRANCH JAL CUSTOM_0..3 MADD ...` [S5]. Prefer `.insn` over `.word` in text: `.word` is shown as data because of mapping symbols [S3]. LLVM main also takes `.insn [length,] value` [S22]; llvm-mc 18.1.3 rejects both `.insn 4, 0xc58533` and `.insn 0xc58533` with `expected instruction format` [E].

```asm
# check: run exit=0
# numeric local labels (1f/1b) reused; .macro with default arg; .insn encodes `add a0,a1,a2`
        .macro  sys_exit code=0
        li      a0, \code
        li      a7, 93
        ecall
        .endm
        .text
        .globl _start
_start:
        li      t0, 3
        li      t1, 0
1:      addi    t1, t1, 10
        addi    t0, t0, -1
        bnez    t0, 1b                   # nearest preceding 1:
        j       1f                       # nearest following 1:
        sys_exit 1
1:      li      t2, 30
        bne     t1, t2, 2f
        li      a1, 7
        li      a2, 5
        .insn   r 0x33, 0, 0, a0, a1, a2 # add a0,a1,a2
        li      t3, 12
        bne     a0, t3, 2f
        sys_exit
2:      sys_exit 2
```

CFI (`.cfi_startproc`/`.cfi_endproc`, `.cfi_def_cfa_offset`, `.cfi_offset`, ...): `abi-calling-convention.md` section 12 "DWARF registers and CFI for hand-written functions".

## 7. Relocation operators [S1][S4]

| Operator | Reloc (as emitted) | Instruction slot | Pair with |
|---|---|---|---|
| `%hi(sym)` | `R_RISCV_HI20` | `lui` | `%lo` |
| `%lo(sym)` | `R_RISCV_LO12_I` / `_S` | I-type, load, store, `addi` | `%hi` |
| `%pcrel_hi(sym)` | `R_RISCV_PCREL_HI20` | `auipc` | `%pcrel_lo(label)` |
| `%pcrel_lo(label)` | `R_RISCV_PCREL_LO12_I` / `_S` (reloc symbol is the label, shown `.L1^B1`) | I-type, load, store | label on the `auipc` |
| `%got_pcrel_hi(sym)` | `R_RISCV_GOT_HI20` | `auipc` | `%pcrel_lo(label)` |
| `%tprel_hi/lo/add(sym)` | `TPREL_HI20`, `TPREL_LO12_I/S`, `TPREL_ADD` | `lui`, mem/addi, `add rd,rs,tp,%tprel_add(sym)` | Local Exec |
| `%tls_ie_pcrel_hi(sym)` | `R_RISCV_TLS_GOT_HI20` | `auipc` | `%pcrel_lo`; pseudo `la.tls.ie` |
| `%tls_gd_pcrel_hi(sym)` | `R_RISCV_TLS_GD_HI20` | `auipc` | `%pcrel_lo`; pseudo `la.tls.gd` |

HI/LO rounding: `%hi(C)` already compensates for the sign of `%lo(C)`: `lui a0,%hi(0x40003800)` = `lui a0,0x40004`, `addi a0,a0,%lo(...)` = `addi a0,a0,-2048` [E]. psABI: absolute pair `HI20` = `(symbol_address + 0x800) >> 12`, `LO12` = `symbol_address` (the `+0x800` rounding is what lets `%lo` sign-extend); the PC-relative pair uses `(symbol_address - hi20_reloc_offset + 0x800) >> 12` [S16]. Listing, 2.42, `-mno-relax` [E]:

```text
lui a1,%hi(sym+8) ; ld a1,%lo(sym+8)(a1)       R_RISCV_HI20 sym+0x8 ; R_RISCV_LO12_I sym+0x8     (sd ...%lo(sym)(a2): LO12_S)
1: auipc a3,%pcrel_hi(sym) ; addi a3,a3,%pcrel_lo(1b)   PCREL_HI20 sym ; PCREL_LO12_I .L1^B1       (%got_pcrel_hi: GOT_HI20; store: PCREL_LO12_S)
lui a6,%tprel_hi(tv) ; add a6,a6,tp,%tprel_add(tv) ; lw a7,%tprel_lo(tv)(a6)   TPREL_HI20 ; TPREL_ADD ; TPREL_LO12_I
```

`%pcrel_lo` must name a label whose instruction carries a matching `PCREL_HI20`/`GOT_HI20`/`TLS_*_HI20`, else the linker fails with `dangerous relocation: %pcrel_lo missing matching %pcrel_hi` [E][S20]. psABI: the label "points to a valid HI20 PC-relative relocation pointing to the symbol" [S16]. Absolute `%hi/%lo` is only valid in the low/sign-extended 2 GiB (medlow); `%pcrel_*` gives ±2 GiB around PC [S4][S15].

## 8. `-march`, `-mabi`, CLI

| Option | GNU as [S2] | Notes |
|---|---|---|
| `-march=ISA` | base + extensions | grammar below |
| `-misa-spec=` | default versions when `-march` omits them | `-misa-spec=2.2` (default): `g` = `i2p0_m2p0_a2p0_f2p0_d2p0_zmmul1p0` (no zicsr/zifencei listed); `-misa-spec=20191213`: `i2p1_m2p0_a2p1_f2p2_d2p2_zicsr2p0_zifencei2p0_zmmul1p0` [E]; accepted values 2.2, 20190608, 20191213 [E] |
| `-mabi=` | `ilp32 ilp32f ilp32d ilp32e lp64 lp64f lp64d lp64e (lp64q/ilp32q with Q)` | sets ELF float-ABI flag [E] |
| `-mrelax` / `-mno-relax` | linker-relaxation relocs; default on | `R_RISCV_RELAX` appears only with relax on [E] |
| `-fpic` / `-fPIC` / `-fno-pic` | `la` expansion (section 4) | default no-pic for bare `as`; the Ubuntu gcc driver passes `-fpic` (section 12) [E] |
| `-march-attr` / `-mno-arch-attr` | emit/suppress default `.riscv.attributes` | |
| `-mcsr-check` / `-mno-csr-check` | validate CSRs vs ISA, read-only writes | default off [E] |

`-march` grammar (toolchain conventions [S15]):
1. First letter after `rv32`/`rv64` must be `i`, `e` or `g`.
2. Single-letter extensions may appear in any order; multi-letter (`z*`, `s*`, `x*`) must be separated by `_`, may be non-canonical order.
3. Version `NpM`: `rv32i2p1` = I v2.1. `g` = `IMAFD` (spec ≤ 2.2) or `IMAFD_Zicsr_Zifencei` (spec ≥ 20190608). Profiles are `profile[_ext]*`, e.g. `rvi20u64_zbkb_zkne` = `rv64i_zbkb_zkne` [S15].
4. Emitted `Tag_RISCV_arch` is always canonical order with explicit versions (`-march=rv32g` -> `rv32i2p0_m2p0_a2p0_f2p0_d2p0_zmmul1p0`: 2.42 appends the implied `zmmul`) [S6][E].

GNU 2.42 on this machine [E][S28]:

```text
rv64gc / rv64gc_zba / rv64gczba (no underscore) ok      RV64GC -> "RV64GC: ISA string cannot contain uppercase letters"
rv64 -> "rv64: first ISA extension must be `e', `i' or `g'"          rv64g_zzz -> "rv64g_zzz: unknown prefixed ISA extension `zzz'"
rv64gcb -> "cannot find default versions of the ISA extension `b'" (use _zba_zbb_zbs)   rv64i_xfoo -> "x ISA extension `xfoo' must be set with the versions"
rva22u64 / rvi20u64 -> "rva22u64: ISA string must begin with rv32 or rv64"   (profiles not accepted by 2.42; the master doc lists them [S2])
rv64gcv -> v implies zve32f zve32x zve64d zve64f zve64x zvl32b zvl64b zvl128b (and f d)
```

`-mabi` constraints (2.42) [E]: `-march=rv64g -mabi=ilp32` = `32-bit ABI not yet supported on 64-bit ISA`; `-march=rv64i -mabi=lp64d` = `ilp32d/lp64d ABI can't be used when d extension isn't supported`; `-march=rv64g -mabi=lp64` = ELF flags `0x0` (soft), `lp64f` = `0x2`, `lp64d` = `0x4`. Mixed soft/hard objects fail at link time: `can't link double-float modules with soft-float modules`, or `can't link soft-float modules with double-float modules` with the objects in the other order (the message names the later object's ABI first) [E]. psABI ABI names and register conventions: [S15]. The `-march` default for the local build of bare `as` is rv64g, not rv64gc [E]; `riscv64-linux-gnu-gcc -c` passes `-march=rv64imafdc_zicsr_zifencei -mabi=lp64d -misa-spec=20191213 -fpic` to `as` (`gcc -v`) [E].

## 9. GNU as vs LLVM integrated assembler

| Topic | GNU as 2.42 [E] | LLVM (main source; 18.1.3 where marked [E]) |
|---|---|---|
| `li` expansion | `load_const`: `lui/addiw/slli/addi`, no Zb* use [S17] | `RISCVMatInt`, feature-aware (Zbs `BSETI`, Zba, ...) [S25]; differs from GNU even without Zb* (section 3) [E] |
| CSR names | any *known* name or 0..4095 accepted whatever the ISA (`unknown CSR` otherwise); `-mcsr-check` optional [E] | named CSRs not gated on extensions [S21]; unknown names rejected [S22] |
| Zicsr/Zifencei/Zicntr/Zihpm | not gated under the default `-misa-spec=2.2`: `csrr`, `fence.i`, `rdcycle` assemble with `-march=rv64i`; with `-misa-spec=20191213` `csrr`/`fence.i` need `zicsr`/`zifencei` (`rdcycle` still assembles) [E] | not gated: "Unconditionally allowing instructions from zifencei, zicsr, zicntr, and zihpm" [S21] |
| `-march` ordering/case | lowercase only, order free | order of z/s/x not enforced [S21]; profiles supported [S21] (not in clang 18.1.3: `-march=rva22u64` = `invalid arch name 'rva22u64', string must begin with rv32{i,e,g} or rv64{i,e,g}` [E]) |
| diagnostics | `illegal operands \`insn\``, `unrecognized opcode \`x\`, extension \`m\` or \`zmmul\` required` | `invalid operand for instruction`, `instruction requires the following:`, `unrecognized instruction mnemonic` [S22]; 12-bit immediate out of range (`addi`/`andi`/`slti`/`addiw` 2048, `lw`/`sw` 4096): `operand must be a symbol with %lo/%pcrel_lo/%tprel_lo modifier or an integer in the range [-2048, 2047]` (llvm-mc 18.1.3 [E]) |

Other differences are in context: `tail sym, rt` (section 2), RV32 `li` range and `PseudoLongB*` branch widening (sections 3, 4), `la` PIC choice (section 4), `.option exact` (section 6). Same in both: `.align n` = `2^n` [S26], `call` emits `R_RISCV_CALL_PLT` [S27], comment char `#` [S26], the ALU reg-imm aliases [S23], `.insn [length,] value` (LLVM main [S22]; not llvm-mc 18.1.3 [E]), `.attribute`, `.option push/pop/rvc/norvc/relax/norelax/pic/nopic/arch`; unknown `.option` is a warning in both [E][S22]; LLVM experimental extensions need `-menable-experimental-extensions` and an `experimental-` prefix in llvm-mc [S21].

## 10. Error messages decoder

| Message | Source | Meaning / fix |
|---|---|---|
| `illegal operands \`op a,b\`` | as [S17] | mnemonic exists, no operand form matches: wrong count/type, immediate out of range (`addi ...,2048`, `lw a0,4096(a1)`, `sub a0,a1,5`), bad register name (`x32`, `s12`), unsupported pseudo form (`tail f,t2`, `sw a0,sym`), a `#define` name `as` never saw (section 12) [E] |
| `unrecognized opcode \`x\`` | as | unknown mnemonic, or valid only on another XLEN (`addw` on rv32i: no extension text) [E] |
| `unrecognized opcode \`mul..\`, extension \`m\` or \`zmmul\` required` | as | enable via `-march` or `.option arch,+m` [E] |
| `improper CSR address (4096)` / `improper CSRxI immediate (32)` | as | numeric CSR > 0xfff / `csr?i` immediate > 31 [S17][E] |
| `unknown CSR \`name\`` | as | identifier is not a CSR name (typo, or name not known to this binutils) [E] |
| `improper shift amount (64)` | as | `slli` shamt >= XLEN (`slliw` >= 32) [E] |
| `offset too large` / `unsupported large constant` / `lui expression not in range 0..1048575` | as | `la sym+off` beyond signed 32-bit / `li` > 64 bits / `lui` with `-1` (use `0xfffff`) [E] |
| `bad fli constant operand ...` | as | `fli.s fa0, 0.3`: only the 32 listed values [S1][E]; the master doc's `improper fli value operand` is a different, strtof-mismatch case [S7] |
| `relocation truncated to fit: R_RISCV_HI20 against symbol 'sym'` | ld [S19] | `%hi` target not in low/sign-ext 2 GiB (medlow). Use `%pcrel_hi`/`la` (`--defsym sym=0x123456789a` reproduced) [E] |
| `relocation truncated to fit: R_RISCV_PCREL_HI20 ...` / `R_RISCV_CALL_PLT` | ld | target farther than ±2 GiB from PC (`--defsym sym=0x1000000000` reproduced); load a full 64-bit address with `li` and `jr`/`jalr` [E] |
| `relocation truncated to fit: R_RISCV_JAL ...` | ld | `j`/relaxed branch > ±1 MiB [E][S16] |
| `dangerous relocation: %pcrel_lo missing matching %pcrel_hi` | ld [S20] | `%pcrel_lo` argument is not the label of an `auipc` with `%pcrel_hi` [E] |

## 11. Pitfalls

Checklist; the section named has the proof.

1. `.align 3` is 8 bytes on RISC-V; write `.p2align`/`.balign` (section 6).
2. `tail` and `call rt, sym` clobber `t1` as the `auipc` temp in 2.42 (section 2); `la` under `.option pic`/`-fpic` is a GOT load even for local symbols, use `lla` (section 4).
3. `%pcrel_lo(sym)` is wrong, `%pcrel_lo(label_on_auipc)` is right (section 7).
4. 2.42 deviates from the master manual: `.option arch,+c` sets `EF_RISCV_RVC`; `.option exact` is a warning-only no-op (use `norvc` + `norelax`); `pause` needs `zihintpause`; `tail f, rt` is rejected (sections 2, 6).
5. RV32 `li` of a 33+ bit constant truncates silently in GNU (section 3). An out-of-range conditional branch is widened to `inverted-branch + jal`, which fails past ±1 MiB with `R_RISCV_JAL` (section 4).
6. `-march` is lowercase only; bare `b` and profile names fail on 2.42; with bare `as` and no `-march` you get rv64g, so `c.addi` fails with ``extension `c' or `zca' required`` (section 8); the gcc driver passes rv64gc (section 12).
7. Data in `.text` can misalign later instructions with no diagnostic (section 1); `-M no-aliases` is needed to see which instructions were compressed (disassembly note at the top).
8. `#define`/`#include` in a `.s` file are silently comments; preprocess a `.S` first (section 12).

## 12. `.s` vs `.S`: C preprocessing

GNU `as` does not run the C preprocessor [S30]: no `#define`, `#include`, `#if`, no function-like macros. Its own `#` is a line comment [S17][S31], so a `#define` line is silently ignored, as is `#if 0 ... #endif` (the body is assembled). Exception: a `#` line whose first token is a number is a logical line/file marker, not a comment [S31] (`# 100 "fake.s"` then a bad line reports `fake.s:100` [E]; the manual calls the feature deprecated [S31]). The `.S` suffix means "must be preprocessed" to the compiler driver (`.s` = plain assembler) [S32]; the gcc driver preprocesses a `.S` before `as` [S30]. Without the gcc driver, do it by hand with a cpp (host cpp below; `riscv64-linux-gnu-cpp -P -x assembler-with-cpp` gives the same output for a `#define` test [E]) (`-x assembler-with-cpp` is a language name `-x` accepts [S32]; host `gcc -v -E x.S` and `gcc -v -E -x assembler-with-cpp x.S` run the same `cc1 -E -lang-asm` [E]):

```asm
# check: run exit=3
# as is not cpp: the #if 0 body is not honoured; exit 3 proves the "dead" li assembled (cpp would give 1)
        .globl _start
_start: li      a0, 1
#if 0
        li      a0, 3
#endif
        li      a7, 93
        ecall
```

Console, run here (host cpp 13.3.0, as 2.42) [E]:

```console
$ cat hello.S
#define EXIT_CODE 7
#define SYS_EXIT  93
        .globl _start
_start: li      a0, EXIT_CODE
        li      a7, SYS_EXIT
        ecall
$ riscv64-linux-gnu-as hello.S -o hello.o
hello.S: Assembler messages:
hello.S:4: Error: illegal operands `li a0,EXIT_CODE'
hello.S:5: Error: illegal operands `li a7,SYS_EXIT'
$ cpp -P -x assembler-with-cpp hello.S > hello.s && cat hello.s
        .globl _start
_start: li a0, 7
        li a7, 93
        ecall
$ riscv64-linux-gnu-as hello.s -o hello.o && riscv64-linux-gnu-ld hello.o -o hello && qemu-riscv64-static ./hello; echo exit=$?
exit=7
```

`gcc -E -P -x assembler-with-cpp file.S > file.s` is equivalent (`-P` = no linemarkers [S33]; checked with host gcc [E]); `riscv64-linux-gnu-gcc -c file.S` does both steps (13.3.0; `-nostdlib -static` on the example above gives exit=7 under qemu) [E]. Through this Ubuntu gcc driver `as` gets `-fpic` and rv64gc: `la a0,loc` on a local symbol becomes a GOT load (`R_RISCV_GOT_HI20`) and `mv` becomes `c.mv`, while bare `as` gives `R_RISCV_PCREL_HI20` and a 4-byte `addi` [E]; use `lla`, or pass `-fno-pic -march=rv64g` (gives the bare-`as` output) [E]. `-DNAME=val` works as for C [E]. Without `-P` cpp emits linemarkers `# 1 "file.S"` [S34] that `as` reads as logical line/file numbers [S31], so errors point at the `.S` line (`e.S:3: Error: unrecognized opcode`), with `-P` at the `.s` line [E].

`__ASSEMBLER__` is "defined with value 1 when preprocessing assembly language" [S35] (`cpp -x assembler-with-cpp -dM` prints `#define __ASSEMBLER__ 1` [E]): guard C declarations in a header shared with asm with `#ifndef __ASSEMBLER__`.

Pitfalls (host cpp 13.3.0 [E]; the cpp manual says cpp works on assembly "with caution" and advises C-style comments and simple macros [S36]):

| Pitfall | Fact |
|---|---|
| `#` comments | a comment line that starts like a directive is one: `# include the table` = `#include expects "FILENAME"`, `# if this fails` = `missing binary operator`; `# loop over the table` and `# don't clobber` pass through untouched. Write `/* */` comments: cpp strips them, `as` also accepts them [S31][S36] |
| `//` comments | cpp strips `// c` in this mode, but `as` does not: in a `.s`, `li a1, 5 // c` = `illegal operands` (division). `//` works only in `.S` |
| multi-instruction macros | a cpp macro is one line: join with `;` (RISC-V statement separator [S17]): `#define PUSH(r) addi sp, sp, -16; sd r, 0(sp)` expands to `addi sp, sp, -16; sd ra, 0(sp)`. `.macro` (section 6, `\arg`, newlines) needs no cpp and passes through cpp unchanged [E] |
| predefined macros | host cpp defines `linux` and `unix` as 1 (`la a0, linux` becomes `la a0, 1`); `-undef` removes system macros but keeps `__ASSEMBLER__` [S37][S38]. Host cpp is x86: `__riscv`/`__riscv_xlen` are not defined; `riscv64-linux-gnu-cpp -x assembler-with-cpp -dM` defines `__riscv 1` and `__riscv_xlen 64` [E] |
| suffix | `as x.S` never preprocesses (it ignores the suffix); `gcc -E x.s` prints nothing ("Input files that don’t require preprocessing are ignored" [S32]), so add `-x assembler-with-cpp` for a `.s` name [E] |
