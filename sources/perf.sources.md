# Sources for references/vector-and-performance.md

Format: each entry has the exact page or file opened (URL), verbatim quotes (`Q<n>:` followed by the exact text to end of line; every quote lies within a single line of the fetched page/file), and the claim it supports. QEMU pages are the rendered HTML docs (text extracted); other entries are raw files. Linux/QEMU source entries pin the branch or tag named in the URL.

## S1
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zv.adoc
Q1: The extlink:v[] extension, intended for application processors,
Q2: builds on ext:zve64d[] and imposes a minimum vector length of 128 bits.
Q3: include::vector-common.adoc[]
Claim: The current RVV text lives in the ISA manual: zv.adoc includes vector-common.adoc and v-st-ext.adoc; V builds on Zve64d with minimum VLEN 128.

## S2
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/v-st-ext.adoc
Q1: The V vector extension depends upon the Zvl128b and Zve64d extensions.
Q2: The V vector extension has precise traps.
Q3: The V extension depends upon the F and D
Claim: V requires Zvl128b (VLEN >= 128, the only VLEN guarantee), Zve64d, F and D, and has precise traps.

## S3
URL: https://raw.githubusercontent.com/riscvarchive/riscv-v-spec/master/README.md
Q1: Working draft of the proposed RISC-V V vector extension.
Q2: has been frozen and at this time is undergoing public review.
Claim: riscvarchive/riscv-v-spec is the pre-ratification working draft repo; its README still says 1.0 is "undergoing public review" (stale), and the repo is archived (`gh api repos/riscvarchive/riscv-v-spec` -> archived true). The current text is the ISA manual (S1).

## S4
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: The vector extension adds 32 architectural vector registers,
Q2: | 0x008 | URW | csr:vstart[] | Vector start element index
Q3: | 0xC20 | URO | csr:vl[]     | Vector length
Q4: | 0xC21 | URO | csr:vtype[]  | Vector data type register
Q5: | 0xC22 | URO | csr:vlenb[]  | VLEN/8 (vector register length in bytes)
Q6: NOTE: In general, thread contexts with active vector state cannot be
Q7: migrated during execution between harts that have any difference in
Q8: | 0x009 | URW | csr:vxsat[]
Q9: | 0x00A | URW | csr:vxrm[]
Q10: | 0x00F | URW | csr:vcsr[]
Claim: 32 vector registers; CSR addresses/permissions of vstart, vl, vtype, vlenb; vector state cannot migrate between harts with different VLEN/ELEN.

## S5
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: file, and can only be updated by insn:vsetvli[], insn:vsetivli[], and insn:vsetvl[] instructions.
Q2: |   XLEN-1 | csr::[vill]  | Illegal value if set
Q3: |        7 | csr::[vma]   | Vector mask agnostic
Q4: |        6 | csr::[vta]   | Vector tail agnostic
Q5: |      5:3 | csr::[vsew]  | Selected element width (SEW) setting
Q6: |      2:0 | csr::[vlmul] | Vector register group multiplier (LMUL) setting
Q7: | 0 | 0 | 0 |    8
Q8: | 0 | 1 | 1 |   64
Q9: | 1 | X | X |   Reserved
Q10: | 1 | 0 | 1 |   1/8|     32  | VLEN/SEW/8 | `v` __n__ (single register in group)
Q11: | 0 | 1 | 1 |   8  |      4  | 8*VLEN/SEW | `v` __n__, ..., `v` __n__+7
Q12: The derived value VLMAX = LMUL*VLEN/SEW represents the maximum number
Q13: Implementations must support LMUL integer values of
Q14: with an odd-numbered vector register are reserved.
Q15: Mask registers are always contained in a single vector register,
Q16: In general, the requirement is to support LMUL {ge} SEW~MIN~/min(ELEN, VLEN),
Q17: SEW~MIN~ and LMUL * min(ELEN, VLEN), inclusive.
Q18: | 1 | 0 | 0 |   -  |     -   |     -      | reserved
Claim: vtype layout, vsew/vlmul encodings, VLMAX formula, register-group alignment rule (reserved otherwise), mask register is a single register, minimum fractional-LMUL/SEW support.

## S6
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: All systems must support all four options:
Q2: |   0   |   0   | undisturbed   | undisturbed
Q3: |   0   |   1   | undisturbed   | agnostic
Q4: |   1   |   0   | agnostic      | undisturbed
Q5: |   1   |   1   | agnostic      | agnostic
Q6: Mask destination tail elements are always treated as tail-agnostic,
Q7: elements in any vector destination operand can either retain the value
Q8: they previously held, or are overwritten with 1s.
Q9: simply execute all vector instructions using the undisturbed
Q10: The assembly syntax adds two mandatory flags to the insn:vsetvli[] instruction:
Q11: undisturbed or overwritten with 1s is not required to be deterministic
Claim: The four vta/vma combinations, agnostic means keep-or-all-ones, in-order cores may run undisturbed, mask tails always agnostic, ta/tu and ma/mu flags are mandatory.

## S7
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: If the csr::[vill] bit is set, then any attempt to execute a vector instruction
Q2: If the csr:vtype[] value is not supported by the implementation, then
Q3: the csr::[vill] bit is set in csr:vtype[], the remaining bits in csr:vtype[] are
Q4: NOTE: insn:vset*[] and whole register loads and stores do not depend
Claim: vill=1 makes vtype-dependent vector instructions illegal; unsupported vtype sets vill, zeroes other bits and vl; vset* and whole-register ops do not depend on vtype.

## S8
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: |  -     | !x0    | Value in `x[rs1]` | Normal strip mining
Q2: | !x0    |  x0    | ~0                | Set csr:vl[] to VLMAX
Q3: |  x0    |  x0    | Value in csr:vl[] register | Keep existing csr:vl[] (of course, csr:vtype[] may change)
Q4: Use of the instructions with a new SEW/LMUL ratio that would result in a change of VLMAX is reserved.
Q5: For the insn:vsetivli[] instruction, the AVL is encoded as a 5-bit
Q6: zero-extended immediate (0--31) in the _rs1_ field.
Q7: . csr:vl[] = AVL if `AVL {le} VLMAX`
Q8: . `ceil(AVL / 2) {le} vl {le} VLMAX` if `AVL < (2 * VLMAX)`
Q9: . csr:vl[] = VLMAX if `AVL {ge} (2 * VLMAX)`
Q10: . Deterministic on any given implementation for same input AVL and VLMAX values
Q11: The configuration-setting instructions do not depend on csr:vstart[];
Q12: takes a csr:vtype[] value from _rs2_ and can be used for context restore.
Q13: Use of the instructions is also reserved if csr::[vill] was 1 beforehand.
Claim: AVL encoding table, vl constraints, vsetivli uimm5 AVL, x0,x0 form reserved when VLMAX changes or when vill was 1 beforehand, vset* reset vstart, vsetvl for context restore.

## S9
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: The csr:vstart[] CSR is writable by unprivileged code, but non-zero
Q2: csr:vstart[] values may cause vector instructions to run substantially
Q3: slower on some implementations, so csr:vstart[] should not be used by
Q4: NOTE: All vector instructions, including insn:vset*[], reset the csr:vstart[]
Claim: vstart is writable from U-mode but non-zero values can be much slower; all vector instructions reset it.

## S10
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: The mask value used to control execution of a masked vector
Q2: instruction is always supplied by vector register `v0`.
Q3: The destination vector register group for a masked vector instruction
Q4: cannot overlap the source mask register (`v0`), unless the destination
Q5: that are masked off (inactive) never generate exceptions.
Q6: Vector loads and stores can be masked, and they only access memory or raise
Q7: * The _prestart_ elements are those whose element index is less than the
Q8:     inactive(x) = body(x) && !mask(x)
Q9: NOTE: As a consequence, when csr:vl[]=0, no elements, including agnostic
Q10: Instructions that write an `x` register or `f` register
Q11: do so even when csr:vstart[] {ge} csr:vl[], including when csr:vl[]=0.
Q12: vector register is being written with a mask value (e.g., compares)
Q13: or the scalar result of a reduction.  These instruction encodings are
Claim: Masking comes only from v0; masked-destination overlap rule; inactive elements never trap; masked memory ops only touch active elements; element classes; vl=0 updates no vector destination but scalar-writing instructions still run.

## S11
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: Vector unit-stride and constant-stride memory accesses do not
Q2: guarantee ordering between individual element accesses.
Q3: Negative and zero strides are supported.
Q4: When _rs2_=`x0`, then an implementation is allowed, but not required,
Q5: to perform fewer memory operations than the number of active elements,
Q6: When `rs2!=x0` and the value of `x[rs2]=0`, the implementation must
Q7: The vector offset operand is treated as a vector of byte-address
Q8: The indexed-ordered variants preserve element ordering on
Q9: The vector load/store segment instructions move multiple contiguous
Q10: | 0 | 0 | unit-stride       | VLE<EEW>
Q11: | 1 | 0 | constant-stride   | VLSE<EEW>
Claim: Memory addressing modes: unordered unit/strided, byte-offset indexed (not scaled), ordered vs unordered indexed, x0 stride semantics, segment loads.

## S12
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: [#norm:vector_ff_trigger]#The unit-stride fault-only-first load instructions are used to
Q2: If an element > 0 raises an exception, the corresponding trap is not taken, and the vector length csr:vl[] is reduced to the index of the element that would have raised an exception.
Q3: fewer than csr:vl[] elements and reduce csr:vl[] accordingly, but if csr:vstart[]=0 and
Q4: Constant-stride and scatter/gather fault-only-first
Q5: strlen example using unit-stride fault-only-first instruction
Claim: Fault-only-first semantics (trap only on element 0, otherwise trim vl, may trim without a fault, unit-stride only); the spec ships a strlen example.

## S13
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: These instructions load and store whole vector register groups.
Q2: NOTE: These instructions are intended to be used to save and restore
Q3: `evl`=NFIELDS*VLEN/EEW, regardless of current settings in csr:vtype[] and
Q4: the effective vector length is ``evl`` = ceil(csr:vl[]/8) (i.e. EMUL=1),
Q5: vl1r.v v3, (a0)       # Pseudoinstruction equal to vl1re8.v
Claim: Whole-register loads/stores ignore vl/vtype and are meant for spills/calls; mask load/store use evl=ceil(vl/8).

## S14
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: If an element accessed by a vector memory instruction is not naturally
Q2: Support for misaligned vector memory accesses is independent of an
Claim: Vector misaligned accesses are either transferred or trap per element, and are independent of scalar misaligned support.

## S15
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: operations where the destination vector register group has EEW=2*SEW
Q2: register group specified by `vs2` with EEW/EMUL=2*SEW/2*LMUL to a vector register
Q3: NOTE: Compare operations that set a mask register are also
Q4: A destination vector register group can overlap a source vector register
Q5: - The destination EEW equals the source EEW.
Q6: When source and destination registers overlap and have different EEW, the
Q7: instruction is mask- and tail-agnostic, regardless of the setting of the
Q8: The largest vector register group used by an instruction can not be
Q9: A vector register cannot be used to provide source operands with more
Claim: Widening/narrowing EEW/EMUL rules, EMUL<=8 limit, overlap rules, agnostic forced on mixed-EEW overlap, one EEW per source register.

## S16
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: from the reduction, but the scalar operand is always included
Q2: If csr:vl[]=0, no operation is performed and the destination register is
Q3: illegal-instruction exception if csr:vstart[] is non-zero.#
Q4: Overflows wrap around on arithmetic sums.#
Q5: The unsigned insn:vwredsumu.vs[] instruction zero-extends the SEW-wide
Q6: NOTE: The ordered reduction supports compiler auto-vectorization, while
Q7: the unordered FP sum allows for faster implementations.
Q8: The reduction tree structure must be deterministic for a given value
Q9: For both insn:vwredsumu.vs[] and insn:vwredsum.vs[], overflows wrap around.#
Claim: Reduction semantics: scalar operand in element 0, inactive elements excluded, vl=0 leaves vd, vstart!=0 traps, widening sums wrap, ordered vs unordered FP sums.

## S17
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: implementations may choose to fuse these two instructions into a single
Q2: can be reused across multiple instructions, reducing the static and
Claim: The spec says vset* + vector instruction may be fused and that vl/vtype should be reused across instructions.

## S18
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: NOTE: It is recommended that at reset, csr:vtype[vill] is set, the
Q2: remaining bits in csr:vtype[] are zero, and csr:vl[] is set to zero.
Claim: Recommended reset state: vill set, vl = 0.

## S19
URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
Q1: | v0-v31  |              | Temporary registers          | No
Q2: | vl      |              | Vector length                | No
Q3: | vtype   |              | Vector data type register    | No
Q4: The `vxrm` and `vxsat` fields of `vcsr` are not preserved across calls and their
Q5: Procedures may assume that `vstart` is zero upon entry. Procedures may assume
Q6: that `vstart` is zero upon return from a procedure call.
Q7: NOTE: Vector registers are not used for passing arguments or return values in this
Q8: | v1-v7   |              | Callee-saved registers       | Yes
Q9: | v24-v31 |              | Callee-saved registers       | Yes
Q10: | v8-v23  |              | Argument registers           | No
Q11: marked with `STO_RISCV_VARIANT_CC`, see <<Dynamic Linking>> for the meaning of
Q12: | v0      |              | Argument register            | No
Claim: psABI: all vector registers and vl/vtype/vxrm/vxsat are caller-saved in the standard CC; vstart is zero at call boundaries; the variant CC makes v1-v7 and v24-v31 callee-saved and passes arguments in v0/v8-v23.

## S20
URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/vector.rst
Q1: As indicated by version 1.0 of the V extension [1], vector registers are
Q2: clobbered by system calls.
Q3: * prctl(PR_RISCV_V_SET_CONTROL, unsigned long arg)
Q4: * /proc/sys/abi/riscv_v_default_allow
Q5: * :c:macro:`PR_RISCV_V_VSTATE_CTRL_OFF`: Disallow Vector. Executing Vector
Q6: instructions under such condition will trap and casuse the termination of the thread.
Q7: not able to turn off Vector once it has been enabled. The prctl() call
Claim: Linux: vector registers are clobbered by system calls; V can be disabled per thread via prctl or system-wide via /proc/sys/abi/riscv_v_default_allow, and V instructions then trap.

## S21
URL: https://gitlab.com/riseproject/riscv-optimization-guide/-/raw/main/riscv-optimization-guide.adoc
Q1: Consequently, this document assumes a VLEN of >= 128 and does not consider optimizations for smaller VLENs.
Q2: For benchmarking purposes, using vector length specific code is strongly recommended.
Q3: One common technique to write fully generic and performant code is to dispatch to multiple implementations based on the dynamic value of the vlenb CSR, at the expense of additional code size.
Q4: Use only immediate VTYPE encodings, vsetvli and vsetivli. The vsetvl instruction should be reserved for context-restoring type operations.
Q5: Undisturbed modes for masks and tails require the hardware to read the destination register before writing back only the active elements.
Q6: If one only cares about the leading elements, using VL to restrict computation to those leading elements is likely more performant than using masking to restrict computation to those leading elements.
Q7: Use v[f]merge instructions rather than unpredictable data-based branches.
Q8: As a preference, use registers other than v0 for non-mask values.
Q9: Prefer .vi, .vx and .vf variants over .vv variants when vector register pressure is high.
Q10: Use vmv1r.v (and variants) to perform whole register copies, ignoring predication. Use vmv.v.v to perform register moves while respecting inactive lanes.
Q11: Prefer vmv.v.i vd, 0 to zero a vector register.
Q12: Signed 12 bit constants can be materialized with a single ADDI instruction.
Q13: using a constant pool and a load is better than using the full 6 or 8 (if no temporary registers are to be used) instruction sequences required to materialize a 64 bit value.
Q14: Zero can be folded into any instruction with a register operand.
Q15: In particular, scalar loads and stores support reg+imm12 addressing and this should be used aggressively.
Q16: Use the assembler MV mnemonic, which translates to ADDI rd, rs1, 0, to copy values from one register to another.
Q17: Where available, these operations can reduce pressure on the branch predictor, at the cost of a longer critical path.
Q18: but examine particular hot instances carefully.
Q19: For a cpu that supports fast misaligned memory accesses, wider load/store would be more profitable regardless of the data alignment.
Q20: Use canonical NOPs, NOP ( ADDI X0, X0, 0 ) and C.NOP ( C.ADDI X0, 0 ), to add padding within a function.
Q21: Prefer instructions with static round modes where possible.
Q22: Unfortunately, most vector operations do not have static round mode overrides, so vector code is more sensitive to FRM pressure.
Q23: When tail- and mask-agnostic configurations are passed to vsetvli, the VILL bit in the VTYPE register will be set, thereby indicating an unsupported revision.
Q24: as the HWCAP mechanism only confirms vector extension presence without version differentiation
Q25: Determining the supported RVV version solely at compile time should be avoided.
Q26: The compile-time macro indicating the RVV version when 'v' is included in 'march' is `__riscv_v`.
Q27: Where available riscv_hwprobe is preferable to using HWCAP as:
Q28: (riscv_hwprobe was added in 6.4 whereas support for the aforementioned extensions was added in 6.5)
Q29: The `__NR_riscv_hwprobe` constant is defined to be 258.
Q30: sh2add a0, t0, a0
Q31: issue one call to vsetvli setting VL to the size of the vector data path width, rather than issuing separate vsetvli calls for each vector length.
Q32: Use the canonical illegal instruction ( either 2 or 4 bytes of zeros depending on whether the C extension is supported ) to add padding between functions.
Q33: The above shift example is for a 32-bit system. The shift amount for a 64-bit target will be 52 in this case.
Claim: RISC-V Optimization Guide (live location gitlab.com/riseproject, rendered at riscv-optimization-guide.riseproject.dev; the rendered page was also grepped for Q3, Q4, Q6, Q7, Q18, Q28 and the two additions): vector, scalar-integer, Zicond, alignment, hwprobe and RVV-detection recommendations. Q30 is an example in the guide, not advice.

## S23
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zicond.adoc
Q1: Moves zero to a register _rd_, if the condition _rs2_ is equal to zero, otherwise moves _rs1_ to _rd_.
Q2: Moves zero to a register _rd_, if the condition _rs2_ is nonzero, otherwise moves _rs1_ to _rd_.
Q3: .8+.^|2 insns
Q4: .4+.^|3 insns +
Q5: |*Conditional select, if non-zero* +
Claim: Zicond czero.eqz/czero.nez semantics; conditional add/sub/or/xor take 2 instructions, conditional select takes 3.

## S24
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zb.adoc
Q1: This instruction shifts _rs1_ to the left by 1 bit and adds it to _rs2_.
Q2: insn:zext.w[rd,rs1] {rightarrow} insn:add.uw[rd,rs1,zero]
Q3: Accordingly, if the input is 0, the output is XLEN, and if the least-significant bit of the input is a 1, the output is 0.
Q4: Shift left by 3 and add
Q5: Count leading zero bits
Q6: Count set bits
Q7: Byte-reverse register
Claim: Zba sh1add/sh2add/sh3add semantics ((rs1<<n)+rs2), zext.w = add.uw rd,rs,zero, ctz(0)=XLEN; instruction pages for clz/cpop/rev8.

## S25
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/rv32.adoc
Q1: is only pushed to enable macro-op fusion of the sequences:
Q2: insn:lui[ra,imm20]; insn:jalr[ra,imm12(ra)] and insn:auipc[ra,imm20]; insn:jalr[ra,imm12(ra)].
Claim: The base ISA return-address-stack hint scheme is chosen to enable macro-op fusion of lui+jalr and auipc+jalr call sequences.

## S26
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zb.adoc
Q1: using the following sequence: insn:neg[rD,rS] followed by insn:max[rD,rS,rD].
Q2: implementations that are so optimized can fuse them together.
Claim: The ISA manual suggests scheduling neg and max (abs) adjacent so optimized implementations can fuse them.

## S27
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/profiles/rva20.adoc
Q1: - extlink:zicntr[] Base counters and timers.
Q2: - extlink:zicclsm[] Misaligned loads and stores to main memory regions with both
Q3: RVA20U64 has one optional extension (ext:zihpm[]).
Q4: - extlink:za128rs[] Reservation sets must be contiguous, naturally aligned, and
Q5: - extlink:m[] Integer multiplication and division.
Q6: - extlink:ziccif[] Main memory regions with both the coherence and
Q7: - extlink:ziccrse[] Main memory regions with both the coherence and cacheability
Q8: - extlink:ziccamoa[] Main memory regions with both the coherence and
Q9: - extlink:c[] Compressed Instructions.
Q10: forms of memory access.  Even though mandated, misaligned loads and stores might
Claim: RVA20U64: RV64GC + Zicsr + Zicntr + Za128rs + Zicclsm etc.; Zihpm optional; no B, no V.

## S28
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/profiles/rva22.adoc
Q1: - extlink:b[] Bit-manipulation instructions.
Q2: NOTE: ext:zihpm[] was optional in RVA20U64.
Q3: - extlink:zihintpause[] Pause instruction.
Q4: - extlink:zic64b[] Cache blocks must be 64 bytes in size, naturally aligned
Q5: - extlink:zicbom[] Cache-Block Management Operations.
Q6: - extlink:zicbop[] Cache-Block Prefetch Operations.
Q7: - extlink:zicboz[] Cache-Block Zero Operations.
Q8: - extlink:zfhmin[] Scalar half-precision floating-point transfer and convert.
Q9: - extlink:zkt[] Data-independent execution time.
Q10: RVA22U64 has four profile options (ext:zfh[], ext:v[], ext:zkn[], ext:zks[]):
Q11: NOTE: Even though mandated, misaligned loads and stores might execute extremely
Q12: slowly. Standard software distributions should assume their existence only for
Q13: correctness, not for performance.
Q14: - extlink:za64rs[] Reservation sets must be contiguous, naturally aligned, and a
Claim: RVA22U64 mandates B, Zihpm, Zihintpause, Zic64b, Zicbom/p/z, Zfhmin, Zkt, Za64rs; V is an option; misaligned access is for correctness only.

## S29
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/profiles/rva23.adoc
Q1: The following mandatory extensions are new in RVA23U64:
Q2: - <<vector,**V**>> Vector extension.
Q3: NOTE: V was optional in RVA22U64.
Q4: - extlink:zvfhmin[] Vector minimal half-precision floating-point.
Q5: - extlink:zvbb[] Vector basic bit-manipulation instructions.
Q6: - extlink:zvkt[] Vector data-independent execution latency.
Q7: - extlink:zihintntl[] Non-temporal locality hints.
Q8: - extlink:zicond[] Integer conditional operations.
Q9: - extlink:zimop[] may-be-operations.
Q10: - extlink:zcmop[] Compressed may-be-operations.
Q11: - extlink:zcb[] Additional compressed instructions.
Q12: - extlink:zfa[] Additional floating-point instructions.
Q13: - extlink:zawrs[] Wait-on-reservation-set instructions.
Q14: - extlink:b[] Bit-manipulation instructions.
Q15: - extlink:zihpm[] Hardware performance counters.
Q16: - extlink:zvkng[] Vector crypto NIST algorithms with GCM.
Q17: - extlink:zvbc[] Vector carryless multiplication.
Q18: - extlink:zvfbfwma[] Vector BF16 widening mul-add.
Q19: - <<sec:pm-exts,**Supm**>> Pointer masking, with the execution environment
Q20: - extlink:zvksg[] Vector crypto ShangMi algorithms with GCM.
Q21: - extlink:zabha[] Byte and halfword atomic memory operations.
Q22: - extlink:zacas[] Compare-and-swap instructions.
Q23: - extlink:ziccamoc[] Main memory regions with both the coherence and
Q24: - extlink:zama16b[] Misaligned loads, stores and AMOs to main memory regions
Q25: - extlink:zbc[] Scalar carryless multiply.
Q26: - extlink:zicfilp[] Landing Pads.
Q27: - extlink:zicfiss[] Shadow Stack.
Q28: - extlink:zvfh[] Vector half-precision floating-point.
Q29: - extlink:zfbfmin[] Scalar BF16 converts.
Q30: - extlink:zvfbfmin[] Vector BF16 converts.
Claim: RVA23U64 makes V mandatory (with Zvfhmin, Zvbb, Zvkt) and adds Zicond, Zihintntl, Zimop, Zcmop, Zcb, Zfa, Zawrs, Supm; B and Zihpm mandatory; option lists.

## S30
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zicntr.adoc
Q1: The ext:zicntr[] standard extension comprises the first three of these
Q2: counters (csr:cycle[], csr:time[], and csr:instret[]), which have dedicated functions
Q3: Some execution environments might prohibit access to counters, for
Q4: insn:rdcycle[] is intended to return the number of cycles executed by the
Q5: which counts wall-clock real time that has passed from an arbitrary
Q6: environment should provide a means to determine the current rate
Q7: Instructions that cause synchronous exceptions, including insn:ecall[] and
Q8: insn:rdinstret[] pseudoinstructions read the full 64 bits of the csr:cycle[],
Claim: Zicntr: cycle/time/instret CSRs and rdcycle/rdtime/rdinstret semantics; environments may prohibit access; trapping instructions do not retire.

## S31
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zihpm.adoc
Q1: The implemented number and width of these additional counters, and the
Q2: unimplemented counter may cause an illegal-instruction exception or may
Claim: Zihpm counter count/width/events are platform specific; unimplemented counters may trap or read constant.

## S32
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/supervisor.adoc
Q1: When the CY, TM, IR, or HPM__n__ bit in the `scounteren` register is
Q2: clear, attempts to read the `cycle`, `time`, `instret`, or `hpmcountern`
Q3: register while executing in U-mode will cause an illegal-instruction
Q4: access a counter if the corresponding bits in `scounteren` and
Claim: U-mode counter reads trap unless both scounteren and mcounteren enable bits are set.

## S33
URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/admin-guide/sysctl/kernel.rst
Q1: perf_user_access (arm64 and riscv only)
Q2:   When set to 0, user space access is disabled.
Q3:   The default value is 1, user space can read performance monitor counter
Q4:   registers through perf, any direct access without perf intervention will trigger
Q5:   an illegal instruction.
Q6:   When set to 2, which enables legacy mode (user space has direct access to cycle
Q7:   Note that the time CSR is always directly accessible to all modes.
Claim: Linux riscv perf_user_access sysctl: default 1 (direct counter reads trap), 2 legacy direct cycle/instret, 0 off; time CSR always accessible.

## S34
URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-sbi-doc/master/src/ext-pmu.adoc
Q1: `hpmcounterX` CSRs. The SBI performance monitoring
Q2: unit (PMU) extension is an interface for supervisor-mode to configure and
Q3: 2. A typical Linux perf cite:[perf_linux] compatible
Claim: The SBI PMU extension gives S-mode a Linux-perf-compatible interface to hardware and firmware counters.

## S35
URL: https://www.qemu.org/docs/master/devel/tcg-icount.html
Q1: This feature is only available for system emulation
Q2: with cycle accurate emulation - QEMU does not attempt to emulate how
Q3: long an instruction would take on real hardware.
Claim: QEMU icount is not cycle accurate and is only available for system emulation.

## S36
URL: https://www.qemu.org/docs/master/about/emulation.html
Q1: Any QEMU binary with TCG support has plugins enabled by default.
Q2: This is a basic instruction level instrumentation which can count the
Q3: number of instructions executed on each core/thread:
Q4: $ qemu-aarch64 -plugin tests/plugin/libinsn.so \
Q5:  -d plugin ./tests/tcg/aarch64-linux-user/threadcount
Claim: Upstream QEMU provides TCG plugins (the insn plugin) to count executed instructions, also in linux-user mode.

## S37
URL: https://raw.githubusercontent.com/qemu/qemu/v8.2.2/target/riscv/csr.c
Q1: val = cpu_get_host_ticks();
Q2: *val = get_ticks(false);
Q3: [CSR_CYCLE]    = { "cycle",    ctr,    read_hpmcounter  },
Q4: [CSR_INSTRET]  = { "instret",  ctr,    read_hpmcounter  },
Claim: QEMU 8.2.2 user-mode: cycle and instret both use read_hpmcounter -> get_ticks -> cpu_get_host_ticks (host time, not instruction count).

## S38
URL: https://www.qemu.org/docs/master/user/main.html
Q1: Run the emulation with one guest instruction per translation block.
Claim: -one-insn-per-tb makes each guest instruction its own translation block (used with -d exec to count instructions).

## S39
URL: https://raw.githubusercontent.com/qemu/qemu/v8.2.2/target/riscv/cpu.c
Q1: DEFINE_PROP_UINT16("vlen", RISCVCPU, cfg.vlen, 128),
Q2: DEFINE_PROP_UINT16("elen", RISCVCPU, cfg.elen, 64),
Q3: DEFINE_PROP_BOOL("rvv_ta_all_1s", RISCVCPU, cfg.rvv_ta_all_1s, false),
Q4: DEFINE_PROP_BOOL("rvv_ma_all_1s", RISCVCPU, cfg.rvv_ma_all_1s, false),
Claim: QEMU 8.2.2 RISC-V CPU properties: vlen default 128, elen default 64, agnostic-as-all-1s knobs default off.

## S40
URL: https://raw.githubusercontent.com/qemu/qemu/v8.2.2/target/riscv/tcg/tcg-cpu.c
Q1: error_setg(errp, "Vector extension VLEN must be power of 2");
Q2: if (cfg->vlen > RV_VLEN_MAX || cfg->vlen < 128) {
Claim: QEMU 8.2.2 requires VLEN to be a power of two and within [128, RV_VLEN_MAX].

## S41
URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/hwprobe.rst
Q1: will be cleared to -1, and its value set to 0.
Q2: * :c:macro:`RISCV_HWPROBE_KEY_TIME_CSR_FREQ`: Frequency (in Hz) of `time CSR`.
Q3: * :c:macro:`RISCV_HWPROBE_KEY_MISALIGNED_SCALAR_PERF`: An enum value describing
Q4:   * :c:macro:`RISCV_HWPROBE_IMA_V`: The V extension is supported, as defined by
Q5:     long sys_riscv_hwprobe(struct riscv_hwprobe *pairs, size_t pair_count,
Claim: riscv_hwprobe: key/value pairs, unknown key is cleared to -1 with value 0, IMA_V and time-CSR-frequency and misaligned-performance keys exist.

## S43
URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/uabi.rst
Q1: Misaligned scalar accesses are supported in userspace, but they may perform
Q2: Misaligned vector accesses are only supported if the Zicclsm extension
Claim: Linux: misaligned scalar accesses work but may be slow; misaligned vector accesses are supported only with Zicclsm.

## S44
URL: https://raw.githubusercontent.com/riscv-non-isa/rvv-intrinsic-doc/main/doc/rvv-intrinsic-spec.adoc
Q1: the intrinsics have a default policy scheme of tail-agnostic and mask-agnostic
Q2: * `_tu` suffix: Represents an unmasked (`vm=1`) vector operation with tail-undisturbed (`vta=0`) policy
Q3: * `_tumu` suffix: Represents a masked (`vm=0`) vector operation with tail-undisturbed (`vta=0`), mask-undisturbed (`vma=0`) policy
Q4: The `__riscv_v_intrinsic` macro is the C macro to test the compiler's support for the RISC-V "V" extension intrinsics.
Q5: The `vsetvlmax` intrinsics return `VLMAX` when provided with the element width and LMUL in the intrinsic suffix.
Q6: * `_m` suffix: Represents a masked (`vm=0`) vector operation with tail-agnostic (`vta=1`), mask-agnostic (`vma=1`) policy
Q7: * `_tum` suffix: Represents a masked (`vm=0`) vector operation with tail-undisturbed (`vta=0`), mask-agnostic (`vma=1`) policy
Q8: * `_mu` suffix: Represents a masked (`vm=0`) vector operation with tail-agnostic (`vta=1`), mask-undisturbed (`vma=0`) policy
Claim: Intrinsics default to tail+mask agnostic, expose policy via _tu/_m/_tum/_mu/_tumu suffixes, vsetvlmax returns VLMAX, __riscv_v_intrinsic feature macro.

## S45
URL: https://raw.githubusercontent.com/qemu/qemu/v8.2.2/linux-user/syscall.c
Q1: static abi_long do_riscv_hwprobe(CPUArchState *cpu_env, abi_long arg1,
Q2: #define RISCV_HWPROBE_KEY_ZICBOZ_BLOCK_SIZE 6
Q3: __put_user(-1, &pair->key);
Claim: QEMU 8.2.2 linux-user implements the riscv_hwprobe syscall; the key defines stop at ZICBOZ_BLOCK_SIZE = 6 (keys 0-6), unknown keys get their key field set to -1, and IMA_EXT_0 reports only FD, C, V, Zba, Zbb, Zbs (no Zicond bit).

## S46
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zbb.adoc
Q1: |insn:andn[rd,rs1,rs2]
Q2: |insn:cpop[rd,rs]
Q3: |insn:min[rd,rs1,rs2]
Q4: insn:rev8[] reverses the byte-ordering of _rs_.
Q5: One use-case is string-processing functions, such as `strlen` and `strcpy`, which can use insn:orc.b[] to test for the terminating zero byte by counting the set bits in leading non-zero bytes in a word.
Q6: These instructions replace the generalized idioms insn:slli[rd,rs,(XLEN-<size>)] + insn:srai[rd,rd,(XLEN-<size>)] for sign extension of 8-bit and 16-bit quantities and insn:slli[] + insn:srli[] for zero extension of 16-bit quantities.
Q7: The rotate instructions were included to replace a common
Q8: four-instruction sequence to achieve the same effect (insn:neg[]; insn:sll[]/insn:srl[]; insn:srl[]/insn:sll[]; insn:or[])
Claim: Zbb contents and idioms: andn, cpop, min/max, rev8, orc.b for strlen, sext/zext, rotates.

## S47
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/b-st-ext.adoc
Q1: instructions provided by the extlink:zba[], extlink:zbb[], and extlink:zbs[]
Claim: The B extension is Zba + Zbb + Zbs.

## S48
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zba.adoc
Q1: The shift and add instructions do a left shift of 1, 2, or 3 because these are commonly found in real-world code and because they can be implemented with a minimal amount of additional hardware beyond that of the simple adder.
Q2: |insn:sh1add[rd,rs1,rs2]
Q3: |insn:slli.uw[rd,rs1,imm]
Claim: Zba contents: sh1add/sh2add/sh3add, .uw forms, slli.uw; rationale for shifts of 1, 2, 3.

## S49
URL: https://raw.githubusercontent.com/qemu/qemu/v8.2.2/target/riscv/cpu.h
Q1: #define RV_VLEN_MAX 1024
Claim: QEMU 8.2.2 maximum supported VLEN is 1024.

## S50
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/m-st-ext.adoc
Q1: Microarchitectures can then fuse these into a single multiply operation instead
Q2: Microarchitectures can then fuse these into a single divide operation instead of
Q3: code sequence is insn:mulh[rdh,rs1,rs2] followed by insn:mul[rdl,rs1,rs2].
Q4: and `rdh` cannot be the same as `rs1` or `rs2`.
Q5: recommended code sequence is insn:div[rdq,rs1,rs2] followed by rem[rdr,rs1,rs2].
Q6: insn:divu[] and insn:remu[] can also be used if appropriate. Note that `rdq` can
Q7: not be the same as `rs1` or `rs2`.
Claim: The ISA manual recommends mulh[s][u] rdh,rs1,rs2 followed by mul rdl,rs1,rs2 (same operand order, rdh not rs1/rs2) and div[u] rdq,rs1,rs2 followed by rem[u] rdr,rs1,rs2 (rdq not rs1/rs2) so that microarchitectures can fuse them.

## S51
URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/include/asm/vector.h
Q1: unsigned long vl, vtype_inval = 1UL << (BITS_PER_LONG - 1);
Q2: "vmv.v.i	v0, -1\n\t"
Q3: "vsetvl		%0, x0, %1\n\t"
Q4: "vsetvli	%0, x0, e8, m8, ta, ma\n\t"
Claim: Linux (master) discards the user vector state on a syscall (Q4 is the vsetvli at LMUL=8 that is in force for the four vmv.v.i, so each fills a whole 8-register group): __riscv_v_vstate_discard fills v0/v8/v16/v24 with ones and writes an illegal vtype (vill set) with vsetvl, so after an ecall vl is 0 and vtype.vill is 1 on such kernels (the discard runs when riscv_v_vstate_query says the task has V enabled; the kernel version that introduced it is `unverified`).

## S52
URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/traps.c
Q1: riscv_v_vstate_discard(regs);
Claim: The RISC-V syscall entry path (do_trap_ecall_u) calls riscv_v_vstate_discard(regs) before dispatching the syscall.

## S53
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: vfmacc.vv vd, vs1, vs2, vm    # vd[i] = (vs1[i] * vs2[i]) + vd[i]
Q2: vfmacc.vf vd, rs1, vs2, vm    # vd[i] = (f[rs1] * vs2[i]) + vd[i]
Q3: vfmadd.vv vd, vs1, vs2, vm    # vd[i] = (vs1[i] * vd[i]) + vs2[i]
Q4: [#norm:vfmacc_vfnmacc_vfmsac_vfnmsac_vfmadd_vfnmadd_vfmsub_vfnmsub_op]#All four varieties of fused multiply-add are provided, and in two
Q5: vfadd.vv vd, vs2, vs1, vm   # Vector-vector
Q6: vfmul.vv vd, vs2, vs1, vm   # Vector-vector
Q7: [#norm:vf_requires_vx]#Vector floating-point instructions require the presence of base scalar
Q8: vfredosum.vs vd, vs2, vs1, vm # Ordered sum
Q9: vfredusum.vs vd, vs2, vs1, vm # Unordered sum
Q10: [#norm:vfredosum_op]#The insn:vfredosum[] instruction must sum the floating-point values in
Q11: vd[0] = (((vs1[0] + vs2[0]) + vs2[1]) + ...) + vs2[vl-1]
Q12: NOTE: The ordered reduction supports compiler auto-vectorization, while
Q13: the unordered FP sum allows for faster implementations.
Q14: [#norm:vfredusum_op]#The implementation must produce a result equivalent to a reduction tree
Q15: composed of binary operator nodes, with the inputs being elements from
Q16: [#norm:vfredusum_redtree]#The reduction tree structure must be deterministic for a given value
Q17: NOTE: The insn:vfredosum[] instruction is a valid implementation of the
Q18: insn:vfredusum[] instruction.
Q19: vfsub.vv vd, vs2, vs1, vm   # Vector-vector
Claim: Vector FP ops (vfadd/vfmul/vfmacc/vfmadd) forms and operand roles; FP vector instructions need the scalar FP extension; vfredosum sums strictly in element order starting from vs1[0]; vfredusum only needs to match some reduction tree that is deterministic per (vtype, vl), so results may differ from the ordered sum and between implementations; vfredosum is a valid vfredusum implementation. (The 2^24 example in section 17 is [E], not from the spec.)

## S54
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: vmacc.vv vd, vs1, vs2, vm     # vd[i] = (vs1[i] * vs2[i]) + vd[i]
Q2: [#norm:vmacc_vnmsac_vmadd_vnmsub_op_lowhalf]#The low half of the product is added or subtracted from the third operand.#
Q3: vfmv.f.s rd, vs2  # f[rd] = vs2[0] (rs1=0)
Q4: NOTE: insn:vfmv.f.s[] performs its operation even if csr:vstart[] {ge} csr:vl[] or csr:vl[]=0.
Q5: vmadd.vv vd, vs1, vs2, vm     # vd[i] = (vs1[i] * vd[i]) + vs2[i]
Q6: vnmsac.vv vd, vs1, vs2, vm    # vd[i] = -(vs1[i] * vs2[i]) + vd[i]
Q7: vnmsub.vv vd, vs1, vs2, vm    # vd[i] = -(vs1[i] * vd[i]) + vs2[i]
Claim: Integer vmacc: vd = vs1*vs2 + vd (low half of the product; vd is the addend and the destination); vmadd overwrites a multiplicand (vd = vs1*vd + vs2), vnmsac is -(vs1*vs2) + vd, vnmsub is -(vs1*vd) + vs2. vfmv.f.s reads element 0 into an f register and runs even at vl=0.

## S55
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: vslideup.vi vd, vs2, uimm, vm       # vd[i+uimm] = vs2[i]
Q2: [#norm:vslideup_vreg_constr]#The destination vector register group for insn:vslideup[] cannot overlap
Q3: the source vector register group, otherwise the instruction encoding
Q4: vslidedown.vi vd, vs2, uimm, vm      # vd[i] = vs2[i+uimm]
Q5: VLMAX <= i+OFFSET           src[i] = 0
Q6: 0 <= i < min(vl, max(vstart, OFFSET))  Unchanged
Q7: [#norm:vslide1up-vx_vreg_constr]#The insn:vslide1up[] instruction requires that the destination vector
Q8: If XLEN > SEW, _OFFSET_ is _not_ truncated to SEW bits.
Q9: NOTE: Some instructions such as insn:vslidedown[] and insn:vrgather[] may read
Q10: general policy is to return the value 0 when the index is greater than
Q11: [#norm:vslide1up-vf_op]#The insn:vfslide1up[] instruction is defined analogously to insn:vslide1up[],
Q12: vslide1up.vx  vd, vs2, rs1, vm        # vd[0]=x[rs1], vd[i+1] = vs2[i]
Q13: 0 <= i+OFFSET < VLMAX   src[i] = vs2[i+OFFSET]
Claim: vslideup/vslidedown semantics; vslideup destination elements below OFFSET are unchanged and the destination group may not overlap the source group (reserved encoding); vslidedown has no such constraint, reads 0 from indices >= VLMAX, and may read past vl; vslide1up also forbids overlap and vfslide1up is "defined analogously" to it; offsets are unsigned and not truncated to SEW.

## S56
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: vrgather.vv vd, vs2, vs1, vm     # vd[i] = (vs1[i] >= VLMAX) ? 0 : vs2[vs1[i]];
Q2: vrgather.vx vd, vs2, rs1, vm  # vd[i] = (x[rs1] >= VLMAX) ? 0 : vs2[x[rs1]]
Q3: [#norm:vrgather_vrgatherei16_vreg_constr]#For any insn:vrgather[] instruction, the destination vector register group
Q4: cannot overlap with the source vector register groups, otherwise the
Q5: [#norm:vrgather_vrgatherei16_id_ge_vlmax]#If an element index is out of range ( `vs1[i]` {ge} VLMAX )
Q6: vector register group.  [#norm:vrgather_vrgatherei16_vs2_uint]#The index values in the second vector are
Q7: NOTE: When SEW=8, insn:vrgather.vv[] can only reference vector elements
Q8: 0-255.  The insn:vrgatherei16[] form can index 64K elements, and can also
Q9: treated as unsigned integers.#  [#norm:vrgather_vrgatherei16_vs_ignore_vl]#The source vector can be read at any
Q10: `vs2` but EEW=16 and EMUL = (16/SEW)*LMUL for the indices in `vs1`.#
Claim: vrgather.vv/.vx semantics (indices unsigned, out-of-range index yields 0); destination group may not overlap either source group (reserved encoding); SEW=8 vrgather.vv reaches only elements 0-255, vrgatherei16 indexes 64K elements; the source vector can be read at any index < VLMAX regardless of vl (Q9 ends mid-sentence, the text continues 'index < VLMAX regardless of csr:vl[].' on the next source line); vrgatherei16.vv uses SEW/LMUL for the data in vs2 and EEW=16 for the indices (Q10).

## S57
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: vcompress.vm vd, vs2, vs1  # Compress into vd elements of vs2 where vs1 is enabled
Q2: [#norm:vcompress_vreg_constr]#The destination vector register group cannot overlap the source vector
Q3: register group or the source mask register, otherwise the instruction
Q4: [#norm:vcompress_enc]#insn:vcompress[] is encoded as an unmasked instruction (`vm=1`).# [#norm:vcompress_masked_rsv]#The equivalent
Q5: csr:vstart[] of 0.#  [#norm:vcompress_vstart_n0_ill]#Executing a insn:vcompress[] instruction with a non-zero
Q6: csr:vstart[] raises an illegal-instruction exception.#
Claim: vcompress packs the vs2 elements whose vs1 mask bit is set into the start of vd; vd may not overlap vs2 or the mask register (reserved encoding); it is unmasked (the masked encoding is reserved); executing it with a non-zero vstart raises illegal-instruction.

## S58
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/vector-common.adoc
Q1: vid.v vd, vm  # Write element ID to destination.
Q2: [#norm:vid_op]#The insn:vid.v[] instruction writes each element's index to the
Q3: [#norm:vid_vs2_nv0_rsv]#The `vs2` field of the instruction must be set to `v0`, otherwise the
Q4: vrsub.vx vd, vs2, rs1, vm   # vd[i] = x[rs1] - vs2[i]
Claim: vid.v writes element indices 0..vl-1; vrsub.vx computes x[rs1] - vs2[i], so vid.v then vrsub.vx with rs1 = vl-1 gives the reversed index vector.

## S59
URL: https://raw.githubusercontent.com/torvalds/linux/v6.4/arch/riscv/include/uapi/asm/unistd.h
Q1: #define __NR_riscv_hwprobe (__NR_arch_specific_syscall + 14)
Claim: Linux v6.4 defines the riscv_hwprobe syscall number (the uapi hwprobe.h header is 404 at tag v6.3, `[E]` curl).

## S60
URL: https://raw.githubusercontent.com/torvalds/linux/v6.5/arch/riscv/include/uapi/asm/hwprobe.h
Q1: #define		RISCV_HWPROBE_IMA_V		(1 << 2)
Q2: #define		RISCV_HWPROBE_EXT_ZBA		(1 << 3)
Q3: #define		RISCV_HWPROBE_EXT_ZBB		(1 << 4)
Q4: #define		RISCV_HWPROBE_EXT_ZBS		(1 << 5)
Claim: Linux v6.5 hwprobe.h defines the IMA_V, EXT_ZBA, EXT_ZBB and EXT_ZBS bits of RISCV_HWPROBE_KEY_IMA_EXT_0; the same file at tag v6.4 has none of them (`[E]` grep).
