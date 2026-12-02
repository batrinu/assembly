# RV64 unprivileged ISA: assembly reference

Scope: RV64I, M, A, F, D, C, Zicsr, Zifencei, Zicond, Zba/Zbb/Zbs for Linux LP64D. Not covered: V (`vector-and-performance.md`), privileged (`privileged-and-bare-metal.md`), RV32-only items.
Markers: `[S<n>]` = sourced, verbatim quote in `sources/isa.sources.md`. `[E]` = proven with GNU as/ld/objdump 2.42 and qemu-riscv64 8.2.2 `-cpu max` (the command or the adjacent `asm` block is the proof). `unverified` = no source, do not rely on it. Spec text: `riscv-isa-manual/src/unpriv/*.adoc`, rendered at docs.riscv.org/reference/isa/ (latest = v20260120 when written) [S29]; Zba/Zbb/Zbs semantics: `riscv/riscv-bitmanip` [S19].

## Contents
1 Model (registers, extensions, -march, length) | 2 Formats and immediates | 3 RV64I (list, *W rules, pseudos, constants, reach, memory, syscalls) | 4 No flags: overflow/carry | 5 M | 6 A (6.1 memory ordering, fences) | 7 F/D | 8 C | 9 Zicsr/Zifencei | 10 Zicond | 11 Zba/Zbb/Zbs | 12 From flags-based ISAs | 13 Pitfalls | 14 Further reading

## 1. Programmer's model
### 1.1 Integer registers (XLEN=64)
```text
x0=zero x1=ra x2=sp x3=gp x4=tp x5-x7=t0-t2 x8=s0/fp x9=s1 x10-x17=a0-a7 x18-x27=s2-s11 x28-x31=t3-t6
```
[S21]. Roles, caller/callee-saved, `sp` alignment, the `gp`/`tp` rule: `abi-calling-convention.md` "1. Registers and who saves what".
- `x0` reads 0, writes are ignored; a load with rd=x0 still faults and has side effects. [S1][S20] `pc` is separate; `auipc rd,0` reads it. [S1][S20][E] `x5` is the alternate link register. [S1]
- Compressed 3-bit register fields reach only x8-x15 = s0 s1 a0-a5. [S10]

### 1.2 FP registers
FP: `f0-f31`, FLEN=32 (F) or 64 (D) [S8][S9]; ft0-7=f0-7, fs0-1=f8-9, fa0-7=f10-17, fs2-11=f18-27, ft8-11=f28-31 [S21]; which are preserved: `abi-calling-convention.md` "1. Registers and who saves what". NaN boxing: 7.3.

### 1.3 Extensions and -march
G = IMAFD + Zicsr + Zifencei [S22]; A = Zalrsc + Zaamo [S5]; M implies Zmmul (mul*, no div) [S30]; F needs Zicsr, D needs F [S8][S9]; C needs Zca (+Zcd if D) [S11]; B = Zba + Zbb + Zbs [S15].
Manual versions (v20260120): RV64I 2.1, Zicsr 2.0, M 2.0, A 2.1, F/D 2.2, C 2.0, B 1.0.0, Zicond 1.0.0. [S29]
GNU as: `-march=` takes an ISA string or profile. [S25] Name Zba/Zbb/Zbs separately: as 2.42 rejects `-march=rv64gcb` ("cannot find default versions of the ISA extension `b'") [E]. Linux ISA-string ordering: [S26].
as 2.42 assembles `csrr` and `fence.i` even for `-march=rv64i` but rejects `mul` ("extension `m' or `zmmul' required") [E] (default `-misa-spec=2.2`; `assembler-gas-llvm.md` section 9); do not rely on it, the spec puts them in Zicsr/Zifencei. [S22]

### 1.4 Instruction length and alignment
- 32-bit instructions have low two bits `11`, 16-bit ones `00`/`01`/`10`; parcels are 16-bit little-endian regardless of data endianness. [S3] IALIGN is 32 in base, 16 with C. [S3] An all-zero 16-bit parcel is permanently illegal. [S10]
- A taken branch/jump to a misaligned target raises instruction-address-misaligned, reported on the branch/jump; not-taken branches never raise it. [S1] With Zca no instruction can raise it. [S10]
- `qemu-riscv64-static -cpu rv64,c=false` on a `j` to a 2-byte-aligned, not 4-byte-aligned target prints `qemu: unhandled CPU exception 0 - aborting` (pc = the jump); `-cpu rv64,c=true` runs the same binary. [E]

## 2. Formats and immediates
Immediates are always sign-extended from inst[31]; rs1/rs2/rd sit at the same bit positions in every format. [S1]
| fmt | immediate <- instruction bits | range | users |
|---|---|---|---|
| I | imm[11:0] <- inst[31:20] | -2048..2047 | addi slti[u] xori ori andi addiw, loads, jalr |
| S | imm[11:5] <- inst[31:25], imm[4:0] <- inst[11:7] | -2048..2047 | sb sh sw sd fsw fsd |
| B | imm[12\|10:5] <- inst[31:25], imm[4:1\|11] <- inst[11:7], imm[0]=0 | -4096..+4094, even | beq bne blt bge bltu bgeu |
| U | imm[31:12] <- inst[31:12]; low 12 bits 0; sign-extended to 64 | lui operand 0..0xfffff | lui auipc |
| J | imm[20\|10:1\|11\|19:12] <- inst[31:12], imm[0]=0 | -1048576..+1048574, even | jal |
Layouts [S24]; branch +-4 KiB, jal +-1 MiB [S1]; asm limits [-2048, 2047] and `lui` [0x0, 0xfffff] [S20]. Exact B/J endpoints derived from 13/21-bit signed fields, boundary-tested in 3.4 [E].
- Shift amounts: 6 bits on RV64 (0..63) for `slli/srli/srai`; `slliw/srliw/sraiw` 5 bits, imm[5]!=0 reserved. [S2] Register shifts use rs2[5:0]; `sllw/srlw/sraw` rs2[4:0]. [S2]
- `lui`+`addi`/load/store or `auipc`+`jalr` reach [-2^31-2^11, 2^31-2^11-1]. [S2] `c.lui` accepts [0x1,0x1f] and [0xfffe0,0xfffff]. [S20]
- `as` accepts the unsigned alias of a negative 12-bit immediate (`0xfffffffffffff800` = -2048). [S20][E]
- as 2.42 errors [E] (decoder: `assembler-gas-llvm.md` "10. Error messages decoder"): `addi a0,a0,2048`, `sw a0,2048(sp)`, `andi a0,a0,0xfff` (not -1) -> `illegal operands`; `slli a0,a0,64`, `slliw a0,a0,32` -> `improper shift amount (N)`, N = the given amount (64, 32); `lui` out of range -> `lui expression not in range 0..1048575`.

## 3. RV64I
### 3.1 Instruction list
- reg-imm `addi slti sltiu xori ori andi slli srli srai`, RV64-only `addiw slliw srliw sraiw`; reg-reg `add sub sll slt sltu xor srl sra or and`, RV64-only `addw subw sllw srlw sraw`. [S2]
- `lui` rd = sext32(imm20<<12); `auipc` rd = pc + sext32(imm20<<12). [S2] `jal rd,off` / `jalr rd,off(rs1)` write the address of the next instruction (pc+4) to rd. [S1]
- Branches `beq bne blt bge bltu bgeu`; `bgt ble bgtu bleu` are operand swaps of those. [S1]
- Loads `lb lh lw ld` sign-extend, `lbu lhu lwu` zero-extend; stores `sb sh sw sd` store the low bits of rs2. [S2]
- `ecall` is a service request to the execution environment, `ebreak` to a debugger [S1]; `fence`, `fence.tso` (6.1); `pause` is Zihintpause, `fence.i` is Zifencei (9.2). [S31]
- Integer arithmetic never traps; overflow wraps to the low XLEN bits. [S1] `nop` = `addi x0,x0,0`; no delay slots. [S1] `slti/sltiu`: immediate is sign-extended to XLEN first, then compared signed/unsigned. [S1]
- `jalr` target = (rs1 + sext(imm12)) with bit 0 cleared; imm is not scaled by 2. [S1]
- Return-address-stack hints are implicit: `jal` pushes only if rd is x1/x5; `jalr`: pop if only rs1 is x1/x5, push if only rd is, pop-then-push if both and rd!=rs1, push if both and rd==rs1. [S1]
- Encodings via objdump [E]: `fence`=`fence iorw,iorw` 0x0ff0000f, `fence.i` 0x0000100f, `pause` 0x0100000f (a `fence` with pred=W, succ=0 [S31]). HINTs change no architectural state; most are base instructions with rd=x0, the rest are `fence`s with a null set. [S1]

### 3.2 *W instructions and sign extension
Rule: `*w` instructions ignore the upper 32 bits of their inputs and produce a 32-bit signed value sign-extended to 64 bits. [S2]
| producer | 64-bit result |
|---|---|
| addw addiw subw sllw slliw srlw srliw sraw sraiw mulw | sext(low32 of result) [S2][S4] |
| divw divuw remw remuw | sext(low32), also on divide by zero [S4][E] |
| lui | sext32(imm<<12): `lui a0,0x80000` = 0xffffffff80000000 [S2][E] |
| lw, lr.w, amo*.w | sign-extended; `lwu` zero-extends [S2][S7][S6] |
| fmv.x.w, fcvt.w[u].s/d | sign-extended 32-bit result [S8][S9] |
| add sub sll srl sra slli srli srai (64-bit forms) | full 64-bit result, no re-canonicalising; and/or/xor preserve sign-extension [S2] |
- ABI: 32-bit scalars, even `unsigned`, are passed/returned sign-extended. [S2][S21] So u32<->i32 and i32->i64 are no-ops, and `sltu`/`bltu` order u32 correctly when both operands are sign-extended [S2], and also when both are zero-extended (0x7fffffff < 0x80000000 and 0xffffffff > 0x7fffffff come out right) [E]; a mixed pair (one sign-extended, one zero-extended) compares wrong [E] (`sltu` of 0xffffffff80000000 against 0xffffffff gives 0, the u32 answer is 1). u32->u64/i64 (value-preserving) is not a no-op: it needs `zext.w`, since 0x80000000 lives as 0xffffffff80000000. [S2][E]
- `sext.w rd,rs` = `addiw rd,rs,0`; `zext.w` = `add.uw rd,rs,x0` (Zba) else `slli`+`srli` by 32. [S2][S20]
```asm
# check: run exit=0
.macro chk n,r,v,i:vararg; \i; li t6,\v; beq \r,t6,9f; li a0,\n; j exit; 9:; .endm
.global _start
_start:
    li a1, 0x7fffffff
    chk 1, a2, 0xffffffff80000000, addiw a2, a1, 1   # wraps, sign-extended
    chk 2, a3, 0x80000000, addi a3, a1, 1            # 64-bit add does not wrap
    chk 3, a4, 0xffffffff80000000, lui a4, 0x80000
    li t0, 0x80000000
    chk 4, t1, 1, srliw t1, t0, 31                   # reads low 32 bits only
    chk 5, t1, -1, sraiw t1, t0, 31
    li t0, 33
    chk 6, t2, -2, sllw t2, a1, t0                   # amount = rs2[4:0] = 1
    chk 7, t3, 0xfffffffe00000000, sll t3, a1, t0    # amount = rs2[5:0] = 33
    li t0, 0x100000001
    chk 8, t1, 2, addw t1, t0, t0                    # upper halves ignored
    chk 9, t1, 0x80000000, lwu t1, val
    chk 10, t1, 0xffffffff80000000, lw t1, val
    li a0, 0
exit: li a7, 93
    ecall
.data
val: .word 0x80000000
```
### 3.3 Pseudoinstructions
Table and expansions (`nop mv not neg sext.w seqz beqz j jr ret call tail la lla li csrr csrw fence` ...): `assembler-gas-llvm.md` "2. Pseudo-instruction table". ISA-side fact: `pause` is the `fence` encoding with pred=W, succ=0; the asm manual writes `fence w,0` [S20], but as 2.42 rejects that spelling and `pause` needs `_zihintpause` [S31][E].

### 3.4 Branch and jump reach
| instruction | reach |
|---|---|
| conditional branch | +-4 KiB [S1] |
| `jal` | +-1 MiB [S1] |
| `auipc`+`jalr` (`call`, `tail`) | [-2^31-2^11, 2^31-2^11-1] [S2][S20] |
| `c.j` / `c.beqz`,`c.bnez` | +-2 KiB / +-256 B [S10] |
- Unconditional jumps: use `jal x0` (`j`), never an always-true branch (wider reach, no predictor pollution). [S1]
- A conditional branch the assembler cannot prove in range is rewritten as inverted branch over an unconditional jump (8 bytes): out of range in the same section, and also a branch to an undefined symbol or to a symbol in another section (`beq a0,a1,ext` -> `bne a0,a1,.+8 ; jal zero,ext` with `R_RISCV_JAL`). [S20][E] A `global` symbol in the same section stays a single `beq` with `R_RISCV_BRANCH` [E]. Linker relaxation of address sequences is on by default. [S25]
- An out-of-range `jal`/`j` is NOT diagnosed by `as` (offset wraps, `R_RISCV_JAL` emitted); `ld` rejects it: `relocation truncated to fit: R_RISCV_JAL against `fwd'`. [E]
- Boundaries, `beq` at 0 with `.skip N` (norvc) before the target [E]: forward N=4090 -> single `beq` (+4094, max), N=4092 -> `bne ...,8 ; j` (+4096 rewritten); backward: -4096 single, -4098 rewritten; `jal` N=1048570 -> +1048574 ok, N=1048572 -> wrapped offset.

### 3.5 Constants and addresses
`li` expands to at most 8 instructions for a 64-bit constant (GNU 2.42); sequences, sizes and LLVM differences: `assembler-gas-llvm.md` "3. `li` expansions". `lui` sign-extends, so `0x7fffffff` is `lui 0x80000` + `addiw -1`; `%hi` is rounded up when `%lo` is negative. [S2][S20][E]
64-bit constants, three ways, proven equal below [E]: (1) `li`, up to 8 instructions, no memory; (2) literal pool: `.dword` in `.rodata` + `ld rd,sym` (2 instructions + 8 bytes; best for many wide constants); (3) halves: `li hi32; slli 32; li lo32; add`. If `lo32` is held sign-extended (it came from `lw`/`*w`, or was written as a negative constant like `0xffffffff9abcdef0`), zero-extend it first (`zext.w`, Zba) or the sum is off by 2^32; [E]
```asm
# check: run exit=0
.option norelax
.global _start
_start:
    li a0, 0x123456789abcdef0
    ld a1, k64                      # literal pool
    sub a1, a1, a0
    li a2, 0x12345678
    slli a2, a2, 32
    li a3, 0xffffffff9abcdef0       # sign-extended low word
    zext.w a3, a3                   # Zba: add.uw a3,a3,zero
    add a2, a2, a3
    sub a2, a2, a0
    or a0, a1, a2                   # 0 iff all matched
    snez a0, a0                     # exit status is only 8 bits: fold all 64
    li a7, 93
    ecall
.section .rodata
.balign 8
k64: .dword 0x123456789abcdef0
```
Addresses: prefer `la`/`lla`, `call`, `tail` [S20]; `%hi/%lo` (lui, absolute), `%pcrel_hi/%pcrel_lo` (auipc), `%got_pcrel_hi`; `%pcrel_lo` names the label on the `auipc`, not the symbol. [S20] Runnable examples and relocation operators: `assembler-gas-llvm.md` "4. Addresses, PIC, calls", "7. Relocation operators".

### 3.6 Loads and stores
- Effective address = rs1 + sext(imm12). [S1] Naturally aligned accesses never raise address-misaligned; otherwise behaviour is EEI-defined and may be non-atomic. [S1] Linux: misaligned scalar accesses work in userspace but may be slow. [S26] LR/SC and AMOs still need natural alignment (6). [S7][S6]
- Global-symbol forms `ld rd,sym`, `sd rs,sym,tmp` expand to `auipc`+access. [S20]

### 3.7 System calls and a skeleton
`ecall`: the EEI defines the parameter registers. [S1] Linux RV64: number in `a7`, args `a0..a5`, result in `a0` only; the kernel restores a1-a7 (unverified in this file; see `linux-userspace.md` "1. Syscall ABI"); `syscall(2)` also lists `a1` as a second return register [S32], so do not keep live data in `a1` across a call you have not checked. `exit`=93, `write`=64. [S32]
Runnable hello world: `linux-userspace.md` "4.1 Hello world"; frames and saved registers: `abi-calling-convention.md` "5. Stack, frames, frame pointer, red zone".

## 4. No flags: overflow, carry, multiword
No flags register, no carry, no overflow bit: branches compare registers, `slt*` write 0/1. [S1] The base has no overflow-check support; the first four rows and the bounds-check row are the spec's [S1], the rest are [E]:
| need | sequence |
|---|---|
| u64 add overflow | `add t0,t1,t2` ; `bltu t0,t1,ovf` |
| i64 add, imm sign known | imm > 0: `addi t0,t1,+imm` ; `blt t0,t1,ovf`. imm < 0: `addi t0,t1,imm` ; `blt t1,t0,ovf` (t1=INT64_MIN, imm=-1: taken; `blt t0,t1` misses it) [E] |
| i64 add, general | `add t0,t1,t2` ; `slti t3,t2,0` ; `slt t4,t0,t1` ; `bne t3,t4,ovf` |
| i32 add on RV64 | for sign-extended operands, compare `add` and `addw` results; they differ iff 32-bit overflow |
| signed index in bounds | one `bltu idx,bound,ok`: any negative index compares greater than any non-negative bound [S1] |
| carry out of add / borrow out of sub | `sltu c,sum,a` / `sltu b,a,b` taken before the `sub` [E] |
| u64 mul overflow | `mulhu hi,a,b` != 0 [E]; pair `mulh*` then `mul`, same operand order, rdh != rs1,rs2 [S4] |
```asm
# check: run exit=0
.macro chk n,r,v,i:vararg; \i; li t6,\v; beq \r,t6,9f; li a0,\n; j exit; 9:; .endm
.global _start
_start:
    li t1, -1                       # u64 add overflow
    li t2, 1
    add t0, t1, t2
    chk 1, t3, 1, sltu t3, t0, t1
    li t1, 0x7fffffffffffffff       # general i64 add overflow
    add t0, t1, t2
    slti t3, t2, 0
    slt t4, t0, t1
    chk 2, t3, 1, xor t3, t3, t4
    li t1, 0x7fffffff               # i32 overflow: add != addw
    add t0, t1, t2
    addw t3, t1, t2
    xor t3, t0, t3
    chk 3, t3, 1, snez t3, t3
    li a0, -1                       # 128-bit add (a1:a0)+(a3:a2); sub borrow
    li a1, 5
    li a2, 1
    li a3, 7
    add t0, a0, a2
    sltu t1, t0, a0                 # carry
    add t2, a1, a3
    add t2, t2, t1
    chk 4, t0, 0
    chk 5, t2, 13
    li a0, 0
    chk 6, t1, 1, sltu t1, a0, a2   # borrow, taken before the sub
    li t1, 0x100000000              # u64 mul overflow
    chk 7, t3, 1, mulhu t3, t1, t1
    li a0, 0
exit: li a7, 93
    ecall
```
## 5. M extension (and Zmmul)
`mul` = low XLEN bits of rs1*rs2; `mulh`/`mulhu`/`mulhsu` = high XLEN bits (signed*signed, unsigned*unsigned, signed rs1 * unsigned rs2); `mulw` = sext32(low 32 bits); `div divu rem remu` round toward zero, `rem` takes the dividend's sign; `divw divuw remw remuw` work on the low 32 bits and always sign-extend the result to 64, also on divide by zero (spec says so for `remw/remuw`; `divuw` shown below [E]). [S4] Zmmul = the `mul*` subset only (`mulw` on RV64). [S30]
| condition (L = op width) | dividend | divisor | divu/divuw | remu/remuw | div/divw | rem/remw |
|---|---|---|---|---|---|---|
| divide by zero | x | 0 | 2^L-1 | x | -1 | x |
| signed overflow | -2^(L-1) | -1 | n/a | n/a | -2^(L-1) | 0 |
[S4]. No trap on either; add a branch if the language needs one. `divuw` by zero = -1 (2^32-1 sign-extended); `remuw` by zero = dividend's low word sign-extended. [S4][E] Fusion pairs: `div rdq,..` then `rem rdr,..` (rdq != rs1,rs2); `mulh rdh,rs1,rs2` then `mul rdl,rs1,rs2`. [S4]
```asm
# check: run exit=0
.macro chk n,r,v,i:vararg; \i; li t6,\v; beq \r,t6,9f; li a0,\n; j exit; 9:; .endm
.global _start
_start:
    li t1, 1234
    li t2, 0
    chk 1, t3, -1, div t3, t1, t2
    chk 2, t3, 1234, rem t3, t1, t2
    li t1, 0x8000000000000000
    li t2, -1
    chk 3, t3, 0x8000000000000000, div t3, t1, t2   # overflow: quotient = dividend
    chk 4, t3, 0, rem t3, t1, t2
    li t1, 0x1ffffffff              # low word 0xffffffff
    li t2, 0
    chk 5, t3, -1, divuw t3, t1, t2
    li t1, 0x80000001
    chk 6, t3, 0xffffffff80000001, remuw t3, t1, t2
    li a0, 0
exit: li a7, 93
    ecall
```
## 6. A extension (Zaamo + Zalrsc)
Syntax [E]: `lr.w|d[.aq][.rl] rd,(rs1)`; `sc.w|d[.aq][.rl] rd,rs2,(rs1)`; `amo<op>.w|d[.aq][.rl] rd,rs2,(rs1)`, op = swap add and or xor max maxu min minu. [S6]
- AMO: atomically loads the old value into rd, applies op with rs2, stores back. 32-bit AMOs sign-extend rd and ignore rs2's upper half; `.d` is RV64-only. [S6] `rd=x0` discards the old value. [S6]
- AMO and LR/SC addresses must be naturally aligned (else address-misaligned or access-fault); a misaligned-atomicity-granule PMA can relax this for AMOs. [S6][S7]
- `aq`: no later access is observed before the AMO; `rl`: earlier accesses are observed before it; both = sequentially consistent. [S6]
- `lr` registers a reservation set covering the addressed bytes. `sc` succeeds only if the reservation is valid and covers the written bytes: success writes 0 to rd, failure a non-zero value (portable code: only assume non-zero; 1 = unspecified). [S7]
- Any `sc` invalidates the hart's reservation; an `sc` pairs only with the most recent `lr` and must fail if another `sc` intervened: a second `sc` without a new `lr` fails. [S7][E] `lr.w`/`sc.w` sign-extend; `.d` forms are RV64-only. [S7]
- Do not set `rl` on `lr` without `aq`, or `aq` on `sc` without `rl`: no stronger, maybe slower. [S7] Acquire: `lr.aq`; release: `sc.rl`. [S7]
- Eventual success is guaranteed only for constrained LR/SC loops: at most 16 instructions, sequential in memory; between `lr` and `sc` only base-I instructions (or their compressed forms), no loads, stores, backward jumps, taken backward branches, `jalr`, `fence`, `system`; retry code may branch backward to repeat under the same restrictions; `sc` to the same address and size as the latest `lr`; the address lies in a memory region with the LR/SC eventuality property. Unconstrained sequences may never succeed on some implementations (portable code needs a fallback); `sc` may fail spuriously. [S7]
```asm
# check: run exit=0
.option norelax
.macro chk n,r,v,i:vararg; \i; li t6,\v; beq \r,t6,9f; li a0,\n; j exit; 9:; .endm
.global _start
_start:
    la s0, word
    la s1, dword
    li t0, 1
    chk 1, a1, 0xffffffff80000000, amoadd.w a1, t0, (s0)   # rd = OLD value, sign-extended
    li t0, -1
    amomaxu.d x0, t0, (s1)          # rd=x0; unsigned max: -1 wins
    chk 2, a5, -1, ld a5, 0(s1)
    lr.w t1, (s0)
    chk 3, t2, 0, sc.w t2, t1, (s0) # success writes 0
    sc.w t3, t1, (s0)               # reservation gone: must fail
    chk 4, t3, 1, snez t3, t3
    la a0, var                      # CAS 5 -> 9
    li a1, 5
    li a2, 9
    call cas32
    chk 5, a0, 0                    # swapped
    la a0, var                      # stale expected value
    li a1, 5
    li a2, 1
    call cas32
    chk 6, a0, 1                    # mismatch reported
    chk 7, t0, 9, lw t0, var        # failed CAS left the value alone
    li a0, 0
exit: li a7, 93
    ecall
cas32:                              # int cas32(int *a0, int expected a1, int desired a2): 0 = swapped
1:  lr.w.aq t0, (a0)
    bne t0, a1, 2f                  # a1 is ABI-sign-extended, like lr.w's result
    sc.w.rl t1, a2, (a0)
    bnez t1, 1b
    li a0, 0
    ret
2:  li a0, 1
    ret
.data
word:  .word 0x80000000
var:   .word 5
.balign 8
dword: .dword 100
```
### 6.1 Memory ordering: fence and the C/C++ mapping
`fence pred,succ` with sets of `i o r w` (device input/output, memory reads/writes): informally, no other hart or device observes a successor-set operation before a predecessor-set operation. [S36] `fence.tso` (= `fence rw,rw` with fm=1000) orders loads before everything after and stores before later stores, leaving a non-AMO store before a non-AMO load unordered; implementing it as `fence rw,rw` is correct. [S36] Without Zalasr, plain `l*`/`s*` carry no `aq`/`rl`, so load-acquire and store-release are built from fences. [S34][S35]
ISA manual "Code Porting and Mapping Guidelines" (RVWMO column) plus the trailing fence the psABI requires on `seq_cst` stores [S34][S35]:
| C/C++ | RISC-V (`l*`/`s*` = `l{b\|h\|w\|d}`/`s{b\|h\|w\|d}`) |
|---|---|
| `atomic_load` relaxed | `l*` |
| `atomic_load` acquire | `l*; fence r,rw` |
| `atomic_load` seq_cst | `fence rw,rw; l*; fence r,rw` |
| `atomic_store` relaxed | `s*` |
| `atomic_store` release | `fence rw,w; s*` |
| `atomic_store` seq_cst | manual: `fence rw,w; s*`; psABI: `fence rw,w; s*; fence rw,rw` (or `amoswap.{w\|d}.rl`) |
| `atomic_thread_fence` acquire / release / acq_rel / seq_cst | `fence r,rw` / `fence rw,w` / `fence.tso` / `fence rw,rw` |
| `atomic_<op>` relaxed / acquire / release / acq_rel / seq_cst | `amo<op>.{w\|d}` / `.aq` / `.rl` / `.aqrl` / `.aqrl` |
| `atomic_<op>` via LR/SC (same five orders) | `loop: lr; <op>; sc; bnez loop`, `lr`/`sc` = plain/plain, `.aq`/plain, plain/`.rl`, `.aq`/`.rl`, `.aqrl`/`.rl` |
- Why the extra fence: the manual says a seq_cst store followed by a (future) native-acquire seq_cst load "can be reordered unless" the mapping of stores is "strengthened by either adding a second fence or mapping the store to `amoswap.rl` instead" [S34]; the psABI says the manual's mapping may be used "except that `atomic_store(memory_order_seq_cst)` must have an extra trailing fence" [S35].
- Use AMOs where an operation has one, LR/SC for the rest (compare-exchange); a 16-bit `fetch_add` uses a 32-bit LR/SC on the containing word; atomics imply no ordering for I/O (add `fence` with `i`/`o` bits); float atomic loads/stores use the integer sequences. [S35]
- Linux kernel macros, same chapter (the manual calls them subject to change as the Linux memory model evolves) [S34]: `smp_mb()` `fence rw,rw`; `smp_rmb()` `fence r,r`; `smp_wmb()` `fence w,w`; `smp_load_acquire()` `l*; fence r,rw`; `smp_store_release()` `fence.tso; s*`.
- Ztso makes acquire/release free: acquire load = `l*`, release store = `s*`, seq_cst store = `s*; fence rw,rw`, seq_cst load = `fence rw,rw; l*`, acquire/release/acq_rel thread fences = `nop`. [S35]
- Fence and `amoadd.w.aqrl` encodings are [E]: the exit status below depends on the five encodings (checked on the instructions of the flow itself) and on the AMO's returned old value.
```asm
# check: run exit=0
.option norelax
.option norvc
.macro enc n,lbl,w; lwu t0,\lbl; li t1,\w; beq t0,t1,9f; li a0,\n; j exit; 9:; .endm
.global _start
_start:
    enc 1, f_acq, 0x0230000f        # fence r,rw
    enc 2, f_rel, 0x0310000f        # fence rw,w
    enc 3, f_tso, 0x8330000f        # fence.tso (fm=1000)
    enc 4, f_sc, 0x0330000f         # fence rw,rw
    enc 5, f_amo, 0x07d42f2f        # amoadd.w.aqrl t5,t4,(s0): aq=rl=1
    la s0, flag
    la s1, data
    li t0, 42
    sd t0, 0(s1)                    # payload
f_rel: fence rw,w                   # release store of flag
    li t0, 1
    sw t0, 0(s0)
f_sc: fence rw,rw                   # psABI seq_cst store: trailing fence
    lw t2, 0(s0)                    # acquire load of flag
f_acq: fence r,rw
    ld t3, 0(s1)
    li t4, 1
f_amo: amoadd.w.aqrl t5, t4, (s0)   # seq_cst fetch_add: rd = old (1)
    lw t6, 0(s0)                    # 2
    add a0, t2, t3                  # 1 + 42
    add a0, a0, t5                  # + 1
    add a0, a0, t6                  # + 2
    addi a0, a0, -46
exit: li a7, 93
    ecall
f_tso: fence.tso
.data
.balign 8
data: .dword 0
flag: .word 0
```
## 7. F and D
- F adds f0-f31 and `fcsr`, needs Zicsr; D widens to 64 bits, needs F. [S8][S9] `flw fsw fld fsd`: base + 12-bit signed byte offset, bits moved unmodified (NaN payloads kept). [S8][S9]
- `fadd fsub fmul fdiv fsqrt fmin fmax` (`.s`/`.d`); fused `fmadd` (rs1*rs2+rs3), `fmsub` (-rs3), `fnmsub` = -(rs1*rs2)+rs3, `fnmadd` = -(rs1*rs2)-rs3. [S8]
- `fmin/fmax`: -0.0 < +0.0; one NaN operand returns the other; two NaNs return the canonical NaN; signaling NaN input sets NV. [S8] `fsgnj/fsgnjn/fsgnjx rx,ry,ry` = `fmv/fneg/fabs`; they never set flags or canonicalise NaN. [S8]
- `feq flt fle` write 0/1 to an x-register, 0 if either input is NaN; `flt/fle` signal NV on any NaN, `feq` only on signaling NaN. [S8]
- `fclass` one-hot mask: bit0 -inf, 1 neg normal, 2 neg subnormal, 3 -0, 4 +0, 5 pos subnormal, 6 pos normal, 7 +inf, 8 signaling NaN, 9 quiet NaN. [S8]
### 7.1 fcsr, rounding, flags
`fcsr` bits 7:5 = `frm`, 4:0 = `fflags`; bits 31:8 reserved (preserve). [S8] CSRs `frm`, `fflags`; pseudos `frcsr fscsr frrm fsrm frflags fsflags`. [S8]
rm: 000 rne (nearest, ties to even), 001 rtz (toward zero), 010 rdn (toward -inf), 011 rup (toward +inf), 100 rmm (nearest, ties to max magnitude), 101/110 reserved, 111 dyn (in an `rm` field: use `frm`; reserved as a `frm` value). [S8] Assembler: optional last operand, lowercase (`fcvt.w.s a0,fa0,rtz`); omitted = `dyn` [S20] for instructions that round; for widening conversions that never round (`fcvt.d.s`, `fcvt.d.w`, `fcvt.d.wu`) as 2.42 encodes rm=000 (RNE), as the spec recommends [S8] (objdump: `fcvt.d.w fa0,a0` = 0xd2050553, rm=0; `fcvt.s.w fa0,a0` = 0xd0057553, rm=7) [E].
Flags accrue until software clears them; the base ISA never traps on them. [S8] NV=0x10, DZ=0x08, OF=0x04, UF=0x02, NX=0x01 (fflags bit 4 down to bit 0) [S8]; NV and DZ also [E]. Divide-by-zero sets DZ, invalid sets NV [S8]; x/0 returns a correctly signed infinity (1.0/0.0 = 0x7ff0000000000000, -1.0/0.0 = 0xfff0000000000000, fflags = 0x08 both times) [E]; invalid returns the canonical NaN [S8]. Canonical NaN: 0x7fc00000 (S), 0x7ff8000000000000 (D); payloads are not propagated. [S8][S9]
### 7.2 Conversions and moves (RV64)
| instruction | notes |
|---|---|
| `fcvt.w[u].s/d` / `fcvt.l[u].s/d` | to int32/uint32 (result sign-extended to 64) / to int64/uint64 (RV64-only) [S8][S9] |
| `fcvt.s.w[u]/l[u]`, `fcvt.d.w[u]/l[u]` | int to float, rounds per rm; `fcvt.d.w[u]` exact [S8][S9] |
| `fcvt.s.d` / `fcvt.d.s` | rounds per rm / never rounds [S9] |
| `fmv.x.w` / `fmv.w.x`, `fmv.x.d` / `fmv.d.x` | raw bits; `fmv.x.w` sign-extends bit 31 into rd[63:32] [S8]; `.d` forms RV64 only [S9] |
All float<->int conversions round per rm; `fcvt.s.w fd,x0` = +0.0, no flag. [S8] Out-of-range/NaN saturate and set NV [S8]:
| | fcvt.w | fcvt.wu | fcvt.l | fcvt.lu |
|---|---|---|---|---|
| min / max valid | -2^31 / 2^31-1 | 0 / 2^32-1 | -2^63 / 2^63-1 | 0 / 2^64-1 |
| negative overflow, -inf | min | 0 | min | 0 |
| positive overflow, +inf, NaN | max | max | max | max |
C-style truncation needs `rtz`: with no operand the assembler uses `dyn`, i.e. whatever `frm` holds (0 = RNE at start under qemu-user, block below). [S8][S20][E]
### 7.3 NaN boxing (F+D)
A narrower n-bit value lives in the low n bits of an FLEN-bit register with the upper bits all ones; narrow loads/moves into f-regs box automatically, narrow transfers out read the low n bits. [S9] Any other narrow operation whose input is not properly boxed treats it as the canonical NaN, so `fmv.d.x` of a double pattern then `fadd.s` yields NaN; use `fcvt.s.d`. [S9][E]
```asm
# check: run exit=0
.option norelax
.macro chk n,r,v,i:vararg; \i; li t6,\v; beq \r,t6,9f; li a0,\n; j exit; 9:; .endm
.global _start
_start:
    la s0, data
    flw fa0, 0(s0)                  # 1.0f, boxed on load
    chk 1, a1, 0xffffffff3f800000, fmv.x.d a1, fa0
    li t0, 0x3ff0000000000000       # double 1.0: not a boxed single
    fmv.d.x fa2, t0
    fadd.s fa3, fa2, fa2
    chk 2, a3, 0x7fc00000, fmv.x.w a3, fa3           # canonical NaN
    fsflags zero
    fsub.d fa4, fa2, fa2
    fdiv.d fa5, fa4, fa4            # 0/0: canonical NaN, NV
    chk 3, a4, 0x7ff8000000000000, fmv.x.d a4, fa5
    chk 4, a5, 0x10, frflags a5
    fsflags zero
    fmv.d.x fa6, zero
    fdiv.d fa7, fa2, fa6            # 1/0: no trap, DZ, +inf
    chk 5, a5, 0x8, frflags a5
    li t0, 0x40200000               # 2.5f
    fmv.w.x ft0, t0
    li t0, 3
    chk 6, t1, 0, fsrm t1, t0       # frm = RUP, t1 = old frm
    chk 7, a0, 3, fcvt.w.s a0, ft0  # rm omitted = dyn (RUP)
    fsrm zero, zero
    li t0, 0x4f000000               # 2^31 as float
    fmv.w.x ft1, t0
    chk 8, a0, 0x7fffffff, fcvt.w.s a0, ft1, rtz     # saturates
    chk 9, a0, 0xffffffff80000000, fcvt.wu.s a0, ft1, rtz   # fits u32, sign-extended
    li t0, 0x7fc00000               # NaN
    fmv.w.x ft3, t0
    chk 10, a0, 0x7fffffffffffffff, fcvt.l.s a0, ft3, rtz
    li a0, 0
exit: li a7, 93
    ecall
.data
.balign 8
data: .float 1.0
```
## 8. C extension
- Every Zca instruction expands to exactly one base instruction (`c.jalr` links pc+2). [S10] `as` compresses opportunistically; `.option norvc` disables all compression, `.option rvc` enables C. [S23]
- 16-bit forms need a small immediate, or rd=rs1, or x0/x1/x2 as operand, or registers in x8-x15; many forbid zero immediates and x0. [S10] Instructions may start on any 2-byte boundary (1.4). [S10]
| compressed | expands to | limit [S10] |
|---|---|---|
| `c.lwsp/c.ldsp rd,off(sp)`, `c.swsp/c.sdsp` | `lw/ld/sw/sd` off sp | offset zero-extended, scaled 4/8; rd != x0 for loads |
| `c.lw/c.ld/c.sw/c.sd` | base+offset | x8-x15 only, scaled 4/8 |
| `c.j off` / `c.jr rs` / `c.jalr rs` | `jal x0,off` / `jalr x0,0(rs)` / `jalr x1,0(rs)` | +-2 KiB; rs != x0 |
| `c.beqz/c.bnez rs,off` | `beq/bne rs,x0,off` | x8-x15, +-256 B |
| `c.li rd,imm` / `c.addi rd,imm` / `c.addiw rd,imm` | `addi rd,x0,imm` / `addi rd,rd,imm` / `addiw rd,rd,imm` | 6-bit signed; addi non-zero; addiw RV64, imm may be 0 (`sext.w`), rd != x0 |
| `c.lui rd,imm` | `lui rd,imm` | imm != 0, rd != x0,x2 |
| `c.addi16sp` / `c.addi4spn rd',nzuimm` | `addi sp,sp,nzimm` / `addi rd',sp,nzuimm` | multiples of 16 in [-512, 496] / x8-x15, scaled 4 |
| `c.slli`, `c.srli/c.srai/c.andi` | shift / and with imm | srli/srai/andi x8-x15 only |
| `c.mv rd,rs2` / `c.add rd,rs2` | `add rd,x0,rs2` / `add rd,rd,rs2` | rs2 != x0 |
| `c.and c.or c.xor c.sub c.addw c.subw`; `c.nop c.ebreak` | same op on rd',rs2'; `nop`, `ebreak` | x8-x15; `addw/subw` RV64 |
Not in the Zca list, so always 4 bytes with plain C: `mul*`, `sllw/srlw/sraw`, `slt*`, two-register branches, AMOs, FP arithmetic; FP loads/stores compress only via Zcd (C requires it with D). [S10][S11] Zcb is a separate extension that does add `c.mul`, `c.zext.*`, `c.sext.*`, `c.not` and more byte/halfword loads/stores, each expanding to a single 32-bit instruction; some of those come from M/Zmmul, Zbb or Zba, which must then also be present [S31]; `-march=rv64gc` does not include it. Sizes asserted by the assembler itself [E]:
```asm
# check: assemble march=rv64gc
.macro ck n, i:vararg
666:
    \i
.if (. - 666b) != \n
    .error "unexpected size"
.endif
.endm
    ck 2, addi a0,a0,31         # c.addi: non-zero 6-bit signed
    ck 4, addi a0,a0,32
    ck 2, lui a0,31             # c.lui: [1,0x1f] and [0xfffe0,0xfffff]
    ck 4, lui a0,32
    ck 2, addi sp,sp,-512       # c.addi16sp: multiples of 16 in [-512,496]
    ck 4, addi sp,sp,-528
    ck 2, ld a0,504(sp)         # c.ldsp: offset scaled by 8, 0..504
    ck 4, ld a0,512(sp)
    ck 4, mul a0,a0,a1          # no C form: mul, slt, AMOs, FP arithmetic
    ck 2, ld a0,248(a1)         # c.ld: x8-x15 only
    ck 4, ld t3,8(a1)
    ck 4, .insn r 0x33, 0, 0, a0, a0, a1   # an add that C could shrink; .insn is never compressed
    .option push
    .option arch, +zcb
    ck 2, mul a0,a0,a1          # c.mul exists in Zcb, not in C
    .option pop
    .option push
    .option norvc
    ck 4, addi a0,a0,1          # norvc: no compression at all
    .option pop
```
Wrap code that must keep 4-byte instructions (patching, the semihosting triple) in `.option push` / `.option norvc` / `.option pop`. [S23][S1] Constrained LR/SC loops may use compressed forms. [S7]

## 9. Zicsr and Zifencei
### 9.1 Zicsr
4096 CSRs, 12-bit address in inst[31:20]; immediate forms take a 5-bit zero-extended uimm in the rs1 field; each instruction atomically read-modify-writes one CSR. [S12]
`csrrw rd,csr,rs1`: rd = old CSR (zero-extended), CSR = rs1; `csrrs`/`csrrc`: rd = old, set/clear the bits where rs1 is 1; `csrrwi/csrrsi/csrrci` take uimm[4:0] instead of rs1. [S12]
`csrrw[i]` with rd=x0 does not read the CSR; `csrrs/csrrc[i]` with rs1=x0 (uimm=0) does not write it; every other form reads and writes. [S12] `csrrw` with rs1=x0 writes zero. [S12] Pseudos: `csrr rd,csr` = `csrrs rd,csr,x0`, `csrw csr,rs` = `csrrw x0,csr,rs`, `csrs csrc csrwi csrsi csrci` [S20]; `rdcycle rdtime rdinstret` (Zicntr) = `csrrs rd,cycle|time|instret,x0`, full 64 bits on RV64 [S31] (objdump shows 0xc0002573 etc. [E]). Worked `fcsr`/`frm`/`fflags` swaps: `assembler-gas-llvm.md` "5. CSR and FP-CSR pseudos".
- Linux: default `perf_user_access=1` traps direct `cycle`/`instret` reads (illegal instruction); `time` is always readable. [S27] qemu-user allows all three [E]. CSR accesses are weakly ordered and count as I/O for `fence`. [S12]
### 9.2 Zifencei
- `fence.i` orders this hart's earlier stores and fetches before its later instruction fetches; it does not reach other harts (writer needs a data `fence`, readers their own `fence.i`). [S13] Without it, stores to instruction memory are not guaranteed visible to fetches. [S13]
- Linux userspace must not emit `fence.i` by default: the default ABI prohibits it (a task can migrate to another hart). Call the `riscv_flush_icache()` syscall (number 259: `linux-userspace.md` section 2), or switch the ABI with the `PR_RISCV_SET_ICACHE_FLUSH_CTX` prctl and then emit `fence.i` in userspace. [S28] Bare metal: `fence.i` after the stores. [S13]

## 10. Zicond
`czero.eqz rd,rs1,rs2`: rd = (rs2 == 0) ? 0 : rs1. `czero.nez`: rd = (rs2 != 0) ? 0 : rs1. [S14] Branchless; the base ISA has no conditional move. [S1][S14] Needs `_zicond` in `-march` (not in the default check march). [E]
| operation | sequence [S14] |
|---|---|
| `rd = rc != 0 ? rs1 : rs2` | `czero.eqz rd,rs1,rc` ; `czero.nez rt,rs2,rc` ; `add rd,rd,rt` |
| `rd = rc != 0 ? rs1+rs2 : rs1` | `czero.eqz rd,rs2,rc` ; `add rd,rs1,rd` |
| `rd = rc == 0 ? rs1+rs2 : rs1` | `czero.nez rd,rs2,rc` ; `add rd,rs1,rd` |
```asm
# check: run exit=0 march=rv64gc_zicond
.macro chk n,r,v,i:vararg; \i; li t6,\v; beq \r,t6,9f; li a0,\n; j exit; 9:; .endm
.global _start
_start:
    li s1, 111                      # rc != 0 ? s1 : s2
    li s2, 222
    li s3, 5
    czero.eqz a2, s1, s3
    czero.nez t3, s2, s3
    chk 1, a2, 111, add a2, a2, t3
    li s3, 0
    czero.eqz a2, s1, s3
    czero.nez t3, s2, s3
    chk 2, a2, 222, add a2, a2, t3
    li a0, 0
exit: li a7, 93
    ecall
```
## 11. Zba, Zbb, Zbs
B = Zba+Zbb+Zbs. [S15] Spell all three in `-march`. [E] Default check march: `rv64gcv_zba_zbb_zbs`.
Zba [S16][S19]: `sh1add/sh2add/sh3add rd,rs1,rs2` = rs2 + (rs1 << 1/2/3); `add.uw` = rs2 + zext32(rs1) (`zext.w rd,rs` = `add.uw rd,rs,zero`); `sh{1,2,3}add.uw` = rs2 + (zext32(rs1) << n); `slli.uw rd,rs1,shamt` = zext32(rs1) << shamt.
| Zbb [S17][S19] | semantics |
|---|---|
| `andn orn xnor` | rs1 & ~rs2, rs1 \| ~rs2, ~(rs1 ^ rs2) [S19][E] |
| `clz ctz cpop` (+`clzw ctzw cpopw`) | leading/trailing zeros, set bits; `clz`/`ctz` of 0 give XLEN, `clzw`/`ctzw` of a zero word give 32 [S19] |
| `min minu max maxu`; `sext.b sext.h zext.h` | signed/unsigned min/max; extend low 8/16 bits |
| `rol ror rori` (+`rolw rorw roriw`) | rotate by the low log2(XLEN) = 6 bits of the amount; `*w` forms use 5 bits and sign-extend the 32-bit result [S19] |
| `orc.b` / `rev8` | each byte -> 0x00 if zero, else 0xff (strlen/strcpy zero-byte test) / reverse byte order |
Zbs [S18][S19]: `bclr bset binv bext` and `*i` forms; index = low log2(XLEN) bits of rs2/imm; `bext` returns 0/1.
```asm
# check: run exit=0 march=rv64gc_zba_zbb_zbs
.macro chk n,r,v,i:vararg; \i; li t6,\v; beq \r,t6,9f; li a0,\n; j exit; 9:; .endm
.global _start
_start:
    li t2, 100
    li t1, 0xffffffff00000005
    chk 2, a3, 105, add.uw a3, t1, t2          # rs2 + zext32(rs1)
    li t1, 0
    chk 3, a4, 64, clz a4, t1                  # clz(0) = XLEN
    chk 4, a4, 32, clzw a4, t1
    li t1, 0x1234
    li t2, 0xff
    chk 5, a5, 0xffffffffffffff34, orn a5, t1, t2    # rs1 | ~rs2
    chk 6, a5, 0xffffffffffffed34, xnor a5, t1, t2   # ~(rs1 ^ rs2)
    li t1, 0x0010000000ff0000
    chk 8, a5, 0x00ff000000ff0000, orc.b a5, t1
    li t1, 0x80000001
    chk 9, a5, 0xffffffffc0000000, roriw a5, t1, 1   # 32-bit rotate, sign-extended
    li t2, 67                                  # index = 67 mod 64 = 3
    li t1, 8
    chk 10, a6, 1, bext a6, t1, t2
    li a0, 0
exit: li a7, 93
    ecall
```
## 12. Coming from flags-based ISAs
| habit | RISC-V |
|---|---|
| condition codes | none; compare-and-branch (condition-code ISAs x86/ARM/SPARC/PowerPC were rejected) [S1] |
| carry/overflow flag, adc/sbb | `sltu` on result or operands (4) [S1][E] |
| conditional move | none in base ("considered but did not include"); Zicond `czero.*` [S1][S14] |
| trap on divide by zero | no trap, defined results (5) [S4] |
| 32-bit ops, 64-bit immediates | `*w` sign-extend to 64, u32 values live sign-extended (3.2) [S2]; no 64-bit immediate, `li` expands (3.5) [S20] |
| CAS, barriers | LR/SC and AMOs, A has no CAS (Zacas is a separate chapter) [S7][S29]; `fence` forms and `.aq`/`.rl` (6.1) [S34] |

## 13. Pitfalls
1. A bare `_start` program: the linker can relax `la`/`lui+%lo` of near data into a `gp`-relative access while `gp` is 0 (qemu-user: `gp`=0 at entry [E]): SIGSEGV (status 139). Every `asm` block here that touches data carries `.option norelax`; fixes and the full explanation: `abi-calling-convention.md` "9. Linker relaxation and gp". [E]
2. u32 compares: `sltu`/`bltu` are correct when both operands are extended the same way; `lwu`/`zext.w` values against sign-extended ABI arguments compare wrong; `srli` on a sign-extended u32 shifts in the upper copies, use `srliw`. [S2][E]
3. `andi/ori/xori` immediates are sign-extended 12-bit: `andi a0,a0,0xfff` is rejected, `andi a0,a0,-1` is identity; `sltiu rd,rs,-1` compares with 2^64-1. [S1][E]
4. `%pcrel_lo` takes the `auipc` label, not the symbol [S20]; out-of-range `j`/`jal` assembles and fails at link time, while out-of-range conditional branches silently become 8 bytes (3.4). [S20][E]
5. `fcvt.w.s` with no rm uses `frm`, not truncation: use `rtz` for C casts [S8][S20][E]; an un-boxed narrow FP input reads as NaN [S9][E]; FP flags are sticky: `fsflags zero` before the region you inspect. [S8][E]
6. LR/SC: only the most recent `lr` pairs; any `sc` kills the reservation; more than 16 instructions or loads/stores/backward jumps between `lr` and `sc` voids the forward-progress guarantee; misaligned addresses trap. AMO `rd` receives the OLD value. [S6][S7][E]
7. `rdcycle`/`rdinstret` trap on default Linux; use `rdtime` or perf. [S27] `fence.i` syncs only the local hart and the default Linux ABI forbids it in userspace (9.2). [S13][S28]
8. Register shifts mask the amount (`rs2[5:0]`, `[4:0]` for `*w`): shift by 64 = shift by 0. [S2] `jalr` clears bit 0 of the target and does not scale its immediate. [S1] `c.*` forms are chosen automatically: add `.option norvc` where size matters. [S23]
9. `seq_cst` store: the psABI requires the trailing `fence rw,rw` (or `amoswap.rl`) on top of the manual's `fence rw,w; s*`, for compatibility with the future native store-release/load-acquire mappings; without it a seq_cst store followed by such a load can be reordered (6.1). [S34][S35]
10. A missing `-march` extension fails at assembly; a CPU lacking it dies with SIGILL: `qemu-riscv64-static -cpu rv64,m=false` on a `mul` program exits with status 132 (128+SIGILL), `-cpu rv64,m=true` runs. `-cpu max` enables everything used here. [E]

## 14. Further reading
ISA manual https://docs.riscv.org/reference/isa/ (source https://github.com/riscv/riscv-isa-manual, `src/unpriv/`); psABI https://github.com/riscv-non-isa/riscv-elf-psabi-doc (`riscv-atomic.adoc` for atomics); asm manual https://github.com/riscv-non-isa/riscv-asm-manual; GNU as RISC-V https://sourceware.org/binutils/docs/as/RISC_002dV_002dDependent.html; Linux user ABI https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/uabi.rst
