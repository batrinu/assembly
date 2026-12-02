# RISC-V RV64 psABI: calling convention, stack, ELF, relocations

Scope: RV64 on Linux, hand-written GNU as. Markers: `[Sn]` = quoted in `sources/abi.sources.md`; `[E]` = reproduced with the local toolchain (binutils 2.42, qemu-user 8.2.2, gdb 15.1, riscv64-linux-gnu-gcc 13.3.0; command shown or in the adjacent example); `unverified` = not checked. psABI text read at riscv-elf-psabi-doc master `56561cb` (2026-11-16) and re-read at `9d1eacc` (2026-12-02; riscv-elf.adoc unchanged, riscv-cc.adoc changed in two sentences, reflected in sections 2 and 3), then at `699b8f1` (2026-12-02; riscv-cc.adoc unchanged, riscv-elf.adoc "Procedure Calls" and the call-relaxation text reworded, reflected in sections 8 and 9). Nothing below is from memory.

**Contents:** 1 Registers - 2 Integer CC - 3 FP CC - 4 Varargs - 5 Stack/frames/red zone - 6 ABI names, -march/-mabi, e_flags - 7 Code models - 8 Relocations - 9 Relaxation and gp - 10 TLS - 11 ELF attributes/symbols - 12 DWARF and CFI - 13 Syscalls - 14 Pitfalls - 15 Cheat sheet - 16 Struct offsets - 17 Rarely needed (attribute merge rules, ld crash)

## 1. Registers and who saves what

| x | ABI | Role | Preserved across calls |
|---|-----|------|------------------------|
| x0 | zero | constant 0 | immutable |
| x1 | ra | return address | no |
| x2 | sp | stack pointer | yes |
| x3 | gp | global pointer (section 9) | unallocatable (never change) |
| x4 | tp | thread pointer (section 10) | unallocatable (never change) |
| x5-x7 | t0-t2 | temporaries | no |
| x8-x9 | s0/fp, s1 | callee-saved (s0 = frame pointer if one exists) | yes |
| x10-x17 | a0-a7 | arguments; a0-a1 also return values | no |
| x18-x27 | s2-s11 | callee-saved | yes |
| x28-x31 | t3-t6 | temporaries | no |

[S1] [S2]. "Preserved: no" = caller-saved: save it yourself across a call. Standard-ABI procedures *should not* modify `gp` or `tp` ("signal handlers may rely upon their values"); fixed registers like `gp` and `tp` "never change" [S2]. A platform wanting a dedicated register should take `gp` with gp relaxation disabled [S2]. Registers pseudos and stubs use behind your back (`call` -> ra, `tail` -> t1, PLT -> t0-t3): section 14.

| f | ABI | Role | lp64 (soft) | lp64f / lp64d |
|---|-----|------|-------------|---------------|
| f0-f7, f28-f31 | ft0-ft7, ft8-ft11 | temps | no | no |
| f10-f17 | fa0-fa7 | args; fa0-fa1 return | no | no |
| f8-f9, f18-f27 | fs0-fs1, fs2-fs11 | saved | no | yes, only if value <= ABI_FLEN |

[S3] [S8] ("No floating-point registers, if present, are preserved across calls" in the integer-only convention) [S9] (fs0-fs11 preserved under the hardware FP convention "provided they hold values no more than ABI_FLEN bits wide"). With lp64f a `double` in `fs0` is therefore NOT guaranteed preserved (ABI_FLEN=32) [S3].

Vector (standard convention) [S4]: `v0-v31`, `vl`, `vtype`, `vxrm`, `vxsat` are all caller-saved temporaries; vectors carry no arguments or returns; procedures may assume `vstart` is zero on entry and on return. A separate "variant" convention (v0 = first mask arg; v8-v23 args; v1-v7 and v24-v31 callee-saved) is for functions that pass vector arguments; they must be marked `STO_RISCV_VARIANT_CC` [S4] [S34].

## 2. Integer calling convention (lp64 rules; also the base of lp64f/lp64d)

| Item | Rule | Src |
|------|------|-----|
| Arg registers | a0-a7 in order; overflow goes to stack by value | S5 |
| Return | same as the first named arg of that type; a0 (+a1) | S6 |
| Scalar <= XLEN | one register | S5 |
| Narrow ints | widened to 32 bits by signedness, then **sign-extended** to 64: `unsigned int` arrives sign-extended | S5 |
| Scalar 2xXLEN (`__int128`, `long double`) | low half in lower-numbered reg, high in next; one reg left: low in reg, high on stack | S5 |
| Scalar > 2xXLEN | by reference (address replaces it) | S5 |
| Aggregate <= XLEN | one register, fields as in memory | S6 |
| Aggregate <= 2xXLEN | register pair, lower-addressed chunk in lower reg; padding bits undefined | S6 |
| Aggregate > 2xXLEN | by reference; so are C++ aggregates with non-trivial copy ctor/dtor/vtable | S6 |
| Return by reference | caller allocates, passes address as implicit first param (a0); callee need not return it | S6 |
| Stack arg alignment | max(type alignment, XLEN), capped at stack alignment | S5 |
| First stack arg | at offset 0 from `sp` on function entry, rest at higher addresses | S8 |
| Empty struct/union | ignored by C compilers that support them | S6 |
| `float`/`double` (soft ABI) | scalar rules (a narrow one is widened to XLEN, upper bits undefined) [S5]; `_Complex` like a 2-field struct | S6 |

Type sizes and alignments: section 16. Demo: hidden return pointer for a 24-byte struct, and a `{double; long}` struct split across `fa0` + `a0` under lp64d (section 3).

```asm
# check: run exit=42
    .text
    .globl _start
_start:
    addi  sp, sp, -32
    mv    a0, sp              # hidden pointer: struct big { long x, y, z; } is > 2*XLEN
    call  mkbig
    ld    t0, 0(sp)
    ld    t1, 8(sp)
    ld    t2, 16(sp)
    add   s1, t0, t1
    add   s1, s1, t2          # 1+2+3 = 6
    li    t0, 30
    fcvt.d.l fa0, t0          # struct pair { double d; long i; }: d -> fa0, i -> a0
    li    a0, 6
    call  pairsum             # (long)d + i = 36
    add   a0, a0, s1          # 42
    addi  sp, sp, 32
    li    a7, 93
    ecall
mkbig:
    li    t0, 1; sd t0, 0(a0)
    li    t0, 2; sd t0, 8(a0)
    li    t0, 3; sd t0, 16(a0)
    ret
pairsum:
    fcvt.l.d t0, fa0, rtz
    add   a0, a0, t0
    ret
```
[E] (default `as` for this march emits the lp64d flag set, see section 6).

## 3. Hardware FP calling convention (lp64f / lp64d)

Adds fa0-fa7 (fa0-fa1 return). Named args only; variadic args follow the integer convention [S9].

- Real FP arg goes in an FP arg reg if width <= ABI_FLEN and one is free; else integer rules. FP argument registers are used "whether or not the integer registers have been exhausted" [S9].
- A value narrower than FLEN in an FP reg is "1-extended (NaN-boxed) to FLEN bits" [S9]: a `float` in a 64-bit FP register has its upper 32 bits all ones.
- "struct" is flattened (nested structs and arrays; empty fields and zero-length arrays ignored; `packed`/`aligned` irrelevant) [S9]:
  - one real: like a standalone real if it gets an FP register, else as an integer-convention aggregate;
  - two reals (each <= ABI_FLEN) and 2 free FP regs: two FP regs in memory order, no aligned-pair requirement;
  - one real (<= ABI_FLEN) + one integer/bitfield (<= XLEN), with at least one FP and one integer arg reg free: one FP reg + one int reg, either field order; an integer narrower than XLEN leaves the remaining bits unspecified; otherwise integer convention [S81]. gcc 13.3: `struct {double d; int i;}` = {2.0, -1} -> `fld fa0` + `li a0,-1` [E];
  - complex: like a struct of two reals;
  - anything else (and **all unions**): integer convention.
- `long double` (128-bit) exceeds ABI_FLEN=64 under lp64d, so it follows the 2xXLEN integer scalar rule [S5]: usually an a-register pair, split register/stack when only one is left, stack when none (derived from S5 + S9 + S10 + S14). gcc 13.3 `-O2` [E]: `take_ld(1.0L)` -> `ld a0,0(a5); ld a1,8(a5)`; with seven `long` args before it, low half in `a7`, high half at `0(sp)`.
- Returns mirror first-named-argument placement [S9].

## 4. Varargs

Base rule [S7]: variadic args are passed like named ones, except a variadic arg with 2xXLEN alignment and size <= 2xXLEN goes in an **even-aligned** register pair (or stack); once one variadic arg spills to the stack, all later args do too (an arg register may be left unused). Variadic FP args use integer registers even under lp64d [S9].

`va_list` is a `void*`; `va_start` points at a *varargs save area* the callee builds immediately below entry `sp`, filled with entry values of the unused integer arg registers in sequence, flowing straight into the caller's stack args [S13]. Demo: 8 variadic longs, 7 in a1-a7 and the 8th at entry `sp`.

```asm
# check: run exit=36
    .text
    .globl _start
_start:
    li   a0, 8            # n; variadic longs are 1..8
    li   a1, 1; li a2, 2; li a3, 3; li a4, 4
    li   a5, 5; li a6, 6; li a7, 7
    addi sp, sp, -16
    li   t0, 8
    sd   t0, 0(sp)        # 8th variadic arg: stack, at callee's entry sp
    call vsum
    addi sp, sp, 16
    li   a7, 93
    ecall

vsum:                     # long vsum(long n, ...)
    addi sp, sp, -64
    sd   a1,  8(sp)       # save area = [entry_sp-56, entry_sp)
    sd   a2, 16(sp); sd a3, 24(sp); sd a4, 32(sp)
    sd   a5, 40(sp); sd a6, 48(sp); sd a7, 56(sp)
    addi t0, sp, 8        # va_list
    li   t2, 0
1:  beqz a0, 2f
    ld   t1, 0(t0)        # va_arg(ap, long)
    addi t0, t0, 8
    add  t2, t2, t1
    addi a0, a0, -1
    j    1b
2:  mv   a0, t2
    addi sp, sp, 64
    ret
```
[E]

## 5. Stack, frames, frame pointer, red zone

- Stack grows down; `sp` is 16-byte (128-bit) aligned **on procedure entry and throughout execution** in the standard ABI [S8]. Keep every `addi sp, sp, -N` a multiple of 16.
- **No red zone.** "Procedures must not rely upon the persistence of stack-allocated data whose addresses lie below the stack pointer." [S8] Move `sp` before storing.
- The psABI text read here defines no frame layout beyond alignment, the optional frame record [S12] and the varargs save area [S13]; save slots are your choice, but tell the unwinder (section 12).
- Frame pointer: optional; if present it is `s0` (x8), still callee-saved. A frame record is two pointers: lowest address = previous frame pointer, next = return address. After the prologue `fp` = CFA (the entry `sp`): `ra` at `fp-8`, previous `fp` at `fp-16`; chain ends in NULL [S12]. Platform decides conformance (may omit in leaf functions, or not maintain a chain) [S12].
- Linux/qemu-user at `_start`: `sp` 16-aligned, `0(sp)` = argc, `gp` = `tp` = 0 [E] (`sp & 15 | gp | tp` exited 0, argc readable; real kernel: unverified).

Non-leaf function with frame record and CFI; recursion proves callee-saved `s1` and the ra/fp slots:

```asm
# check: run exit=120
    .text
    .globl _start
_start:
    .cfi_startproc
    .cfi_undefined ra         # end of chain for unwinders
    li   a0, 5
    call fact
    li   a7, 93
    ecall
    .cfi_endproc

fact:                         # long fact(long n)
    .cfi_startproc
    addi sp, sp, -32
    .cfi_def_cfa_offset 32
    sd   ra, 24(sp)           # = fp-8
    .cfi_offset ra, -8
    sd   s0, 16(sp)           # = fp-16
    .cfi_offset s0, -16
    sd   s1, 8(sp)
    .cfi_offset s1, -24
    addi s0, sp, 32           # fp = CFA
    .cfi_def_cfa s0, 0
    mv   s1, a0
    li   t0, 2
    blt  a0, t0, 1f
    addi a0, a0, -1
    call fact
    mul  a0, a0, s1
    j    2f
1:  li   a0, 1
2:  ld   ra, 24(sp)
    .cfi_restore ra
    ld   s1, 8(sp)
    .cfi_restore s1
    ld   s0, 16(sp)
    .cfi_def_cfa sp, 32       # CFA must leave s0 in the same step s0 is reloaded
    .cfi_restore s0
    addi sp, sp, 32
    .cfi_def_cfa_offset 0
    ret
    .cfi_endproc
```
[E]

## 6. ABI names, -march / -mabi, e_flags

| ABI | Float regs for args | e_flags float field | Requires | Src |
|-----|---------------------|---------------------|----------|-----|
| lp64 | none (FP values in int regs) | 0x0 SOFT | any RV64 | S10 |
| lp64f | <= 32-bit (ABI_FLEN=32) | 0x2 SINGLE | F | S10 |
| lp64d | <= 64-bit | 0x4 DOUBLE | D | S10 |
| lp64q | <= 128-bit | 0x6 QUAD | Q | S10 |

`LP64*` is only compatible with RV64 ISAs [S10]. Default ABIs for general-purpose systems: RV32G -> ILP32D, **RV64G -> LP64D** [S11]. Zfinx code always uses the integer-only ABIs [S11].

`-march` = which instructions may be emitted; `-mabi` = argument-passing convention and e_flags. Independent but constrained: lp64f/lp64d need F/D in `-march`; `-mabi=lp64` with an F/D `-march` is legal (FP instructions used internally, FP args in int regs; GCC manual example `-march=rv64ifd -mabi=lp64`) [S60]. GCC's default `-mabi` is "system dependent" and its manual lists no lp64q [S60]. Observed with binutils 2.42 `as -march=rv64gc` [E]:

| `-mabi` | `readelf -h` Flags |
|---------|--------------------|
| none or lp64d | `0x5, RVC, double-float ABI` |
| lp64f | `0x3, RVC, single-float ABI` |
| lp64 | `0x1, RVC, soft-float ABI` |

With no `-mabi`, `-march=rv64imac` and F-only `rv64imafc` give soft-float; `-march=rv64gcq -mabi=lp64q` gives 0x7 (RVC + QUAD) [E]. Errors [E]: `as -march=rv64imac -mabi=lp64d` -> `Error: ilp32d/lp64d ABI can't be used when d extension isn't supported` (lp64q without Q likewise); `ld` on lp64d + lp64 objects -> `can't link soft-float modules with double-float modules` + `failed to merge target specific data`.

`e_flags` layout [S21]: bit0 `EF_RISCV_RVC` 0x1, bits1-2 float ABI (mask 0x6), bit3 `EF_RISCV_RVE` 0x8, bit4 `EF_RISCV_TSO` 0x10, bit5 `EF_RISCV_RV64ILP32` 0x20 (experimental), bit6 `EF_RISCV_RVY` 0x40 (RVY pure-capability ABI; its calling conventions "are not yet defined") [S82], bits 24-31 non-standard. The layout table [S21] still lists only RVC to RV64ILP32 before *Reserved*. The float ABI does not control whether FP instructions are used internally [S21].

Link-time merge [S22]: RVC and TSO are OR-ed; float ABI, RVE and RV64ILP32 mismatches are errors. Observed with ld 2.42 [E]: an rv64g object (0x4) plus an rv64gc one links to 0x5; an `_ztso` object plus an rv64gc one links to 0x15; lp64d with lp64f, lp64 or lp64e objects is a link error. So mixing `-march` is fine, mixing `-mabi` is not.

## 7. Code models and addressing

| Model | Reach | Sequence | Src |
|-------|-------|----------|-----|
| medlow | absolute addresses in the low 2 GiB and top 2 GiB (`0x0..0x7FFFF7FF`, `0xFFFFFFFF7FFFF800..`) | `lui %hi` + `addi/ld/sd %lo` | S20 |
| medany | any symbol within PC +-2 GiB (PC-0x80000800 .. PC+0x7FFFF7FF) | `auipc %pcrel_hi` + `%pcrel_lo` | S20 |
| medium PIC | as medany; non-local symbols through GOT | `auipc %got_pcrel_hi` + `ld %pcrel_lo` | S20 |
| large (RV64 only, not with PIC) | whole 64-bit space | literal pool: `auipc` + `ld`, calls via `jalr` | S20 |

GCC: `-mcmodel=medlow` is the default unless configured otherwise; medany code "is position-independent, but is not guaranteed to function correctly when linked into position-independent executables or libraries" [S61] / [S20]. In asm: `la` is `lla` (PC-relative) for non-PIC and `lga` (GOT) under `-fpic`/`.option pic` [S54] [E: `as -fpic` and `.option pic` turn `la` into `R_RISCV_GOT_HI20`]. Undefined weak symbols should be reached through the GOT under medany [S20].

Reach test [E]: the `lui %hi(var)` program links and runs at the default 0x10000 but fails at 4 GiB (`ld -Ttext=0x100000000 -Tdata=0x100010000`: `relocation truncated to fit: R_RISCV_HI20 against symbol `var'`), while the `auipc %pcrel_hi` version exits 42 at both. The positive limits sit exactly where [S20] puts them (negative ends not tried): `lui %hi` with `var` at 0x7ffff7ff exits 42, at 0x7ffff800 `ld` reports the HI20 truncation; `auipc` with `var` at PC+0x7ffff7ff exits 42, at PC+0x80000000 `ld` reports `relocation truncated to fit: R_RISCV_PCREL_HI20`.

## 8. Relocations an asm programmer meets

| Assembler | Emits (enum) | Pair / note | Src |
|-----------|--------------|-------------|-----|
| `%hi(sym)` | HI20 (26) on `lui` | value `(S+A+0x800)>>12` | S24 |
| `%lo(sym)` | LO12_I (27) / LO12_S (28) | `S+A`; the `+0x800` in HI20 compensates for LO sign-extension | S24 |
| `%pcrel_hi(sym)` | PCREL_HI20 (23) on `auipc` | | S25 |
| `%pcrel_lo(label)` | PCREL_LO12_I (24) / _S (25) | operand is a **label on the `auipc`**, not the symbol; linker finds the HI20 there | S25 S50 |
| `%got_pcrel_hi(sym)` | GOT_HI20 (20) | low half via `%pcrel_lo(label)`; addend must be 0 | S23 S50 |
| `%tprel_hi/lo/add(sym)` | TPREL_HI20 29 / LO12_I 30 / LO12_S 31 / ADD 32 | TLS local exec; `%tprel_add` is a 4th operand of `add ..., tp, %tprel_add(sym)` | S23 S50 |
| `%tls_ie_pcrel_hi` / `%tls_gd_pcrel_hi` | TLS_GOT_HI20 (21) / TLS_GD_HI20 (22) | = `la.tls.ie` / `la.tls.gd` | S50 S23 |
| `%tlsdesc_hi/load_lo/add_lo/call` | TLSDESC_HI20 62, LOAD_LO12 63, ADD_LO12 64, CALL 65 | in the psABI; **rejected by binutils 2.42 `as`**, as is a `la.tlsdesc` pseudo | S23 S28 [E] |
| `call sym` / `call sym@plt` | CALL_PLT (19) + RELAX on `auipc ra`+`jalr ra` for both; CALL (18) is a deprecated alias | psABI: "interchangeable", `@plt` "optional and ignored"; a CALL_PLT to a non-preemptible, non-IFUNC symbol in the same input section must not use a PLT entry [S26]; binutils 2.42 emits CALL_PLT + RELAX for both [E]; `tail sym` = same pair via `t1` and `jr` (asm manual: `x6`, `x7` with Zicfilp, which 2.42 does not accept) [S54] [E] | S26 S54 |
| `j`/`jal`, branch | JAL (17) +-1 MiB (21-bit even offset), no RELAX [E]; BRANCH (16) +-4 KiB (13-bit even offset) | as 2.42 [E], with or without `-mno-relax`: `beq a0,a1,ext` (undefined) and a `beq` to a label in another section become `bne a0,a1,.+8` + `j` with R_RISCV_JAL; only a `beq` to a global in the same section keeps `beq` + R_RISCV_BRANCH | S23 S26 |
| relax on | RELAX (51) at same offset | licence for the linker to rewrite. Observed on `call`/`tail`, `%hi`/`%lo`, `%pcrel_hi`/`%pcrel_lo`, `%tprel_*`, and the `%pcrel_lo` after `%got_pcrel_hi`; **not** on `jal`/branches or on an explicit `auipc ... %got_pcrel_hi` (`la -fpic`/`lga` do put it there) [E] | S31 |
| `.p2align` in relaxed text | ALIGN (43), addend = padding bytes | worst-case padding up front; the linker only deletes bytes [S32] [E: `.p2align 4` at offset 0 gave `R_RISCV_ALIGN *ABS*+0xe`] | S23 S32 |
| data words | 32 (1), 64 (2), 32_PCREL (57), ADD8-64 (33-36), SUB8-64 (37-40), SET6-32 (53-56), SUB6 (52) (label differences); dynamic only: RELATIVE 3, JUMP_SLOT 5, TLS_DTPMOD64 7, TLS_DTPREL64 9, TLS_TPREL64 11, TLSDESC 12, IRELATIVE 58 | | S23 |

`tail` clobbers **t1**, `call` writes `ra` [E]. Global load/store pseudos (`lw rd, sym`) exist; the store form needs a scratch register as last operand [S54]. Pseudo expansions: `assembler-gas-llvm.md`.

Absolute, PC-relative and GOT forms side by side, as assembled (`-march=rv64gc`) [E]:

```asm
# check: run exit=42
    .option norelax
    .text
    .globl _start
_start:
    lui   a0, %hi(var)             # R_RISCV_HI20
    lbu   a1, %lo(var)(a0)         # R_RISCV_LO12_I
    lla   a2, var                  # auipc + addi: PCREL_HI20 / PCREL_LO12_I
    lbu   a3, 0(a2)
1:  auipc a4, %pcrel_hi(var)       # PCREL_HI20; label sits on the auipc
    lbu   a5, %pcrel_lo(1b)(a4)    # PCREL_LO12_I -> label 1
    add   a1, a1, a3
    add   a1, a1, a5               # 14 * 3
    mv    a0, a1
    li    a7, 93
    ecall
    .data
    .globl var
var: .byte 14
```

`riscv64-linux-gnu-objdump -dr` on the object lists exactly the relocations named in the comments (and, without `.option norelax`, an `R_RISCV_RELAX` beside each) [E]. `la.tls.ie`/`la.tls.gd` (TLS_GOT_HI20 / TLS_GD_HI20 + PCREL_LO12_I), `call __tls_get_addr@plt` (CALL_PLT) and `auipc ... %got_pcrel_hi(ext)` + `ld %pcrel_lo(1b)` assemble and carry the relocations in the table [E]; `as -fpic` makes plain `la a0, ext` the GOT form.

## 9. Linker relaxation and gp

Rule: the linker relaxes only where a `R_RISCV_RELAX` sits on the same offset as a candidate relocation [S31]. Assembler default is relax on [S52]. Controls: `.option norelax` / `relax` / `push` / `pop` (region) [S51], `as -mno-relax` (no RELAX relocs emitted) [S52], `ld --no-relax` (linker does not relax) [E].

| Relaxation | Rewrite | Condition | Src |
|------------|---------|-----------|-----|
| call | `auipc+jalr` -> `jal` | target within +-1 MiB | S36 |
| compressed call/tail | -> `c.jal` (RV32 only) / `c.j` | +-2 KiB | S36 |
| **gp** | `lui/auipc` deleted, access -> `off(gp)` | `Tag_RISCV_x3_reg_usage` 0 or 1, symbol within gp +-2 KiB | S30 |
| tp / zero page / c.lui | TLS LE sequence -> `off(tp)` (within tp +-2 KiB); `lui` deleted, `off(x0)` (symbol in `0..0x7ff` or top 2 KiB); `lui` -> `c.lui` (symbol fits) | | S37 |
| GOT load | `auipc+l[w\|d]` GOT -> `c.li`/`addi rd,zero` (absolute symbol in 0..0x7ff / top 2 KiB, incl. undefined weak) or `auipc`+`addi` (relative symbol bound in the object, within +-2 GiB) | RELAX on **both** GOT_HI20 and PCREL_LO12_I | S37 |

Observed [E]: `call fact` linked to `jal ra, <fact>`; a call target 0xFF000 bytes away still became `jal`, one 0x200000 bytes away stayed `auipc`+`jalr`. ld 2.42 did not relax a GOT load in a `-static` link of `la a0, var` under `-fpic` (both relocations carried RELAX, yet `auipc`+`ld` stayed; reason not established, so do not assume it fires). A hand-written `auipc ..., %got_pcrel_hi(sym)` has no RELAX (section 8), so it is never a candidate.

### gp: the bare-`_start` crash

**Symptom:** a program with no libc startup dies with SIGSEGV (qemu-user exit 139) on its first access to static data, and `riscv64-linux-gnu-objdump -d` shows `lbu a0,-2032(gp)` or `addi a1,gp,-2032` where the source said `lbu a0, var` / `la a1, var`.
**Cause:** the linker defines `__global_pointer$`; "It is assumed that program startup code will load the value of the `__global_pointer$` symbol into register `gp`" [S30]. With relaxation on, ld rewrites every near-data access (`lbu a0, var` and `la` both observed) to `off(gp)`, and nothing set `gp`: qemu-user starts with `gp`=0 [E]. Confirmed in gdb: `Program received signal SIGSEGV` at the first such instruction, `p/x $gp` = 0 [E]. (What a real Linux kernel or the C runtime does at entry: `unverified`.)

**Fixes** (any one) [E]: (a) initialise `gp` at the top of `_start` with relaxation off (example below); (b) `.option norelax` at the top of the file or `as -mno-relax`, so no RELAX relocations exist [S51] [S52]; (c) `ld --no-relax`. Each of (b) and (c) alone makes the example below, with its init block removed, exit 42 instead of 139. Never leave the init pair relaxable: it relaxes into a NOP-like `mv gp, gp` [S30] [S51]; observed [E]: without the `.option norelax` wrapper ld deleted the `auipc` and rewrote the `addi` to `addi gp,gp,0` (00018193, which objdump prints as `mv gp,gp`), `gp` stayed 0 and the program exited 139.

```asm
# check: run exit=42
    .text
    .globl _start
_start:
    .option push
    .option norelax
1:  auipc gp, %pcrel_hi(__global_pointer$)
    addi  gp, gp, %pcrel_lo(1b)
    .option pop
    lbu   a0, var              # linker may turn this into  lbu a0, off(gp)
    la    a1, var
    lbu   a1, 0(a1)
    add   a0, a0, a1
    li    a7, 93
    ecall
    .data
pad: .skip 16
var: .byte 21
```

After `ld`, `lbu a0, var` becomes `lbu a0,-2032(gp)` with no `lui`/`auipc`; delete the init block and it exits 139 [E]. `__global_pointer$` must be in `.dynsym` for dynamically linked executables with gp-relative accesses [S30]. An absent `Tag_RISCV_x3_reg_usage` is treated as 0, i.e. gp-relaxable [S30]. `tp` has the same bare-`_start` problem (section 10). Diagnose a binary: `riscv64-linux-gnu-objdump -d x | grep '(gp)'`; `nm x | grep global_pointer` gives the value `gp` should hold.

## 10. TLS

RISC-V uses TLS **Variant I** with `tp` "containing the address one past the end of the TCB" [S27]. Models:

| Model | Use | Sequence | Relocs |
|-------|-----|----------|--------|
| Local Exec | static executable | `lui %tprel_hi; add r,r,tp,%tprel_add; lw %tprel_lo(sym)(r)` | TPREL_* [S27] |
| Initial Exec | load-time static TLS in shared libs (`DF_STATIC_TLS`); `dlopen` may fail | `la.tls.ie r,sym; add r,r,tp` | TLS_GOT_HI20 [S27] |
| Global / Local Dynamic | PIC libs, `dlopen`-safe; LD and GD "generate equivalent object code" | `la.tls.gd a0,sym; call __tls_get_addr@plt` | TLS_GD_HI20 [S27] |
| TLS descriptors | GD alternative, near-IE speed | `%tlsdesc_*`; entry called with a0 = arg/result (returns `addr - tp`), `t0` = link reg, all other regs callee-saved except vector state | TLSDESC_* [S28] |

Local exec with no libc: `tp` is 0 at `_start` under qemu-user (section 5) and `.tdata`/`.tbss` "are copied or allocated to the thread local storage space of newly created threads" [S27], which no runtime does in a bare `_start`; point `tp` at your own block (it is not initialised from `.tdata`). Here the linker resolved `counter` to offset 0, so TLS relaxation made it `sw t0, 0(tp)` [E]:

```asm
# check: run exit=42
    .text
    .globl _start
_start:
    .option push
    .option norelax                # else la may become addi tp,gp,off (gp = 0)
    la    tp, tlsblk               # we own tp in a bare _start
    .option pop
    li    t0, 41
    lui   a5, %tprel_hi(counter)
    add   a5, a5, tp, %tprel_add(counter)
    sw    t0, %tprel_lo(counter)(a5)
    lw    t0, %tprel_lo(counter)(a5)
    addi  a0, t0, 1
    li    a7, 93
    ecall
    .section .tdata,"awT",@progbits
    .globl counter
counter: .word 7
    .data
    .p2align 4
tlsblk: .skip 64
```

Without the `norelax` wrapper, moving `tlsblk` 16 bytes further into gp range turned the `la` into `addi tp,gp,-2032` and the program exited 139 [E] (section 9).

## 11. ELF attributes, symbols, mapping symbols

- `.riscv.attributes` (type `SHT_RISCV_ATTRIBUTES` 0x70000003): odd tag = string, even = integer; unknown tag with `(N % 128) < 64` is an error, `>= 64` ignorable [S29]. View with `readelf -A`; by default `as` emits only `Tag_RISCV_arch` (the normalised `-march` string, which merges as a superset at link time); `as -mno-arch-attr` drops the section only when the source has no `.attribute`; with `.attribute stack_align, 16` the output still has `Tag_RISCV_arch` as well as `Tag_RISCV_stack_align` [S52] [E]. Directive: `.attribute` takes a number or `Tag_RISCV_arch` / `_stack_align` / `_unaligned_access` / `_priv_spec*` [S51]; the short forms `arch`, `stack_align`, `unaligned_access` and plain numbers also assemble [E]. Tag table and merge rules: section 17.
- Symbols: `st_other` bit 0x80 = `STO_RISCV_VARIANT_CC` marks functions not following the standard CC; the object needs `DT_RISCV_VARIANT_CC` (0x70000001) if it has JUMP_SLOTs to such symbols [S34].
- Mapping symbols (local, NOTYPE, size 0): `$d` data, `$x` code, `$x<ISA>` code with a different ISA string; used by disassemblers [S33].
- `PT_RISCV_ATTRIBUTES` is deprecated [S34].

## 12. DWARF registers and CFI for hand-written functions

DWARF numbers [S40]: 0-31 = x0-x31 (ra = 1, sp = 2, s0 = 8, s1 = 9); 32-63 = f0-f31 (fs0 = 40); 64 = alternate frame return column (signal-handler return address); 96-127 = v0-v31 (v8 = 104); 4096-8191 = CSRs (4096 + CSR number). gas accepts ABI names or numbers: `fs0` -> r40, `104` -> `v8`, `.cfi_offset 4096+0x300` -> `r4864 (mstatus)` [E]; inspect with `readelf --debug-dump=frames`.

Directives [S53]:

| Directive | Meaning |
|-----------|---------|
| `.cfi_startproc [simple]` / `.cfi_endproc` | bracket each function; `.eh_frame` is the default output (`.cfi_sections .debug_frame` / `.sframe` change or add to it). Without `simple` it emits initial rules: here CIE has CFA = `sp`+0, return column = `ra`; `simple` emits none [E] |
| `.cfi_def_cfa reg, off` | CFA = reg + off |
| `.cfi_def_cfa_register reg` / `.cfi_def_cfa_offset off` | change only the register / only the (absolute) offset |
| `.cfi_adjust_cfa_offset off` | offset is added to the previous one (relative) |
| `.cfi_offset reg, off` | previous value of reg is saved at CFA+off |
| `.cfi_rel_offset reg, off` | same, but off is from the *current CFA register* ("the number will match the code it’s annotating") |
| `.cfi_val_offset reg, off` | previous value of reg is CFA+off |
| `.cfi_restore reg` | rule back to what it was after the initial instructions |
| `.cfi_undefined reg` | previous value unrecoverable (`ra` in `_start`: ends the chain) |
| `.cfi_register r1, r2` / `.cfi_same_value reg` | saved in another register / unchanged |
| `.cfi_remember_state` / `.cfi_restore_state` | push / pop all rules: for an epilogue in the middle of a body |
| `.cfi_return_column reg`, `.cfi_signal_frame`, `.cfi_escape bytes` | non-default return column, signal trampoline, raw opcodes |

Rules: a directive takes effect at the address where it sits (`.cfi_def_cfa_offset 16` before the `addi sp, sp, -16` gave a rule from the function's first byte, after it a `DW_CFA_advance_loc` first [E]), so put each one immediately after the instruction it describes; with an `s0`-based CFA, switch back to an `sp` CFA in the same step `s0` is reloaded (the `fact` example, section 5) [E].

Early epilogue in the middle of a body, sp-only frame (assemble-only; `readelf --debug-dump=frames` shows `DW_CFA_remember_state` ... `DW_CFA_restore_state` after the `ret`, so code after the `ret` has the full frame again) and register-name forms [E]. Every epilogue needs its own CFI rows: remember/restore only brings the body's rules back after the first one, so the second epilogue repeats `.cfi_restore ra` and `.cfi_def_cfa_offset 0` (in the FDE they appear as a second `DW_CFA_restore: r1 (ra)` and `DW_CFA_def_cfa_offset: 0` after the `DW_CFA_restore_state` [E]):

```asm
# check: assemble
f:  .cfi_startproc
    addi sp, sp, -16
    .cfi_def_cfa_offset 16
    sd   ra, 8(sp)
    .cfi_offset ra, -8
    beqz a0, 1f
    call g
    .cfi_remember_state
    ld   ra, 8(sp)
    .cfi_restore ra
    addi sp, sp, 16
    .cfi_def_cfa_offset 0
    ret
    .cfi_restore_state
1:  ld   ra, 8(sp)
    .cfi_restore ra
    addi sp, sp, 16
    .cfi_def_cfa_offset 0
    ret
    .cfi_endproc

g:  .cfi_startproc
    .cfi_offset fs0, -32           # DWARF r40 (register names or numbers)
    .cfi_offset 104, -16           # v8 by number
    .cfi_endproc
```

gdb 15.1 over `qemu-riscv64-static -g PORT` uses this: with the section 5 `fact` assembled `as -g`, `bt` at a breakpoint on the `mul` lists every `fact` frame down to `_start ()`; with every `.cfi_*` line deleted it stops after `#1` with `Backtrace stopped: frame did not save the PC` [E]. So hand-written functions that save `ra` need CFI for gdb to unwind them (why gdb gives up without it: `unverified`).

## 13. Syscalls and the vector caveat

psABI: "The calling convention for system calls does not fall within the scope of this document." [S15]. Linux: `ecall`, number in `a7`, args `a0-a5` [S70]. One rule (owner: `linux-userspace.md` section 1, with the kernel-source proof): result in `a0` only; the kernel restores `a1`-`a7` (kernel-source proof in that file, not repeated in this file's sources); syscall(2) also lists `a1` as a second return register, so do not keep live data in `a1` across a call you have not checked. Vector registers are clobbered by system calls [S80], so reload them after any `ecall` in a vector loop.

## 14. Pitfalls

1. Bare `_start` + default relaxation + near data: SIGSEGV from `off(gp)` with `gp` = 0 (section 9).
2. `unsigned int`/`int` args are sign-extended to 64 bits, never zero-extended [S5]. Zero-extend yourself if needed: `zext.w a0, a0` (one `add.uw` with Zba; without Zba it expands to `slli`/`srli` by 32 [E]). A 32-bit return value follows the same rule [S6], so leave it sign-extended (`sext.w`).
3. `%pcrel_lo` takes the *label of the auipc*, not the data symbol: `%pcrel_lo(var)` links to "dangerous relocation: %pcrel_lo missing matching %pcrel_hi" [E].
4. Variadic FP args go in integer registers even under lp64d [S9]. A `float` in an integer register (lp64, or variadic) has undefined upper bits [S5].
5. `tail` clobbers `t1`; `call` clobbers `ra`. A default-style PLT stub uses `t3` and `jalr t1, t3` (landing-pad style: `t2`) and the PLT header uses t0-t3 [S35]: never keep state in t0-t3 across an external call.
6. `.p2align` under relaxation inserts worst-case nop padding at assembly time; do not rely on exact `.text` byte offsets before link [E].
7. `char` is **unsigned** on RISC-V [S16]: `lbu` for `char`/`uint8_t`, `lwu` (not `lw`) for `uint32_t` (section 16).

## 15. Inspect-it cheat sheet

On a cross host (x86-64 here) plain `objdump -d` fails with `can't disassemble for architecture UNKNOWN!` [E]; use `riscv64-linux-gnu-objdump`. Plain `readelf` reads any ELF.

```console
$ readelf -h x.o | grep -E 'Flags|Class'        # e_flags: RVC / float ABI / RVE / TSO
$ readelf -A x.o                                # .riscv.attributes (arch, stack_align, ...)
$ readelf -rW x.o                               # relocations incl. R_RISCV_RELAX / ALIGN
$ riscv64-linux-gnu-objdump -dr x.o             # code + relocation next to each instruction
$ readelf --debug-dump=frames x                 # CFI: CIE/FDE, DW_CFA_* with DWARF numbers
```

## 16. Struct offsets: `.equ` offsets that match the C layout

LP64 sizes/alignments (bytes) [S16] [S14]: `char`/`bool` 1/1, `short` 2/2, `int` 4/4, `long`/`long long`/pointer 8/8, `float` 4/4, `double` 8/8, `long double` and `__int128` 16/16, `wchar_t` 4/4 (Linux, signed). "Structs and unions are aligned to the alignment of their most strictly aligned member. The size of any object is a multiple of its alignment." [S16] Field offset = running offset rounded up to the field's alignment (the ordinary C rule; the psABI text read here does not restate it). riscv64-linux-gnu-gcc 13.3 gives offsets 0 2 4 8 16, sizeof 24, alignof 8 for `struct rec` [E: the `_Static_assert` block below compiles; changing the `flag` offset to 17 fails with `static assertion failed: "flag"`].

```c
// check: compile
#include <stdint.h>
#include <stddef.h>
struct rec { uint8_t kind; uint16_t port; uint32_t id; uint64_t val; uint8_t flag; };
/* offsets 0 2 4 8 16; sizeof 24 (7 bytes tail padding); alignof 8 */
_Static_assert(offsetof(struct rec, kind) == 0, "kind");
_Static_assert(offsetof(struct rec, port) == 2, "port");
_Static_assert(offsetof(struct rec, id) == 4, "id");
_Static_assert(offsetof(struct rec, val) == 8, "val");
_Static_assert(offsetof(struct rec, flag) == 16, "flag");
_Static_assert(sizeof(struct rec) == 24, "size");
_Static_assert(_Alignof(struct rec) == 8, "align");
```

One `.equ` per field plus the size; no literal offsets in code. The macro lays data out with `.org`, which errors (`attempt to move .org backwards`) if an offset is too small for the preceding fields, so data and code share one definition; the loop strides by `REC_SIZE`. The second record has the top bit set in `kind`, `port` and `id`, so the exit status (the field sum mod 256 = 59, plus 0 from the `srli` only if every load zero-extended) also tells `lbu`/`lhu`/`lwu` from `lb`/`lh`/`lw`: swapping any one gives 58 [E]. It checks that code and data agree on one set of offsets (changing `REC_SIZE` to 32 still exits 59), not that they equal the C compiler's: that part is the `_Static_assert` block above (gcc 13.3) [E].

```asm
# check: run exit=59
    .option norelax
    .equ REC_KIND, 0
    .equ REC_PORT, 2
    .equ REC_ID,   4
    .equ REC_VAL,  8
    .equ REC_FLAG, 16
    .equ REC_SIZE, 24

    .macro rec kind, port, id, val, flag
    .balign 8
9:  .byte  \kind
    .org 9b + REC_PORT; .half  \port
    .org 9b + REC_ID;   .word  \id
    .org 9b + REC_VAL;  .dword \val
    .org 9b + REC_FLAG; .byte  \flag
    .org 9b + REC_SIZE
    .endm

    .text
    .globl _start
_start:
    la    s0, recs
    li    s1, 2
    li    a0, 0
1:  lbu   t0, REC_KIND(s0)     # uint8_t  -> lbu
    lhu   t1, REC_PORT(s0)     # uint16_t -> lhu
    lwu   t2, REC_ID(s0)       # uint32_t -> lwu (lw would sign-extend)
    ld    t3, REC_VAL(s0)
    lbu   t4, REC_FLAG(s0)
    add   a0, a0, t0; add a0, a0, t1; add a0, a0, t2
    add   a0, a0, t3; add a0, a0, t4
    or    t5, t0, t1; or t5, t5, t2
    srli  t5, t5, 32               # 0 only if all three loads zero-extended
    add   a0, a0, t5
    addi  s0, s0, REC_SIZE         # next element
    addi  s1, s1, -1
    bnez  s1, 1b
    li    a7, 93
    ecall

    .data
recs:
    rec 1, 300, 5, 7, 2
    rec 0xF0, 0xFFF0, 0x80000009, 20, 3
```

`.option norelax` matters: without it ld relaxes `la s0, recs` to `addi s0,gp,off` against an uninitialised `gp` (section 9). Without `.equ`: `.struct 0` / `field1:` / `.struct field1 + 2` / ... switches to the absolute section and defines each label as its offset [S55] [E: `li a0, r_val` after such labels exited 8]; switch back with `.text`/`.data`. Passing a struct to a function: section 2 (<= 16 bytes in registers, larger by reference).

## 17. Rarely needed

ELF attribute tags and merge rules:

| Tag | # | Meaning | Merge |
|-----|---|---------|-------|
| `Tag_RISCV_stack_align` | 4 | stack alignment bytes; default 16 (RV32E: 4) | mismatch is an error |
| `Tag_RISCV_arch` | 5 | `-march` normalised with explicit versions | superset |
| `Tag_RISCV_unaligned_access` | 6 | 0 none, 1 may | OR |
| `Tag_RISCV_priv_spec{,_minor,_revision}` | 8/10/12 | deprecated | mismatch error |
| `Tag_RISCV_atomic_abi` | 14 | 0 unknown, 1 A6C, 2 A6S, 3 A7 | A6C+A7 incompatible (UNKNOWN merges with any) |
| `Tag_RISCV_x3_reg_usage` | 16 | 0 fixed/unknown, 1 gp-relax, 2 shadow-stack ptr, 3 temp | 0 merges with 1 or 2; others must match |

[S29]. Observed merges with ld 2.42 [E]: `arch` -> superset (rv64i + rv64imac objects gave `rv64i2p0_m2p0_a2p0_c2p0_zmmul1p0`), `unaligned_access` 0+1 -> 1, `stack_align` 8+16 -> link error (`output use 8-byte stack aligned`).

ld segfault on tags 14 and 16: **`ld` 2.42 segfaulted (exit 139) when linking two objects of which either carried tag 14 (`.attribute 14, N`) or 16** (`readelf -A` prints `Tag_unknown_16`) in every combination tried [E]; a single such object links. The atomic_abi and x3_reg_usage merge rows above are therefore psABI text only here; do not hand-write those tags unless you need them.
