# RVV 1.0, B-extension and performance (RV64, Linux)

Markers: `[Sn]` = sourced, quote in `sources/perf.sources.md`. `[E]` = proven with the local toolchain (binutils 2.42, QEMU 8.2.2 user mode), command or program adjacent. `unverified` = not proven here. Every `asm` block was assembled; `run` blocks were executed under `qemu-riscv64-static -cpu max` (VLEN=128 `[E]`) and most also at VLEN 256/1024.

Contents: 1 Spec locations · 2 State · 3 vset* and AVL · 4 Policy and masking · 5 Memory ops · 6 Canonical loops · 7 Widening, narrowing, reductions · 8 Calls and state · 9 Pitfalls · 10 Portable vs not · 11 Optimisation guide · 12 B and Zicond · 13 Profiles · 14 Counters and perf · 15 qemu-user is not hardware · 16 Intrinsics, reading · 17 Floating point and multiply-add · 18 Permutation (slides, gather, compress)

## 1. Spec locations and toolchain spelling

- Current RVV text: `riscv/riscv-isa-manual` `src/unpriv/zv.adoc`, which includes `vector-common.adoc` (base V instruction text; `zve*`, `zvfh*`, `zvbb`, `zvbc` etc. are separate included files `[E]` grep `include::`) and `v-st-ext.adoc` (the V extension itself, 69 lines `[E]`) [S1]. `riscvarchive/riscv-v-spec` holds the pre-ratification draft (README still says 1.0 is "undergoing public review"; its GitHub archived flag is `unverified`, the API was not reachable); do not cite it [S3].
- Optimisation guide: `riscv-non-isa/riscv-optimization-guide` is gone (404 `[E]`); live copy `gitlab.com/riseproject/riscv-optimization-guide`, rendered at `riscv-optimization-guide.riseproject.dev` [S21].
- V = `Zve64d` + F + D, and **VLEN >= 128 is the only VLEN guarantee** [S2]. RVA23 mandates V, RVA22 makes it optional [S28][S29].
- binutils 2.42 `-march=`: `v` implies `zve*`/`zvl*b` (`as -march=rv64gcv` then `readelf -A`: `rv64i2p0_m2p0_a2p0_f2p0_d2p0_c2p0_v1p0_zmmul1p0_zve32f1p0_zve32x1p0_zve64d1p0_zve64f1p0_zve64x1p0_zvl128b1p0_zvl32b1p0_zvl64b1p0`) `[E]`; profile names and bare `b` are rejected (spell `_zba_zbb_zbs`), and `zimop zcmop za64rs zic64b zicclsm ziccif supm` are unknown `[E]` (`-march=rva23u64`: "ISA string must begin with rv32 or rv64"; `-march=rv64gcb`: "cannot find default versions of the ISA extension `b`").
- Every program below starts with `.option norelax`: without it `ld` may rewrite `la` to `gp`-relative and a bare `_start` has `gp`=0 (SIGSEGV). Cause and fix: `abi-calling-convention.md` section 9.

## 2. Architectural state

| Item | Fact |
|---|---|
| `v0`-`v31` | 32 registers, VLEN bits each [S4] |
| CSRs | `vstart` 0x008 URW, `vxsat` 0x009, `vxrm` 0x00A, `vcsr` 0x00F, `vl` 0xC20 URO, `vtype` 0xC21 URO, `vlenb` 0xC22 URO = VLEN/8 [S4] |
| `vtype` | bit XLEN-1 `vill`, 7 `vma`, 6 `vta`, 5:3 `vsew`, 2:0 `vlmul`; written only by `vset*` [S5] |
| `vsew` | 000=8 001=16 010=32 011=64, 1xx reserved [S5] |
| `vlmul` | 101=1/8 110=1/4 111=1/2 000=1 001=2 010=4 011=8, 100 reserved [S5] |
| VLMAX | `LMUL*VLEN/SEW` [S5]. `vsetvl` value = `vma<<7 \| vta<<6 \| vsew<<3 \| vlmul`: `e32,m1,ta,ma` = 0xD0 (`vsetvli t1,zero,e32,m1,ta,ma` assembles to `0d007357` `[E]`) |
| Groups | LMUL 2/4/8 need register numbers that are multiples of LMUL, else reserved [S5]; a mask always occupies one register [S5] |
| `vstart` | set by traps, reset to 0 by every vector instruction; non-zero can run "substantially slower"; do not write it [S9] |
| Reset | recommended: `vill` set, `vl`=0 [S18]; a fresh qemu-user process had `vl`=0 and `vill`=0 (QEMU 8.2.2, `-cpu max` and VLEN 128/1024: `csrr` of `vl`/`vtype` at `_start`) `[E]` |

At the guaranteed VLEN=128, VLMAX = 16/8/4/2 elements at e8/e16/e32/e64 with LMUL=1, times LMUL (m8: 128/64/32/16) [S5]. Combinations with SEW > LMUL*ELEN (e16 below mf4, e32 below mf2, e64 below m1) are not guaranteed legal and depend on VLEN: `e64,mf8` sets `vill` at VLEN 128/256 but gives `vl`=1 at VLEN 512 and 2 at VLEN 1024 under QEMU `[E]`. Probe `vill` with a reserved encoding (`vsew`=0b100), as in section 3.

## 3. vsetvli / vsetivli / vsetvl and AVL

`vsetvli rd,rs1,vtypei`, `vsetivli rd,uimm5,vtypei` (AVL 0..31), `vsetvl rd,rs1,rs2` (vtype from `rs2`, for context restore). All write the new `vl` to `rd` and reset `vstart` [S8]. Unsupported vtype: `vill`=1, other vtype bits 0, `vl`=0 [S7].

| rd | rs1 | AVL | `vl` [S8] |
|---|---|---|---|
| any | !x0 | `x[rs1]` | normal strip mining |
| !x0 | x0 | ~0 | VLMAX |
| x0 | x0 | current `vl` | keep `vl`, vtype may change |

`vl` rules [S8]: AVL <= VLMAX gives `vl = AVL`; AVL < 2*VLMAX gives `ceil(AVL/2) <= vl <= VLMAX`; AVL >= 2*VLMAX gives `vl = VLMAX`; deterministic per (AVL, VLMAX). For VLMAX < AVL < 2*VLMAX never assume `vl = VLMAX`.

`vsetvli x0,x0,...` is only defined if the new SEW/LMUL ratio leaves VLMAX unchanged and `vill` was 0; otherwise reserved, implementations may set `vill` [S8]. Equal-ratio pairs: e16,m4 / e32,m8 / e8,m2.

```asm
# check: run exit=0
.option norelax
.globl _start
.text
_start:
  li t0, 3
  vsetvli t1, t0, e32, m1, ta, ma     # AVL <= VLMAX -> vl = AVL (VLMAX >= 4: VLEN >= 128)
  bne t1, t0, fail
  vsetvli t2, x0, e8, m8, ta, ma      # rd != x0, rs1 = x0: vl = VLMAX = 8*vlenb
  csrr t3, vlenb
  slli t3, t3, 3
  bne t2, t3, fail
  addi t0, t2, 1                      # AVL = VLMAX+1 < 2*VLMAX: vl anywhere in [ceil(AVL/2), VLMAX]
  vsetvli t1, t0, e8, m8, ta, ma
  bgtu t1, t2, fail
  addi t4, t0, 1
  srli t4, t4, 1
  bltu t1, t4, fail
  li t0, 3
  vsetvli x0, t0, e32, m1, ta, ma
  vsetvli x0, x0, e16, mf2, ta, ma    # keep vl; SEW/LMUL ratio 32 unchanged
  csrr t1, vl
  bne t1, t0, fail
  li t0, 0x20                         # vtype with reserved vsew=0b100
  vsetvl t1, x0, t0                   # unsupported -> vill=1, other bits 0, vl=0
  csrr t2, vtype
  li t4, 1
  slli t4, t4, 63
  bne t2, t4, fail                    # vill (sign bit) set and every other vtype bit zero
  csrr t3, vl
  bnez t3, fail
  li a0, 0
exit:
  li a7, 93
  ecall
fail:
  li a0, 1
  j exit
```

Passes at VLEN 128/256/512/1024 `[E]` (`-cpu rv64,v=on,vlen=N,vext_spec=v1.0`).

## 4. Tail/mask policy and masking

| vta | vma | tail | inactive (masked off) [S6] |
|---|---|---|---|
| 0 | 0 | undisturbed | undisturbed |
| 0 | 1 | undisturbed | agnostic |
| 1 | 0 | agnostic | undisturbed |
| 1 | 1 | agnostic | agnostic |

- The spec makes `ta|tu` and `ma|mu` mandatory in `vsetvli`/`vsetivli` syntax [S6]. `[E]` binutils 2.42 accepts them omitted without a warning: `vsetvli t0,a0,e8,m1` encodes `tu,mu` (0x000572d7), `...,ta` alone encodes `ta,mu`. Always write both.
- Agnostic = keep the old value or write all 1s, per element, may differ between runs of the same instruction; a simple in-order core may just run undisturbed. Mask-producing instructions always treat the destination tail as agnostic [S6]. Agnostic never means "set to zero": an agnostic element holds its old value (which can be zero) or all 1s [S6]. `[E]` old `v16`=0, `vsetivli x0,1,e32,m1,ta,ma`, `vadd.vi v16,v16,5`: tail element 1 reads 0 under `qemu-riscv64-static -cpu max`, all 1s with `-cpu max,rvv_ta_all_1s=on`.
- Element classes: prestart (`< vstart`), body (`vstart..vl-1`), active = body and mask bit set, inactive = body and mask bit clear, tail (`>= vl`) [S10]. Inactive elements never trap; masked loads/stores touch memory only for active elements [S10].
- Mask comes only from `v0`; `.t` runs where the bit is 1. A masked instruction's destination group may not overlap `v0` unless it writes a mask or reduction scalar (reserved otherwise) [S10]. The guide prefers non-mask data outside `v0` [S21].
- `vl=0`: no destination element is updated, agnostic ones included; instructions writing x/f registers still run [S10].

```asm
# check: run exit=11 cpu=max,rvv_ta_all_1s=on,rvv_ma_all_1s=on
.option norelax
.globl _start
.data
.balign 16
in: .word 1, 9, 2, 9                 # vl=3: elements 0..2 are body, element 3 is tail
.bss
.balign 16
out: .space 64
.text
.macro stage pol                     # v16 = 0x77s; masked v16 = in + 10 where in < 5; read back element 1 (inactive), 3 (tail)
  vsetvli t1, x0, e32, m1, ta, ma    # rd != x0: vl = VLMAX (x0,x0 would keep vl = 0 in a fresh process)
  li t0, 0x77
  vmv.v.x v16, t0
  vsetivli x0, 3, e32, m1, \pol
  vmslt.vi v0, v8, 5                 # v0 = {1,0,1}
  vadd.vi v16, v8, 10, v0.t          # simm5 immediate: -16..15
  vsetvli t1, x0, e32, m1, ta, ma
  vse32.v v16, (a0)
  lw a1, 4(a0)
  lw a2, 12(a0)
.endm
_start:
  la a0, out
  vsetvli t1, x0, e32, m1, ta, ma
  la t0, in
  vle32.v v8, (t0)
  stage "tu, mu"                     # undisturbed: both must keep 0x77
  li t0, 0x77
  bne a1, t0, fail
  bne a2, t0, fail
  stage "ta, ma"                     # agnostic: 0x77 or all-ones, implementation's choice
  addi t0, a1, 1
  seqz t0, t0                        # inactive element is all-ones
  addi t1, a2, 1
  seqz t1, t1                        # tail element is all-ones
  slli t2, t1, 3
  slli t1, t1, 1
  add t1, t1, t2                     # 10*tail
  add a0, t0, t1                     # 0 = both kept (QEMU default), 11 = both all-ones
  j exit
fail:
  li a0, 99
exit:
  li a7, 93
  ecall
```

`[E]` QEMU 8.2.2 defaults to undisturbed for agnostic (`rvv_ta_all_1s`/`rvv_ma_all_1s` default false, [S39]): the same binary exits 0 under plain `-cpu max`, 11 with the knobs. Code that only works with plain QEMU breaks on cores that write 1s.

## 5. Loads and stores

| Mode | Mnemonics | Notes |
|---|---|---|
| unit-stride | `vle{8,16,32,64}.v`, `vse*.v` | EEW in mnemonic; no ordering between elements [S11] |
| constant stride | `vlse*.v vd,(rs1),rs2`, `vsse*.v` | byte stride, negative/zero allowed; `rs2=x0` may do fewer accesses, `rs2!=x0` with value 0 must do every access [S11] |
| indexed | `vluxei*`, `vloxei*`, `vsuxei*`, `vsoxei*` | index vector = **byte** offsets (not scaled by SEW), EEW of indices in mnemonic; `o` ordered, `u` unordered [S11] |
| fault-only-first | `vle{8,16,32,64}ff.v` | unit-stride only [S12] |
| segment | `vlseg<n>e*`, `vsseg<n>e*` (+strided/indexed) | AoS <-> SoA [S11] |
| whole register | `vl{1,2,4,8}re{8..64}.v`, `vs{1,2,4,8}r.v` | ignore `vl`/`vtype`, `evl = NFIELDS*VLEN/EEW`; for spills/calls [S13] |
| mask | `vlm.v`, `vsm.v` | byte ops, `evl = ceil(vl/8)` [S13] |

- Alignment: an element is transferred or traps as address-misaligned; vector misalignment support is independent of scalar [S14]. Linux supports misaligned vector accesses only with Zicclsm [S43].
- Fault-only-first traps only on element 0; on a fault at element > 0, `vl` is cut to that index; it may also shorten `vl` without a fault (at least one element is processed if `vstart=0`, `vl>0`); active elements past the cut may be overwritten [S12]. Re-read `vl` after it and do not read elements past it.

```asm
# check: run exit=7
.option norelax
.globl _start
.text
strlen:                              # a0 = s -> a0 = length
  mv a3, a0
1:
  vsetvli t0, x0, e8, m8, ta, ma     # vl = VLMAX bytes
  vle8ff.v v8, (a3)                  # trims vl at a fault instead of trapping
  csrr t1, vl                        # bytes actually loaded
  vmseq.vi v0, v8, 0                 # NUL mask
  vfirst.m t2, v0                    # first NUL, or -1
  add a3, a3, t1
  bltz t2, 1b
  sub a3, a3, t1
  add a3, a3, t2
  sub a0, a3, a0
  ret
_start:                              # mmap(0, 8192, RW, PRIVATE|ANONYMOUS, -1, 0)
  li a0, 0
  li a1, 8192
  li a2, 3
  li a3, 0x22
  li a4, -1
  li a5, 0
  li a7, 222
  ecall
  li t0, 4096
  add s1, a0, t0                     # s1 = start of the second page
  mv a0, s1                          # mprotect(s1, 4096, PROT_NONE)
  mv a1, t0
  li a2, 0
  li a7, 226
  ecall
  bnez a0, fail
  li t1, 0x0067666564636261          # "abcdefg\0" ends exactly at the page boundary
  sd t1, -8(s1)
  addi a0, s1, -8
  call strlen
  j exit                             # status = 7
fail:
  li a0, 99
exit:
  li a7, 93
  ecall
```

`[E]` Control: with `vle8.v` instead of `vle8ff.v` the same program dies with SIGSEGV (`exit=139`). Result 7 at VLEN 128 and 1024.

```asm
# check: run exit=58
.option norelax
.globl _start
.data
.balign 16
w:    .word 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
offs: .word 60, 40, 20, 0            # byte offsets, not scaled by SEW
.text
_start:
  la a0, w
  vsetivli x0, 4, e32, m1, ta, ma    # vl = 4 (VLMAX >= 4)
  vmv.s.x v1, x0
  li t0, 8
  vlse32.v v2, (a0), t0              # strided: w[0] w[2] w[4] w[6] -> 12
  vredsum.vs v3, v2, v1
  vmv.x.s s0, v3
  la t0, offs
  vle32.v v4, (t0)
  vluxei32.v v2, (a0), v4            # gather: w[15] w[10] w[5] w[0] -> 30
  vredsum.vs v3, v2, v1
  vmv.x.s t1, v3
  add s0, s0, t1
  vlseg2e32.v v8, (a0)               # AoS -> SoA: v9 = w[1] w[3] w[5] w[7] -> 16
  vredsum.vs v3, v9, v1
  vmv.x.s t1, v3
  add a0, s0, t1                     # 12 + 30 + 16
  li a7, 93
  ecall
```

## 6. Canonical strip-mining loops

Shape: `vsetvli t0, remaining, eSEW, mLMUL, ta, ma` at the top of every iteration; `t0` = elements this iteration; advance pointers by `t0*bytes`; subtract; loop while remaining != 0 [S8]. `n=0` is harmless in a bottom-tested loop (`vl=0`, no memory access, a reduction leaves `vd` unchanged) [S10][S16]. `sh1add/sh2add/sh3add` fold the `slli`+`add` pointer bump [S21][S48]. The accumulator in `v1[0]` survives across iterations; the program also calls with n=0 and null pointers (a memory access would fault):

```asm
# check: run exit=0
.option norelax
.globl _start
.data
.balign 16
va:
.set i, 0
.rept 1000
.word i                              # a[i] = i
.set i, i+1
.endr
vb: .fill 1000, 4, 1                 # b[i] = 1
.bss
vc: .space 4000
.text
addsum:                              # a0=a a1=b a2=c a3=n: c = a + b, returns sum(c) in a0
  vsetvli t0, x0, e32, m1, ta, ma
  vmv.v.i v1, 0                      # v1[0] = running sum
1:
  vsetvli t0, a3, e32, m4, ta, ma    # t0 = vl for this iteration
  vle32.v v8, (a0)
  vle32.v v12, (a1)
  vadd.vv v16, v8, v12
  vse32.v v16, (a2)
  vredsum.vs v1, v16, v1             # v1[0] += sum(v16[0..vl-1])
  sh2add a0, t0, a0                  # pointer += vl*4
  sh2add a1, t0, a1
  sh2add a2, t0, a2
  sub a3, a3, t0
  bnez a3, 1b
  vmv.x.s a0, v1                     # element 0, sign-extended from SEW=32
  ret
_start:
  la a0, va
  la a1, vb
  la a2, vc
  li a3, 1000
  call addsum
  li t1, 500500
  bne a0, t1, fail
  la t0, vc+3996
  lw t1, 0(t0)                       # c[999] = 1000
  li t2, 1000
  bne t1, t2, fail
  li a0, 0
  li a1, 0
  li a2, 0
  li a3, 0
  call addsum                        # n = 0: vl = 0, no access through the null pointers
  bnez a0, fail
  li a0, 0
exit:
  li a7, 93
  ecall
fail:
  li a0, 1
  j exit
```

## 7. Widening, narrowing, reductions

| Item | Rule |
|---|---|
| Widening `vw*`/`vfw*` | dest EEW=2*SEW, EMUL=2*LMUL; `.vv/.vx` = narrow op narrow, `.wv/.wx` = wide op narrow [S15] |
| Narrowing `vn*`/`vfn*` | source (`vs2`) EEW=2*SEW, EMUL=2*LMUL; result at SEW/LMUL; compares are implicitly narrowing [S15] |
| Limit | EMUL > 8 is reserved: no widening at LMUL=8 [S15] |
| Overlap | dest may overlap a source group only if same EEW; or dest narrower and starts at the source's lowest register; or dest wider, source EMUL >= 1, and dest's highest register = source's highest [S15]. Overlap with different EEW forces tail+mask agnostic [S15] |
| Mixed EEW | one register read with two EEWs in one instruction is reserved [S15] |
| Reductions | `vred{sum,and,or,xor,minu,min,maxu,max}.vs vd,vs2,vs1`: scalar in `vs1[0]`, result `vd[0]`; inactive elements excluded, scalar always included; `vd[1..]` is tail; `vl=0` leaves `vd` untouched (a scalar copy-through must be explicit); `vstart != 0` traps [S16] |
| Widening reductions | `vwredsum[u].vs`: 2*SEW accumulator, wraps on overflow [S16] (Q9) |
| FP reductions | ordered `vfredosum` vs unordered `vfredusum`: section 17 |

SEW change mid-iteration with the `x0,x0` form (ratio 4 kept): widening multiply, shift, narrowing.

```asm
# check: run exit=0
.option norelax
.globl _start
.text
_start:
  vsetivli x0, 8, e16, m4, ta, ma
  vid.v v4                           # 0..7 (i16)
  li t5, 1000
  vwmul.vx v8, v4, t5                # widening: e32 results i*1000 in v8..v15
  vsetvli x0, x0, e32, m8, ta, ma    # SEW/LMUL ratio 4 unchanged, so vl = 8 is kept
  vsrl.vi v8, v8, 3
  vsetvli x0, x0, e16, m4, ta, ma
  vnsrl.wi v16, v8, 1                # narrowing: 2*SEW source group v8, SEW result v16 = i*1000 >> 4
  vmv.s.x v4, x0
  vredsum.vs v4, v16, v4             # 0+62+125+187+250+312+375+437
  vmv.x.s a0, v4
  li t0, 1748
  bne a0, t0, fail
  li a0, 0
  j exit
fail:
  li a0, 1
exit:
  li a7, 93
  ecall
```

## 8. Calls and state across calls

- psABI standard CC: `v0`-`v31`, `vl`, `vtype`, `vxrm`, `vxsat` are not preserved across calls; a procedure may assume `vstart=0` on entry and on return; no vector arguments [S19]. All vregs are caller-saved, `v0` included.
- Variant CC (`riscv_vector_cc`, `STO_RISCV_VARIANT_CC`): `v0`, `v8`-`v23` arguments; `v1`-`v7`, `v24`-`v31` callee-saved; `vl`/`vtype` still not preserved [S19].
- Linux: "vector registers are clobbered by system calls" [S20]; V availability is set per thread with `prctl(PR_RISCV_V_SET_CONTROL)` (a thread cannot turn V off once enabled; the OFF setting applies from the next `execve`) or for new processes via `/proc/sys/abi/riscv_v_default_allow`; V instructions on a thread with V off trap and terminate it [S20].
- Save/restore: whole-register `vs1r.v`/`vl1re8.v` for data (no vtype needed); `csrr vl` + `csrr vtype`, later `vsetvl x0, saved_vl, saved_vtype` for config [S13][S21].

```asm
# check: run exit=0
.option norelax
.globl _start
.bss
.balign 16
spill: .space 2048                   # >= vlenb; QEMU 8.2.2 VLEN <= 1024
.text
callee:                              # an ordinary function that happens to use vectors
  vsetvli t0, x0, e8, m8, ta, ma
  vmv.v.i v8, 0
  ret
_start:
  vsetivli x0, 3, e32, m1, ta, ma
  vmv.v.i v8, 5
  csrr s0, vl                        # save config
  csrr s1, vtype
  la a0, spill
  vs1r.v v8, (a0)                    # save data: whole register, ignores vl/vtype
  call callee
  csrr t0, vl
  li t1, 3
  beq t0, t1, fail                   # vl is NOT preserved across the call
  vmv.x.s t0, v8                     # SEW=8 view of v8[0], left by callee
  bnez t0, fail                      # v8 was clobbered: caller-saved
  vl1re8.v v8, (a0)                  # restore data
  vsetvl x0, s0, s1                  # restore config: AVL = saved vl, vtype = saved
  csrr t0, vl
  bne t0, t1, fail
  vmv.x.s t0, v8
  li t1, 5
  bne t0, t1, fail
  li a0, 0
exit:
  li a7, 93
  ecall
fail:
  li a0, 1
  j exit
```

## 9. Pitfalls

1. **Stale `vl`/`vtype`**: calls, syscalls and callees invalidate them (section 8). Re-run `vsetvli` after every call/`ecall`; keep no live vector data across them. Linux master discards the state at syscall entry: `riscv_v_vstate_discard` fills `v0 v8 v16 v24` with ones under a preceding `vsetvli ..., e8, m8, ta, ma` and writes an illegal `vtype`, so the next `vtype`-dependent vector instruction after an `ecall` takes SIGILL until a `vset*` runs (whole-register loads/stores do not depend on `vtype`, item 2) [S51][S52][S7]. `[E]` qemu-user does not do this (after `getpid`, `vl`=3, `vill`=0 and `v8[0]`=5 all survived), so code relying on persistence passes under QEMU and breaks on Linux.
2. **`vill`**: a vector instruction that depends on `vtype` raises illegal-instruction while `vill=1`; `vset*` and whole-register loads/stores do not depend on it [S7]. `[E]` qemu-user: SIGILL, from `vsetvl` with `vsew`=0b100 then `vadd.vv` (handler exits 7, program below). An LMUL-misaligned group (`e8,m2` then `vadd.vv v1,v2,v4`, accepted by the assembler) also SIGILLs `[E]`; the spec calls such encodings reserved [S5].
3. **Detecting pre-1.0 vector hardware** (RVV 0.7.1/XTheadVector): HWCAP cannot tell versions apart; `vsetvli ..., ta, ma` sets `vill` on such a core, so test the `vtype` sign bit; do not pick the RVV version only at compile time [S21].
4. **Assuming VLEN**: only `VLEN >= 128` is guaranteed [S2]. Derive sizes from `vl`/`vlenb`; vector state cannot migrate between harts that differ in VLEN/ELEN [S4]. `e64,mf8` legality and `vl` for VLMAX<AVL<2*VLMAX vary (sections 2, 3).
5. **`vsetvli x0,x0`** keeps `vl`; in a fresh qemu-user process `vl=0` and `vill=0`, so the next `vle`/`vmv.v.i` writes nothing `[E]` (QEMU 8.2.2, `-cpu max`, VLEN 128 and 1024). Where `vill=1` at start (the recommended reset state [S18]), the `x0,x0` form is reserved [S8]. Start with `rd != x0`, or `vsetivli`.
6. **Agnostic is not zeroing and not stable**; QEMU's default hides the 1s (section 4). Say `tu`/`mu` whenever old contents matter [S6].
7. **Immediate ranges**: `vadd.vi` simm5 (-16..15), `vsetivli` AVL 0..31, scalar load/store/`addi` 12-bit; the assembler says `illegal operands` (scalar, 2048), "value must be -16...15" (`vadd.vi` 16) and "improper CSRxI immediate (32)" (`vsetivli`) `[E]`.
8. **`vstart`**: never write it; reductions and `vcompress` with `vstart != 0` trap [S9][S16][S57].
9. **Widening at LMUL=8**, overlapping groups of different EEW, or one register with two EEWs in an instruction are reserved [S15]. Permutes have their own overlap rules (section 18).
10. **Counters** can SIGILL in userspace on Linux (section 14).

```asm
# check: run exit=7
.option norelax
.globl _start
.text
_start:                              # rt_sigaction(SIGILL, {handler,0,0}, NULL, 8)
  addi sp, sp, -32
  la t0, handler
  sd t0, 0(sp)
  sd x0, 8(sp)
  sd x0, 16(sp)
  li a0, 4
  mv a1, sp
  li a2, 0
  li a3, 8
  li a7, 134
  ecall
  li t0, 0x20                        # reserved vsew
  vsetvl t1, x0, t0                  # -> vill=1
  vadd.vv v1, v2, v3                 # depends on vtype with vill=1 -> SIGILL
  li a0, 1
  j exit
handler:
  li a0, 7
exit:
  li a7, 93
  ecall
```

## 10. What is and is not portable to assume

Safe: V on RVA23 (not RVA22, section 13); VLEN >= 128 and `vlenb` readable in U-mode; precise traps on V [S2][S4]; LMUL 1/2/4/8 and fractions down to SEWmin/min(ELEN,VLEN) [S5]; `vl = AVL` when AVL <= VLMAX and `vl >= ceil(AVL/2)` when AVL < 2*VLMAX [S8]; misaligned loads and stores to cacheable coherent main memory are supported, Zicclsm [S27][S28][S29] (Linux supports misaligned vector accesses only with Zicclsm [S43]); Zicntr exists [S27]; B = Zba+Zbb+Zbs on RVA22/RVA23 [S28][S29]; Zicond and Zvbb on RVA23 [S29].

Not safe: any particular VLEN; `mf8` with SEW > 8; `vl = VLMAX` when AVL > VLMAX; misaligned access being fast [S28][S43]; U-mode `cycle`/`instret` [S32][S33]; B on RVA20 [S27]; Zicond on RVA22 [S28]; which pairs a given core fuses, and any latency/throughput (no standard; `unverified`, no per-core source consulted).

## 11. Optimisation guidance (RISC-V Optimization Guide, vendor-neutral)

| Rule | Src |
|---|---|
| Assume VLEN >= 128; benchmark with vector-length-specific code; dispatch on `vlenb` for generic code | [S21] |
| Immediate vtype forms only (`vsetvli`/`vsetivli`); `vsetvl` for context restore; one `vsetvli` at the data-path width for several short vectors; implementations may fuse `vset*` with the next vector instruction [S17] | [S21] |
| Avoid `tu`/`mu` (hardware reads the old destination) | [S21] |
| Restrict work with `vl`, not masks, when only leading elements matter; `vmerge` instead of unpredictable branches | [S21] |
| Prefer registers other than `v0` for non-mask values; `.vi/.vx/.vf` over `.vv` under register pressure | [S21] |
| `vmv.v.i vd,0` to zero, `vmv1r.v` whole-register copy, `vmv.v.v` respects inactive lanes | [S21] |
| Constants: `lui`+`addi(w)` up to 32 bit; constant pool (`auipc`+`ld`) for general 64 bit (GNU `li` emits up to 8 instructions: `assembler-gas-llvm.md` section 3); `slli`+`srli` by XLEN-k to keep the low k bits, instead of an `andi` mask that does not fit 12 bits (the guide's 12-bit example uses 52 on RV64) | [S21]; `[E]` `andi a0,a0,0xfff`: "illegal operands"; `slli`/`srli` by 52 and by 44 on all-ones give `0xfff`/`0xfffff` |
| Zero via `x0` operand, `mv` for copies; fold offsets into `imm12(rs)`; canonical `nop`/`c.nop` inside functions, canonical illegal instruction between functions | [S21] |
| `czero.*` (Zicond) over unpredictable branches (fewer branch-predictor demands, longer critical path), but "examine particular hot instances carefully" | [S21][S23] |
| Align byte arrays to 8 on RV64 where misaligned is slow (`unverified`: no quote; guide host not reachable); wide accesses win on fast-misaligned cores | [S21] |
| Prefer static rounding mode in the instruction over `frm` writes (most vector ops have none) | [S21] |

Fusion hints in the specs: `lui ra,imm; jalr ra,imm(ra)` and `auipc ra,imm; jalr ra,imm(ra)` (RAS behaviour is chosen to enable fusing them) [S25]; `neg` then `max` for abs, nothing in between [S26]; `vset*` + vector op [S17]; `mulh[s][u] rdh,rs1,rs2` then `mul rdl,rs1,rs2` (same source order, `rdh` not `rs1`/`rs2`) and `div[u] rdq,rs1,rs2` then `rem[u] rdr,rs1,rs2` (`rdq` not `rs1`/`rs2`) [S50]. These are hints, not a normative list; the guide has none (grep "fus" on guide source and live page: nothing, `[E]`). Which pairs a given core fuses is `unverified`.

## 12. B extension and Zicond wins

Semantics, encodings and a run-checked program for Zba/Zbb/Zbs/Zicond: `isa-rv64.md` sections 10 and 11. B = Zba + Zbb + Zbs [S47]; GNU as needs all three spelled. What to reach for first [S24][S46][S48][S23]:

| Need | Use |
|---|---|
| array indexing | `sh1add/sh2add/sh3add rd,rs1,rs2` = `(rs1<<n)+rs2`, replaces `slli`+`add` |
| zero-byte search (`strlen`/`strcpy`) | `orc.b`, `not`, `ctz`, `srli 3` = index of first zero byte; `ctz(0)=XLEN` gives 8 when there is none |
| sign/zero extend | `sext.b/h`, `zext.h` instead of `slli`+`srai/srli` |
| rotate | `rol ror rori` instead of `neg; sll/srl; srl/sll; or` |
| abs | `neg t,a; max t,a,t` back to back (fusable, [S26]) |
| single-bit ops (Zbs) | `bclr bext binv bset` (+`i`); mnemonics assembled with `-march=rv64gc_zba_zbb_zbs` `[E]` |
| select / conditional add | select: `czero.eqz` + `czero.nez` + `add` (the spec uses `add`; `or` is equivalent because one operand is zero), 3 insns; conditional add/sub/or/xor: `czero.*` + the op, 2 insns |

```asm
# check: run exit=0
.option norelax
.globl _start
.text
.macro zidx reg                      # byte index of the first zero byte in \reg, 8 if none
  orc.b \reg, \reg
  not \reg, \reg
  ctz \reg, \reg
  srli \reg, \reg, 3
.endm
_start:
  li t0, 0x4746454400434241
  zidx t0
  li t1, 3
  bne t0, t1, fail
  li t0, -1
  zidx t0                            # no zero byte: ctz(0) = 64 -> 8
  li t1, 8
  bne t0, t1, fail
  li t0, -5
  neg t2, t0                         # abs: neg then max, adjacent
  max t2, t0, t2
  li t1, 5
  bne t2, t1, fail
  li a0, 0
exit:
  li a7, 93
  ecall
fail:
  li a0, 1
  j exit
```

## 13. Profiles (user mode, RV64)

| | RVA20U64 [S27] | RVA22U64 [S28] | RVA23U64 [S29] |
|---|---|---|---|
| Base | RV64I LE, M A F D C, Zicsr, Zicntr | same | same |
| Memory | Ziccif, Ziccrse, Ziccamoa, Za128rs, Zicclsm | Za64rs, Zic64b (64-byte cache blocks), rest same | as RVA22 |
| Counters | Zihpm optional | Zihpm mandatory | mandatory |
| Bit-manip | none | B (Zba Zbb Zbs) | B |
| Hints, CMO | none | Zihintpause, Zicbom, Zicbop, Zicboz | same + Zihintntl |
| FP extras | none | Zfhmin | Zfhmin, Zfa |
| Other | none | Zkt | Zkt, Zcb, Zimop, Zcmop, Zawrs, Supm |
| Vector | none | **V optional** | **V mandatory** + Zvfhmin, Zvbb, Zvkt |
| Conditional | none | none | Zicond |

- RVA22 text: "Even though mandated, misaligned loads and stores might execute extremely slowly. Standard software distributions should assume their existence only for correctness, not for performance." [S28]
- RVA23 mandates no VLEN above the `Zvl128b` implied by V (`grep -i 'zvl\|vlen'` over the profile files finds nothing `[E]`; V's own dependency is [S2]).
- Runtime detection (`AT_HWCAP`, `riscv_hwprobe` keys and bits, unknown-key behaviour): `linux-userspace.md` section 5. HWCAP cannot distinguish RVV versions [S21]; `riscv_hwprobe` first appears in Linux v6.4 (uapi `hwprobe.h` is 404 at v6.3) [S59]; its `IMA_V`/`EXT_ZBA`/`EXT_ZBB`/`EXT_ZBS` bits first appear in v6.5 (absent from the v6.4 header) [S60] `[E]` curl of the tagged raw files.

## 14. Counters and perf on RISC-V

| Item | Fact |
|---|---|
| `rdcycle`, `rdtime`, `rdinstret` | Zicntr: unprivileged read-only CSRs `cycle`/`time`/`instret`; full 64 bits on RV64 [S30] |
| `cycle` | cycles of the core (not hart) from an arbitrary start; rate is environment-defined [S30] |
| `time` | wall-clock ticks; frequency from the environment (Linux hwprobe key `TIME_CSR_FREQ`) [S30][S41] |
| `instret` | instructions retired by the hart; trapping instructions (`ecall`, `ebreak`) do not count [S30] |
| `hpmcounter3..31` | Zihpm: number, width, events are platform-specific; unimplemented ones may trap or read a constant [S31] |
| Access gate | U-mode read of `cycle/time/instret/hpmcounterN` traps unless both `scounteren` and `mcounteren` bits are set [S32]; environments may forbid counters entirely [S30] |
| Linux | `/proc/sys/kernel/perf_user_access`: default 1 = direct reads trap (illegal instruction), use perf; 2 = legacy direct `cycle`/`instret`, deprecated; 0 = off; `time` is always directly readable [S33] |
| perf | SBI PMU gives S-mode a Linux-perf-compatible interface to hardware/firmware counters [S34]. `perf stat -e cycles,instructions` on real hardware: `unverified` here (no RISC-V hardware, host `perf_event_paranoid=4`) |

Run-checked program (time and instret advance; then the QEMU divergence): section 15.

## 15. qemu-user is not hardware

- QEMU: icount is not cycle accurate, "QEMU does not attempt to emulate how long an instruction would take on real hardware", and it "is only available for system emulation" [S35]. `qemu-riscv64-static -h` lists no `-icount` `[E]`.
- In 8.2.2 linux-user `cycle` and `instret` both go `read_hpmcounter` -> `get_ticks` -> `cpu_get_host_ticks()`: host time, not an instruction count [S37]. `[E]` this program exits 0 on QEMU (delta is host ticks, differs per run, not within 1000 of 2,000,000; with the delta replaced by 2,000,003 it exits 1). Where `rdinstret` is readable and counts instructions it would exit 1 by construction (`unverified`, no hardware here); on Linux with the default `perf_user_access=1` the `rdinstret` traps instead (section 14 [S33]):

```asm
# check: run exit=0
.option norelax
.globl _start
.text
_start:
  rdtime s0
  rdinstret s1
  li t0, 1000000
1:
  addi t0, t0, -1
  bnez t0, 1b
  rdtime s2
  rdinstret s3
  bleu s2, s0, fail                  # time advanced (true on hardware and QEMU)
  bleu s3, s1, fail                  # instret advanced (also true on QEMU: it counts host ticks)
  sub s3, s3, s1                     # hardware: ~2,000,000. qemu-user: host ticks
  li t0, 2000000
  sub t1, s3, t0
  srai t2, t1, 63
  xor t1, t1, t2
  sub t1, t1, t2                     # |delta - 2e6|
  li t2, 1000
  bleu t1, t2, fail                  # true only if instret counted instructions
  li a0, 0
exit:
  li a7, 93
  ecall
fail:
  li a0, 1
  j exit
```

- Instruction-count proxy that works in this build: `-one-insn-per-tb` ("one guest instruction per translation block") [S38] plus `-d exec,nochain` (`-d help`: `exec` "show trace before each executed TB", `nochain` "do not chain compiled TBs so that \"exec\" and \"cpu\" show complete traces" `[E]`) prints one `Trace` line per executed TB, so one per instruction. `[E]` for `li t0,1000; 1: addi t0,t0,-1; bnez t0,1b; li a0,0; li a7,93; ecall` (1 + 2000 + 3 instructions):

```console
$ qemu-riscv64-static -one-insn-per-tb -d exec,nochain -D /tmp/ex.log ./loop && grep -c '^Trace' /tmp/ex.log
2004
```

  Instructions only: nothing about cycles, latency, caches or fusion. A VLEN sweep of a strip-mined loop gives its iteration count (1000-byte `vle8.v m8` memcpy: 8 iterations at VLEN 128, 1 at 1024 `[E]`).
- TCG plugins are the upstream instruction counter (`-plugin ...libinsn.so -d plugin`) [S36]; `[E]` this static 8.2.2 binary answers `qemu: unknown option 'plugin'`.
- QEMU 8.2.2 linux-user `riscv_hwprobe` ([S45]) implements keys 0-6 only: keys 7-10 (`HIGHEST_VIRT_ADDRESS`, `TIME_CSR_FREQ`, `MISALIGNED_*_PERF`) came back as key -1 `[E]`, and `IMA_EXT_0` has no Zicond bit although `-cpu max` runs `czero`; `qemu -strace` prints "Unknown syscall 258" for it.
- Selecting VLEN/policy: `-cpu max` = VLEN 128; `-cpu rv64,v=on,vlen=256,vext_spec=v1.0`; `vlen` default 128, `elen` default 64, `rvv_ta_all_1s`/`rvv_ma_all_1s` default false [S39]; VLEN must be a power of two in 128..1024 [S40][S49]. `[E]` `csrr a0,vlenb` then exit gives 16 (`max`), 32 (`vlen=256`), 64 (`vlen=512`).

Rule: QEMU for functional correctness across VLENs/policies and instruction counts; never quote its wall-clock or `rdcycle`. Performance claims need real hardware.

## 16. Intrinsics bridge and reading

Intrinsics (`rvv-intrinsic-doc`): default policy is tail-agnostic + mask-agnostic; suffixes `_tu`, `_m`, `_tum`, `_mu`, `_tumu` select policy; `vsetvl*`/`vsetvlmax` intrinsics return `vl`/VLMAX but the real `vl` is a runtime value; feature test `__riscv_v_intrinsic` [S44]. RVV version macro `__riscv_v` [S21]. Live sources: `riscv-isa-manual/src/unpriv`, `riscv-optimization-guide.riseproject.dev`, `riscv-isa-manual/src/profiles`, `github.com/riscv-non-isa/rvv-intrinsic-doc`, `docs.kernel.org/arch/riscv/vector.html`.

## 17. Floating point and multiply-add

| Op | Form |
|---|---|
| `vfadd/vfsub/vfmul.vv\|.vf` | element-wise; `.vf` takes the scalar from an `f` register [S53] |
| `vfmacc.vv vd,vs1,vs2` / `.vf vd,rs1,vs2` | `vd[i] = vs1[i]*vs2[i] + vd[i]` (fused, overwrites the addend) [S53] |
| `vfmadd` | `vd[i] = vs1[i]*vd[i] + vs2[i]` (overwrites a multiplicand); `vfnmacc/vfmsac/vfnmsac/vfnmadd/vfmsub/vfnmsub` are the sign variants [S53] |
| `vmacc.vv vd,vs1,vs2` (integer) | `vd[i] = vs1[i]*vs2[i] + vd[i]`, low half of the product [S54]; `vmadd` and `vnmsub` overwrite a multiplicand, `vnmsac` the addend (negated product) [S54] |
| `vfmv.f.s rd,vs2` / `vfmv.s.f vd,rs1` | element 0 <-> `f` register; `vfmv.f.s` runs even at `vl=0` [S54] |

FP vector instructions need the scalar FP extension for that width (`vf_requires_vx`) [S53]; `fcvt.w.s`/`fmv.x.w` bring results to the integer side `[E]`. Operand order: multiplicands `vs1`, `vs2`, accumulator `vd`.

Reductions: "`vfredosum` ... must sum the floating-point values in element order, starting with the scalar in `vs1[0]`", i.e. `vd[0] = (((vs1[0] + vs2[0]) + vs2[1]) + ...) + vs2[vl-1]`; `vfredusum` need only be "equivalent to a reduction tree composed of binary operator nodes" whose shape "must be deterministic for a given value in vtype and vl". The spec notes "The ordered reduction supports compiler auto-vectorization, while the unordered FP sum allows for faster implementations", and that `vfredosum` is a valid implementation of `vfredusum` [S53]. Use `vfredosum` when the result must equal the scalar loop; use `vfredusum` otherwise. Float `+` is not associative: `vfredusum` results can differ between cores and VLENs.

Dot product shape: keep per-lane partial sums in a vector accumulator across the strip-mined loop, reduce once at the end. The accumulator update needs **`tu`**: in the last, shorter strip, `ta` may overwrite the lanes past `vl` and destroy their partial sums [S6]. Reduction runs at `vl=VLMAX` with a `+0.0` seed (all-zero bits). The program also shows what "ordered" pins down: summing `2^24, 1, 1, 1` in element order stays at `2^24` (each `+1` rounds away), whereas the tree `(2^24+1)+(1+1)` would give `2^24+2`; `vfredusum` may return either.

```asm
# check: run exit=0 march=rv64gcv_zba_zbb_zbs cpu=max,rvv_ta_all_1s=on,rvv_ma_all_1s=on
.option norelax
.globl _start
.data
.balign 16
x: .float 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11
y: .float 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
alpha: .float 2.0
v: .float 16777216.0, 1.0, 1.0, 1.0  # 2^24: adding 1.0 to it alone rounds back to 2^24
.text
axpy:                                # a0=n a1=x a2=y fa0=alpha: y[i] += alpha * x[i]
1:
  vsetvli t0, a0, e32, m1, ta, ma
  vle32.v v8, (a1)
  vle32.v v9, (a2)
  vfmacc.vf v9, fa0, v8              # v9 = fa0 * v8 + v9
  vse32.v v9, (a2)
  sh2add a1, t0, a1
  sh2add a2, t0, a2
  sub a0, a0, t0
  bnez a0, 1b
  ret
dot:                                 # a0=n a1=x a2=y -> fa0 = sum x[i]*y[i]
  vsetvli t0, x0, e32, m1, ta, ma
  vmv.v.i v1, 0                      # per-lane partial sums, all VLMAX lanes
1:
  vsetvli t0, a0, e32, m1, tu, ma    # tu: lanes >= vl keep their partial sums
  vle32.v v8, (a1)
  vle32.v v9, (a2)
  vfmacc.vv v1, v8, v9
  sh2add a1, t0, a1
  sh2add a2, t0, a2
  sub a0, a0, t0
  bnez a0, 1b
  vsetvli t0, x0, e32, m1, ta, ma
  vmv.s.x v2, x0                     # scalar seed +0.0f
  vfredusum.vs v2, v1, v2
  vfmv.f.s fa0, v2
  ret
_start:
  la t0, alpha
  flw fa0, 0(t0)
  li a0, 11
  la a1, x
  la a2, y
  call axpy                          # y[i] = 2*x[i] + 1 = 3, 5, ..., 23
  li a0, 11
  la a1, x
  la a2, y
  call dot                           # 2*(1+4+...+121) + (1+...+11) = 1078
  fcvt.w.s a0, fa0
  li t0, 1078
  bne a0, t0, fail
  vsetivli x0, 4, e32, m1, ta, ma
  la t0, v
  vle32.v v8, (t0)
  vmv.s.x v1, x0
  vfredosum.vs v2, v8, v1            # (((0 + 2^24) + 1) + 1) + 1, rounded at each step
  vfmv.f.s fa0, v2
  fmv.x.w t1, fa0
  li t2, 0x4b800000                  # 2^24 as binary32
  bne t1, t2, fail
                                     # the tree (2^24 + 1) + (1 + 1) would give 2^24 + 2
  vmv.v.i v8, 3                      # integer vmacc: v10 = 4*3 + 5
  vmv.v.i v9, 4
  vmv.v.i v10, 5
  vmacc.vv v10, v9, v8
  vmv.x.s t1, v10
  li t2, 17
  bne t1, t2, fail
  li a0, 0
  j exit
fail:
  li a0, 1
exit:
  li a7, 93
  ecall
```

`[E]` Control: with `ta` instead of `tu` in `dot` the program exits 1 under `rvv_ta_all_1s=on` (and 0 under plain `-cpu max`, which hides the bug). Passes at VLEN 256/1024.

## 18. Permutation: slides, gather, compress

| Instruction | Semantics | Overlap rule (encoding reserved if violated) |
|---|---|---|
| `vslideup.vi/.vx vd,vs2,off` | `vd[i+off] = vs2[i]`; elements below `min(vl,off)` unchanged, those from `vl` on follow the tail policy [S55] | "The destination vector register group for vslideup cannot overlap the source vector register group" [S55] |
| `vslidedown.vi/.vx vd,vs2,off` | `vd[i] = vs2[i+off]`; sources at `i+off >= VLMAX` read 0, those between `vl` and `VLMAX` read the register as it is [S55] | none: `vd == vs2` is fine |
| `vslide1up/down.vx`, `vfslide1up/down.vf` | slide by one, insert a scalar at the vacated end [S55] | `vslide1up` (and `vfslide1up`, "defined analogously"): vd must not overlap vs2 [S55] |
| `vrgather.vv vd,vs2,vs1` | `vd[i] = (vs1[i] >= VLMAX) ? 0 : vs2[vs1[i]]`, indices unsigned, source readable at any index < VLMAX regardless of `vl` [S56] | "For any vrgather instruction, the destination vector register group cannot overlap with the source vector register groups" (`vs2` and `vs1`) [S56] |
| `vrgather.vx/.vi` | splat one element: `vd[i] = vs2[x]` [S56] | same |
| `vrgatherei16.vv` | data at SEW, indices EEW=16 (needed for SEW=8 beyond 256 elements) [S56] | same |
| `vcompress.vm vd,vs2,vs1` | pack the `vs2` elements whose `vs1` mask bit is set into the start of `vd`; the rest is tail [S57] | "cannot overlap the source vector register group or the source mask register"; always unmasked; `vstart != 0` raises illegal-instruction [S57] |
| `vid.v vd` | `vd[i] = i`; `vs2` field must be `v0` (always so as assembled) [S58] | |

- Offsets are unsigned, zero-extended; the slide offset is not truncated to SEW [S55]. Slides and gathers may read past `vl`; the spec note says the policy is to "return the value 0 when the index is greater than VLMAX" [S55] (the normative slidedown table and the gather text say `>= VLMAX`). Source elements between `vl` and VLMAX are read as they are, so results derived from them depend on VLEN and on old register contents: do not use them.
- `vrsub.vx vd,vs2,rs1` gives `vd[i] = x[rs1] - vs2[i]`, so `vid.v` + `vrsub.vx` with `rs1 = vl-1` yields the reverse index vector `vl-1-i` [S58].
- `[E]` The assembler accepts overlapping operands; QEMU 8.2.2 raises SIGILL (exit 132) for `vrgather.vv v8,v8,v10`, `vrgather.vv v10,v8,v10`, `vslideup.vi v8,v8,1` and `vcompress.vm v8,v8,v0`, and runs `vslidedown.vi v8,v8,1` and `vrgather.vv v9,v8,v10`.

Reverse an array (strip-mined from the end of the source), `vslideup` with the first element kept, `vslidedown` in place, and compress:

```asm
# check: run exit=0
.option norelax
.globl _start
.data
.balign 16
src: .word 3, 8, 1, 9, 5, 7, 2, 6, 4, 10, 0
.bss
.balign 16
dst: .space 44
.text
reverse:                             # a0=dst a1=src a2=n: dst[i] = src[n-1-i]
  sh2add a3, a2, a1                  # a3 = end of src
1:
  vsetvli t0, a2, e32, m1, ta, ma
  slli t1, t0, 2
  sub a3, a3, t1                     # chunk = src[n-i-vl .. n-i-1], read from the end
  vle32.v v8, (a3)
  vid.v v10                          # 0 1 2 ...
  addi t2, t0, -1
  vrsub.vx v10, v10, t2              # vl-1-i: reverses within this chunk
  vrgather.vv v12, v8, v10           # vd, vs2 and vs1 may not overlap
  vse32.v v12, (a0)
  add a0, a0, t1
  sub a2, a2, t0
  bnez a2, 1b
  ret
_start:
  la a0, dst
  la a1, src
  li a2, 11
  call reverse                       # dst = 0 10 4 6 2 7 5 9 1 8 3
  la t0, dst
  la t1, src
  addi t1, t1, 40                    # &src[10]
  li t3, 11
2:
  lw t4, 0(t0)
  lw t5, 0(t1)
  bne t4, t5, fail                   # dst[i] == src[10-i] for every i
  addi t0, t0, 4
  addi t1, t1, -4
  addi t3, t3, -1
  bnez t3, 2b
  vsetivli x0, 4, e32, m1, ta, ma
  la t0, src
  vle32.v v8, (t0)                   # 3 8 1 9
  vmv.v.i v9, 7
  vslideup.vi v9, v8, 1              # v9 = 7 3 8 1: element 0 unchanged (vd must not overlap vs2)
  la t3, dst
  vse32.v v9, (t3)
  lw t1, 0(t3)
  li t2, 7
  bne t1, t2, fail                   # v9[0] kept
  lw t1, 4(t3)
  li t2, 3
  bne t1, t2, fail                   # v9[1] = v8[0]
  lw t1, 12(t3)
  li t2, 1
  bne t1, t2, fail                   # v9[3] = v8[2]
  vslidedown.vi v9, v8, 1            # v9 = 8 1 9 x: x is read from past vl, do not use it
  vslidedown.vi v9, v9, 1            # vd == vs2 is allowed: 1 9 x x
  vmv.x.s t1, v9
  li t2, 1
  bne t1, t2, fail
  vsetivli x0, 8, e32, m2, ta, ma    # vcompress: pack the elements > 5 of 3 8 1 9 5 7 2 6
  vle32.v v8, (t0)
  vmsgt.vi v0, v8, 5                 # mask 0 1 0 1 0 1 0 1
  vcpop.m t1, v0
  li t2, 4
  bne t1, t2, fail
  vcompress.vm v12, v8, v0           # v12 = 8 9 7 6 ...; vd overlaps neither vs2 nor the mask
  vsetivli x0, 4, e32, m2, ta, ma
  vmv.s.x v4, x0
  vredsum.vs v4, v12, v4
  vmv.x.s t1, v4
  li t2, 30
  bne t1, t2, fail                   # 8 + 9 + 7 + 6
  li a0, 0
  j exit
fail:
  li a0, 1
exit:
  li a7, 93
  ecall
```

`[E]` Mutations that exit 1: dropping the `vrsub`, using the gather result unpermuted, skipping the chunk-pointer step, `vslideup` offset 2 or 0 instead of 1, `vmsgt` threshold 4 instead of 5, zeroing `v12` after the compress. Passes at VLEN 256 (with `rvv_ta_all_1s`/`rvv_ma_all_1s`) and 1024.
