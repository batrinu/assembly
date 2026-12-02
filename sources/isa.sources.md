# ISA reference: sources

Format: one section per marker `[S<n>]` used in `../references/isa-rv64.md`. Each `URL:` is the exact URL opened (HTTP 200, fetched with a generic User-Agent, content identical on re-fetch). Each `QUOTE>` line is a verbatim substring of one line of that file, not necessarily the whole line (grep -F for the text after `QUOTE> `; the doc is raw text, so asciidoc/HTML markup is part of the quote). `Supports:` names the claim in the reference that the quotes back.
Tags in the reference: `[S<n>]` = backed by this file; `[E]` = proven by running GNU as/ld 2.42 and qemu-riscv64 8.2.2 (the adjacent `asm` block or text block is the proof, the checker re-runs the `asm` blocks); `unverified` = no source.
Not a source: blogs, cheat sheets, search-engine summaries (none used).

## S1

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/rv32.adoc

Supports: x0 reads as zero
QUOTE> [#norm:x0eq0]#Register `x0` is hardwired with all bits equal to 0.#

Supports: pc is a separate register
QUOTE> There is one additional unprivileged register: the program counter `pc`

Supports: ABI: x1 return address, x5 alternate link, x2 stack pointer
QUOTE> address for a call, with register `x5` available as an alternate link
QUOTE> register. The standard calling convention uses register `x2` as the

Supports: load with rd=x0 still faults / has side effects
QUOTE> [#norm:load_exc_x0]#Loads with a destination of
QUOTE> `x0` must still raise any exceptions and cause any other side effects

Supports: immediates sign-extended from bit 31; register fields at fixed positions
QUOTE> In the base ISA, immediates are always sign-extended,
QUOTE> The RISC-V ISA keeps the source (_rs1_ and _rs2_) and destination (_rd_)
QUOTE> registers at the same position in all formats to simplify decoding.

Supports: integer arithmetic wraps, no traps
QUOTE> [#norm:addi_overflow]#Arithmetic overflow is ignored and the result is simply the low XLEN bits of the result.#
QUOTE> [#norm:add_sub_overflow]#Overflows are ignored and the low XLEN bits of results are written to the destination _rd_.#

Supports: nop encoding; no delay slots
QUOTE> performance counters.# [#norm:nop_enc]#insn:nop[] is encoded as insn:addi[x0,x0,0].#
QUOTE> do _not_ have architecturally visible delay slots.#

Supports: slti/sltiu sign-extend the immediate first; sltiu rd,rs,1 is seqz
QUOTE> first sign-extended to XLEN bits then treated as an unsigned number).#
QUOTE> Note, insn:sltiu[rd,rs1,1] sets _rd_ to 1 if _rs1_ equals zero, otherwise

Supports: jal reach +-1 MiB, writes pc+4
QUOTE> form the jump target address.# Jumps can therefore target a {pm}1{nbsp}MiB range.
QUOTE> following the jump (`pc`+4) into register _rd_.#

Supports: jalr target = rs1 + sext(imm12) with bit 0 cleared; imm not scaled
QUOTE> sign-extended 12-bit I-immediate to the register _rs1_, then setting the
QUOTE> least-significant bit of the result to zero.#
QUOTE> Note that the insn:jalr[] instruction does not treat the 12-bit immediate as
QUOTE> multiples of 2 bytes, unlike the conditional branch instructions. This

Supports: conditional branch reach +-4 KiB
QUOTE> The conditional branch range is {pm}4{nbsp}KiB.

Supports: use jal x0 for unconditional jumps
QUOTE> Unlike some other architectures, the RISC-V jump (insn:jal[] with _rd_=`x0`)
QUOTE> instruction should always be used for unconditional branches instead of
QUOTE> a conditional branch instruction with an always-true condition. RISC-V

Supports: return-address-stack hints
QUOTE> address onto a return-address stack (RAS) only when _rd_ is `x1` or
QUOTE> |No |Yes |-- |Pop
QUOTE> |Yes |No |-- |Push
QUOTE> |Yes |Yes |No |Pop, then push
QUOTE> |Yes |Yes |Yes |Push

Supports: ecall/ebreak purposes; EEI defines ecall parameters
QUOTE> [#norm:ecall_service_request_op]#The insn:ecall[] instruction is used to make a service request to the execution environment.#
QUOTE> The EEI will define how parameters for the service request
QUOTE> [#norm:ebreak_debug_env_op]#The insn:ebreak[] instruction is used to return control to a debugging environment.#

Supports: misaligned-target exception rules; IALIGN=32 in base
QUOTE> The base ISA has IALIGN=32, meaning that instructions must be aligned on a four-byte boundary in memory.
QUOTE> This exception is reported on the branch or jump instruction, not on the target instruction.#
QUOTE> for a conditional branch that is not taken.#

Supports: load/store effective address, alignment
QUOTE> [#norm:ldst_ea]#The effective address is obtained by adding register _rs1_ to the
QUOTE> sign-extended 12-bit offset.#
QUOTE> naturally aligned shall not raise an address-misaligned exception.#
QUOTE> size of the access in bytes) have behavior dependent on the EEI.#

Supports: spec's overflow-check sequences (unsigned add, imm signed add, general signed add, add vs addw on RV64)
QUOTE> We did not include special instruction-set support for overflow checks
QUOTE> insn:add[t0,t1,t2]; insn:bltu[t0,t1,overflow].
QUOTE> insn:addi[t0,t1,+imm]; insn:blt[t0,t1,overflow]. This covers the common case
QUOTE> bne t3, t4, overflow
QUOTE> comparing the results of insn:add[] and insn:addw[] on the operands.

Supports: no condition codes; no conditional moves
QUOTE> MIPS R6), rather than use condition codes (x86, ARM, SPARC, PowerPC), or
QUOTE> We considered but did not include conditional moves or predicated

Supports: HINTs: state-free, rd=x0; fence.tso may be implemented as fence rw,rw
QUOTE> Like the insn:nop[] instruction, [#norm:hints_op]#HINTs do not change any architecturally
QUOTE> [#norm:hints_enc]#Most RV32I HINTs are encoded as integer computational instructions with
QUOTE> insn:fence.tso[] imposes, it is correct to ignore the _fm_ field and implement insn:fence.tso[] as

Supports: auipc rd,0 reads pc; jal +4 is a worse way
QUOTE> The current `pc` can be obtained by setting the U-immediate to 0. Although
QUOTE> a insn:jal[] +4 instruction could also be used to obtain the local `pc` (of the
QUOTE> simpler microarchitectures or pollute BTB structures in more complex

Supports: lui/auipc definitions
QUOTE> [#norm:auipc_op]#insn:auipc[] forms a 32-bit offset from
QUOTE> [#norm:lui_op]#insn:lui[] places the 32-bit U-immediate value into the

Supports: bgt/bgtu/ble/bleu are operand swaps; signed bounds check with one bltu; jal wider reach and no predictor pollution
QUOTE> Note, insn:bgt[], insn:bgtu[], insn:ble[], and insn:bleu[] can be synthesized by
QUOTE> Signed array bounds may be checked with a single insn:bltu[] instruction, since
QUOTE> any negative index will compare greater than any non-negative bound.
QUOTE> jumps are also `pc`-relative and support a much wider offset range than
QUOTE> branches, and will not pollute conditional-branch prediction tables.

Supports: semihosting triple must be 32-bit wide (keep out of compression)
QUOTE> Note that these three instructions must be 32-bit-wide instructions,

Supports: naturally aligned accesses are atomic; misaligned ones might not be
QUOTE> loads and stores are guaranteed to execute atomically#,
QUOTE> misaligned loads and stores might not, and hence require additional

## S2

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/rv64.adoc

Supports: *w ops ignore upper 32 input bits, sign-extend result
QUOTE> insn:*w[] instructions ignore the upper 32 bits of their inputs and always produce
QUOTE> 32-bit signed values, sign-extending them to 64 bits, i.e. bits XLEN-1

Supports: ABI sign-extends u32; u32<->i32 no-op; sltu/bltu order u32 only if sign-extended; logical ops preserve it
QUOTE> 32-bit scalar integer arguments and return values to 64 bits, including
QUOTE> those of unsigned type.
QUOTE> integer to a signed 64-bit integer. The 64-bit insn:sltu[] and unsigned
QUOTE> branch comparisons correctly order unsigned 32-bit integers when both
QUOTE> operations on 32-bit sign-extended integers preserve the sign-extension

Supports: addiw wraps at 32 bits; addiw rd,rs,0 = sext.w
QUOTE> 32 bits of the result sign-extended to 64 bits.# Note, insn:addiw[rd,rs1,0]
QUOTE> register _rd_ (assembler pseudoinstruction insn:sext.w[]).

Supports: shift amounts: 6 bits (RV64), *w forms 5 bits, imm[5]!=0 reserved
QUOTE> of the I-immediate field for RV64I. The right-shift type is encoded in
QUOTE> [#norm:slliw_srliw_sraiw_op]#insn:slliw[], insn:srliw[], and insn:sraiw[] are RV64I-only instructions that are analogously
QUOTE> results to 64 bits.# [#norm:slliw_srliw_sraiw_imm5_rsv]#insn:slliw[], insn:srliw[], and insn:sraiw[] encodings with
QUOTE> _imm[5]_{ne}0 are reserved.#
QUOTE> register _rs2_. [#norm:sll_srl_sra_shamt_rv64i]#In RV64I, only the low 6 bits of _rs2_ are considered
QUOTE> results to 64 bits. The shift amount is given by _rs2[4:0]_.

Supports: lui sign-extends its 32-bit result; auipc likewise
QUOTE> with zeros. The 32-bit result is sign-extended to 64 bits.#
QUOTE> address of the insn:auipc[] instruction, then places the result in register _rd_.#

Supports: lui/auipc+jalr/load reach
QUOTE> [−2^31^−2^11^, 2^31^−2^11^−1].

Supports: lw sign-extends, lwu zero-extends
QUOTE> [#norm:lw_op_rv64i]#The insn:lw[] instruction loads a 32-bit value from memory and sign-extends
QUOTE> [#norm:lwu_op]#The insn:lwu[] instruction, on the other hand, zero-extends the 32-bit value from

## S3

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/intro.adoc

Supports: 16-bit parcels, little-endian instruction storage
QUOTE> Instructions are stored in memory as a sequence of 16-bit little-endian
QUOTE> parcels, regardless of memory system endianness. Parcels forming one

Supports: IALIGN 32 in base, 16 with C; length encoding by low bits
QUOTE> IALIGN is 32 in the base ISA, but some ISA extensions, including
QUOTE> the compressed ISA extension, relax IALIGN to 16. IALIGN may not
QUOTE> instructions in the base ISA have their lowest two bits set to `11`. The
QUOTE> two bits equal to `00`, `01`, or `10`.

## S4

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/m-st-ext.adoc

Supports: mul/mulh operand-order rule for fusion
QUOTE> Note that the source register specifiers, `rs1` and `rs2`, must be in same order

Supports: div/rem by zero and signed overflow
QUOTE> in <<divby0>>. [#norm:div_by_zero]#The quotient of division by zero has all bits
QUOTE> set#, and [#norm:rem_by_zero]#the remainder of division by zero equals the dividend.#
QUOTE> by −1. The quotient of a signed division with overflow is
QUOTE> equal to the dividend, and the remainder is zero.# Unsigned division

Supports: division table rows
QUOTE> |Division by zero       |_x_     |0  |2^L^-1 |_x_ |−1      |_x_
QUOTE> |Overflow (signed only) |-2^L-1^ |−1 |--     |--  |-2^L-1^ |0

Supports: *w always sign-extend; rem sign follows dividend
QUOTE> operations.# [#norm:remw_remuw_result_sign]#Both insn:remw[] and insn:remuw[] always sign-extend the 32-bit result
QUOTE> provide the remainder of the corresponding division operation.# [#norm:rem_result_sign]#For insn:rem[],

Supports: mulw definition; div+rem fusion
QUOTE> [#norm:mulw_op]#insn:mulw[] is an RV64 instruction that multiplies the lower 32 bits of the
QUOTE> If both the quotient and remainder are required from the same division, the

Supports: div+rem fusion needs rdq != rs1,rs2; no trap on divide by zero, a single branch can be added
QUOTE> recommended code sequence is insn:div[rdq,rs1,rs2] followed by rem[rdr,rs1,rs2].
QUOTE> not be the same as `rs1` or `rs2`.
QUOTE> be added to each divide operation, and this branch instruction can be
QUOTE> sign-extended to 64 bits.# [#norm:remw_remuw_op]#insn:remw[] and insn:remuw[] are RV64 instructions that

Supports: divw/divuw quotient sign-extended to 64 bits
QUOTE> placing the 32-bit quotient in `rd`,

## S5

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/a-st-ext.adoc

Supports: A = Zalrsc + Zaamo
QUOTE> [#norm:A_comprises]#The ext:a[] extension comprises the extlink:zalrsc[] and extlink:zaamo[] extensions,

## S6

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zaamo.adoc

Supports: AMO semantics: rd gets old value; .w sign-extends and ignores rs2 upper half; .d RV64 only
QUOTE> value from the address in _rs1_, place the value into register _rd_,
QUOTE> can either operate on _doublewords_ (RV64 only) or _words_ in memory. For
QUOTE> RV64, 32-bit AMOs always sign-extend the value placed in _rd_, and

Supports: natural alignment, misaligned exceptions, PMA relaxation
QUOTE> [#norm:amo_alignment]#For AMOs, the ext:zaamo[] extension requires that the address held in _rs1_ be
QUOTE> is not naturally aligned, an address-misaligned exception or an
QUOTE> optionally relaxes this alignment requirement.

Supports: AMO operation list; rd=x0 discards
QUOTE> [#norm:amo_ops_supported]#The operations supported are swap, integer add, bitwise AND, bitwise OR,
QUOTE> discarded by writing to `x0`.

Supports: aq/rl semantics
QUOTE> provide release consistency semantics. [#norm:amo_release_consistency]#If the _aq_ bit is set, then no
QUOTE> the AMO in this RISC-V hart. Setting both the _aq_ and the _rl_ bit on
QUOTE> an AMO makes the sequence sequentially consistent, meaning that it

## S7

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zalrsc.adoc

Supports: lr sign-extends, reservation set; sc success writes zero, failure non-zero
QUOTE> sign-extended value in _rd_, and registers a _reservation set:_ a set of
QUOTE> if the reservation is still valid and the reservation set contains the
QUOTE> word in _rs2_ to memory, and it writes zero to _rd_.# [#norm:sc-w_failure]#If the insn:sc.w[] fails,
QUOTE> the instruction does not write to memory, and it writes a nonzero value

Supports: any sc invalidates reservation; .d RV64 only
QUOTE> [#norm:sc_reservation_invalidate]#Regardless of success or failure, executing an
QUOTE> insn:sc.w[] instruction invalidates any reservation held by this hart.# [#norm:lr_sc_rv64]#insn:lr.d[] and
QUOTE> insn:sc.d[] act analogously on doublewords and are only available on RV64. For
QUOTE> RV64, insn:lr.w[] and insn:sc.w[] sign-extend the value placed in _rd_.#

Supports: failure code: only assume non-zero; 1 = unspecified
QUOTE> [#norm:sc_failure_code]#The failure code with value 1 encodes an unspecified failure. Other
QUOTE> assume the failure code will be non-zero.#

Supports: natural alignment required
QUOTE> be naturally aligned to the size of the operand (i.e., eight-byte
QUOTE> address is not naturally aligned, an address-misaligned exception or an

Supports: sc pairs with most recent lr; intervening sc forces failure
QUOTE> recent insn:lr[] in program order.# [#norm:sc_success_conditions]#An insn:sc[] may succeed only if no store from
QUOTE> if there is another insn:sc[] (to any address) between the insn:lr[] and the insn:sc[] in

Supports: aq on lr = acquire, rl on sc = release; avoid lr.rl / sc.aq
QUOTE> _aq_ bit on the insn:lr[] instruction. The insn:lr[]/insn:sc[] sequence can be
QUOTE> given release semantics by setting the _rl_ bit on the insn:sc[] instruction.
QUOTE> Software should not set the _rl_ bit on an
QUOTE> insn:lr.rl[] and insn:sc.aq[] instructions are not guaranteed to provide any

Supports: constrained LR/SC loop rules
QUOTE> sequence in the case of failure, and must comprise at most 16
QUOTE> instructions placed sequentially in memory.#
QUOTE> ext:i[] or ext:e[] base instruction set, excluding loads, stores, backward jumps, taken backward
QUOTE> branches, insn:jalr[], insn:fence[], and insn:system[] instructions.#
QUOTE> [#norm:constrained_lrsc_compressed_allowed]#Compressed forms of the aforementioned ext:i[] or ext:e[] instructions in the
QUOTE> * [#norm:constrained_lrsc_retry_code]#The code to retry a failing insn:lr[]/insn:sc[] sequence can contain backwards jumps
QUOTE> * [#norm:lrsc_eventuality_region]#The insn:lr[] and insn:sc[] addresses must lie within a memory region with the
QUOTE> _insn:lr[]/insn:sc[] eventuality_ property.
QUOTE> * [#norm:lrsc_same_address_and_size]#The insn:sc[] must be to the same effective address and of the same data size

Supports: unconstrained sequences may never succeed; implementations may always fail them
QUOTE> attempts on some implementations, but might never succeed on other
QUOTE> on an unconstrained insn:lr[]/insn:sc[] sequence. Implementations are permitted to
QUOTE> unconditionally fail any unconstrained insn:lr[]/insn:sc[] sequence.

## S8

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/f-st-ext.adoc

Supports: F adds f0-f31 (FLEN=32) and fcsr; depends on Zicsr
QUOTE> `f0`{endash}``f31``, each 32 bits wide, i.e., FLEN=32.# The ext:f[] extension
QUOTE> operations.# [#norm:F_depends_Zicsr]#The ext:f[] extension depends on the
QUOTE> ext:zicsr[] extension.#

Supports: fcsr layout: frm bits 7:5, fflags bits 4:0, bits 31:8 reserved/preserved
QUOTE> (csr:fcsr[] bits 7{endash}5), zero-extended.#
QUOTE> Flags field (csr:fcsr[] bits 4{endash}0), zero-extended.#
QUOTE> Bits 31{endash}8 of the csr:fcsr[] are reserved for other standard extensions. If
QUOTE> preserve the contents of these bits.
QUOTE> insn:frflags[] and insn:fsflags[] are defined analogously for csr:fflags[].

Supports: rounding-mode encodings; 111 = dyn in rm field, reserved as frm; software should set rm=RNE on widening conversions
QUOTE> |000 |RNE |Round to Nearest, ties to Even
QUOTE> |001 |RTZ |Round towards Zero
QUOTE> |010 |RDN |Round Down (towards −{inf})
QUOTE> |011 |RUP |Round Up (towards +{inf})
QUOTE> |100 |RMM |Round to Nearest, ties to Max Magnitude
QUOTE> |111 |DYN |In instruction's _rm_ field, selects dynamic rounding mode; In Rounding Mode register, _reserved_.
QUOTE> RNE (000) but implementations must treat the _rm_ field as usual (in
QUOTE> rounding mode when executed with a reserved rounding mode is _reserved_, including both static reserved rounding modes (101{endash}110) and dynamic reserved rounding modes (101{endash}111).# [#norm:roundingmode_unaffected_rm_decode]#Some instructions, including widening conversions, have the _rm_ field but are nevertheless mathematically unaffected by the rounding mode; software should set their _rm_ field to

Supports: flags are sticky, no trapping in base ISA; flag names
QUOTE> last reset by software, as shown in <<norm:fflags_enc>>#. The base
QUOTE> RISC-V ISA does not support generating a trap on the setting of a
QUOTE> |NV |Invalid Operation
QUOTE> |DZ |Divide by Zero

Supports: canonical NaN (single); results are canonical NaN
QUOTE> NaN, it is _the canonical NaN_.
QUOTE> `0x7fc00000`.

Supports: flw/fsw keep NaN payloads
QUOTE> insn:flw[] and insn:fsw[] do not modify the bits being transferred; in particular, the payloads of non-canonical NaNs are preserved.

Supports: fmin/fmax NaN and -0.0 rules
QUOTE> [#norm:fmin-s_fmax-s_zero_compare]#For the purposes of these instructions only, the value −0.0 is considered to be less than the value +0.0#.
QUOTE> [#norm:fmin-s_fmax-s_both_nan_input]#If both inputs are NaNs, the result is the canonical NaN#.
QUOTE> [#norm:fmin-s_fmax-s_one_nan_input]#If only one operand is a NaN, the result is the non-NaN operand#.
QUOTE> [#norm:fmin-s_fmax-s_signaling_nan_nv]#Signaling NaN inputs set the invalid operation exception flag, even when the result is not NaN#.

Supports: fused multiply-add family
QUOTE> insn:fmadd.s[] multiplies the values in _rs1_ and _rs2_, adds the value in
QUOTE> insn:fnmsub.s[] multiplies the values in _rs1_ and _rs2_, negates the product, adds the value in _rs3_, and writes the final result to _rd_. insn:fnmsub.s[] computes _−(rs1×rs2)+rs3_.
QUOTE> insn:fnmadd.s[] multiplies the values in _rs1_ and _rs2_, negates the product, subtracts the value in _rs3_, and writes the final result to _rd_. insn:fnmadd.s[] computes _−(rs1×rs2)−rs3_.
QUOTE> insn:fmsub.s[] multiplies the values in _rs1_ and _rs2_, subtracts the value in _rs3_, and writes the final result to _rd_. insn:fmsub.s[] computes

Supports: sign-injection: no flags, no NaN canonicalisation; fsgnj.s rx,ry,ry is fmv.s
QUOTE> exception flags, nor do they canonicalize NaNs#.
QUOTE> Note, insn:fsgnj.s[rx,ry,ry] moves _ry_ to _rx_ (assembler pseudoinstruction insn:fmv.s[rx,ry]);

Supports: fmv.x.w sign-extends bit 31 on RV64; bits not modified
QUOTE> _rd_. The bits are not modified in the transfer, and in particular, the
QUOTE> payloads of non-canonical NaNs are preserved. For RV64, the higher 32
QUOTE> floating-point number's sign bit#.

Supports: feq/flt/fle write 0/1; NaN signalling behaviour
QUOTE> condition holds, and 0 otherwise.
QUOTE> refers to as _signaling_ comparisons: that is, they set the invalid
QUOTE> operation exception flag if either input is NaN#.
QUOTE> the invalid operation exception flag if either input is a signaling NaN#.

Supports: fclass writes a 10-bit one-hot mask, no flags
QUOTE> _rs1_ and writes to integer register _rd_ a 10-bit mask that indicates
QUOTE> _rd_ are cleared. Note that exactly one bit in _rd_ will be set.
QUOTE> insn:fclass.s[] does not set the floating-point exception flags.

Supports: fcvt: W/WU sign-extend result on RV64; L/LU RV64-only; round per rm; fcvt.s.w rd,x0 = +0.0 no flags
QUOTE> XLEN>32, insn:fcvt.w.s[] and insn:fcvt.wu.s[] sign-extend the 32-bit result to the destination register width#.
QUOTE> [#norm:fcvt_long_float_rv64_only]#insn:fcvt.l.s[], insn:fcvt.lu.s[], insn:fcvt.s.l[], and insn:fcvt.s.lu[] are RV64-only instructions#.
QUOTE> instructions round according to the _rm_ field.# A floating-point
QUOTE> insn:fcvt.s.w[rd,x0], which will never set any exception flags.

Supports: fcvt saturation table
QUOTE> destination format, it is clipped to the nearest value and the invalid
QUOTE> |Minimum valid input (after rounding) |−2^31^ |0 |−2^63^ |0
QUOTE> |Maximum valid input (after rounding) |2^31^−1 |2^32^−1 |2^63^−1 |2^64^−1
QUOTE> |Output for out-of-range negative input |−2^31^ |0 |−2^63^ |0
QUOTE> |Output for -{inf} |−2^31^ |0 |−2^63^ |0
QUOTE> |Output for out-of-range positive input |2^31^−1 |2^32^−1 |2^63^−1 |2^64^−1
QUOTE> |Output for +{inf} or NaN |2^31^−1 |2^32^−1 |2^63^−1 |2^64^−1

Supports: flw/fsw (and fld/fsd) address with base + 12-bit signed byte offset
QUOTE> Floating-point loads and stores use the same base+offset addressing mode as the integer base ISAs, with a base address in register _rs1_ and a 12-bit signed byte offset. The insn:flw[] instruction loads a single-precision floating-point value from memory into floating-point register _rd_. insn:fsw[] stores a single-precision value from floating-point register _rs2_ to memory.

Supports: fclass mask bit assignment
QUOTE> |0 |_rs1_ is −{inf}.
QUOTE> |3 |_rs1_ is −0.
QUOTE> |4 |_rs1_ is +0.
QUOTE> |8 |_rs1_ is a signaling NaN.
QUOTE> |9 |_rs1_ is a quiet NaN.

Supports: fcvt.s.w rd,x0 = +0.0 without flags; all conversions round per rm
QUOTE> register can be initialized to floating-point positive zero using

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/images/wavedrom/float-fflags.edn

Supports: fflags bit positions (listed from bit 0 upward): NX=bit0, UF=bit1, OF=bit2, DZ=bit3, NV=bit4
QUOTE>   {bits: 1,  name: 'NX'},
QUOTE>   {bits: 1,  name: 'UF'},
QUOTE>   {bits: 1,  name: 'OF', attr: ['fcsr[4:0]']},
QUOTE>   {bits: 1,  name: 'DZ'},
QUOTE>   {bits: 1,  name: 'NV'},
## S9

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/d-st-ext.adoc

Supports: D widens f registers to FLEN=64; depends on F; canonical double NaN
QUOTE> depends on the ext:f[] extension.
QUOTE> `f0`{endash}``f31``, to 64 bits, i.e., FLEN=64.# The `f` registers can now hold
QUOTE> pattern `0x7ff8000000000000`.

Supports: NaN boxing rules
QUOTE> of narrower _n_-bit types, _n_<FLEN, are represented in the lower _n_ bits of an FLEN-bit NaN value, in a process termed NaN-boxing. The upper bits of a valid NaN-boxed value must be all 1s. Valid NaN-boxed _n_-bit values
QUOTE> transfer, _n_<FLEN, into the `f` registers will create a valid NaN-boxed
QUOTE> transfer the lower _n_ bits of the register ignoring the
QUOTE> correctly NaN-boxed, i.e., all upper FLEN-_n_ bits are 1. If
QUOTE> the input value, otherwise the input value is treated as an
QUOTE> _n_-bit canonical NaN.

Supports: fcvt.w[u].d sign-extend on RV64; L/LU RV64-only; fcvt.d.w exact; fcvt.s.d rounds, fcvt.d.s never
QUOTE> 32-bit result#. [#norm:fcvt_long_double_rv64_only]#insn:fcvt.l.d[], fcvt.lu.d[], fcvt.d.l[], and fcvt.d.lu[] are RV64-only instructions.#
QUOTE> inputs are the same as for insn:fcvt.w.s[], insn:fcvt.wu.s[], insn:fcvt.l.s[], and insn:fcvt.lu.s[]#.
QUOTE> produce an exact result and are unaffected by rounding mode.
QUOTE> destination#. [#norm:fcvt_float_rounding]#insn:fcvt.s.d[] rounds according to the _rm_ field; insn:fcvt.d.s[] will
QUOTE> never round#.

Supports: fmv.x.d / fmv.d.x (RV64 only), bits unmodified
QUOTE> For XLEN{ge}64 only, instructions are provided to move bit
QUOTE> insn:fmv.x.d[] and insn:fmv.d.x[] do not modify the bits being transferred; in

## S10

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zca.adoc

Supports: compression conditions
QUOTE> * the immediate or address offset is small, or
QUOTE> * one of the registers is the zero register (`x0`), the ABI link register
QUOTE> * the destination register and the first source register are identical, or
QUOTE> * the registers used are the 8 most popular ones.

Supports: 16-bit insns on any 16-bit boundary; none can raise misaligned exception
QUOTE> on any 16-bit boundary, i.e., IALIGN=16.# [#norm:Zca_no_misaligned]#With the addition of the ext:zca[]
QUOTE> extension, no instructions can raise instruction-address-misaligned

Supports: each Zca instruction expands to one base instruction; 8 registers x8-x15
QUOTE> ext:zca[] was designed under the constraint that each ext:zca[] instruction expands
QUOTE> correspond to registers `x8` to `x15`.# Note that there is a separate

Supports: stack-pointer loads/stores: zero-extended offset scaled by 4
QUOTE> an effective address by adding the _zero_-extended offset, scaled by 4,
QUOTE> to the stack pointer, `x2`. It expands to insn:lw[rd,offset(x2)].#

Supports: c.j reach
QUOTE> therefore target a {pm}2 KiB range. It expands to

Supports: c.beqz reach
QUOTE> It can therefore target a {pm}256 B range. insn:c.beqz[] takes the

Supports: c.jalr links pc+2, expands to jalr x1,0(rs1)
QUOTE> (`pc`+2) to the link register, `x1`. It expands to
QUOTE> insn:jalr[x1,0(rs1)].#

Supports: c.li; c.addiw; c.addi16sp
QUOTE> [#norm:c-li_op]#insn:c.li[] loads the sign-extended 6-bit immediate, _imm_, into register _rd_.
QUOTE> [#norm:c-addiw_op]#insn:c.addiw[] is an XLEN=64-only instruction that performs the same
QUOTE> zero for insn:c.addiw[], where this corresponds to insn:sext.w[rd].#
QUOTE> represent multiples of 16 in the range [-512, 496]. insn:c.addi16sp[] is used to

Supports: c.mv/c.add/c.nop/c.ebreak
QUOTE> [#norm:c-mv_op]#insn:c.mv[] copies the value in register _rs2_ into register _rd_. It expands
QUOTE> to register _rd_. It expands into insn:add[rd,rd,rs2].#
QUOTE> [#norm:c-addi_nop]#The code points with _rd_=`x0` encode the insn:c.nop[] instruction, of

Supports: all-zero 16-bit parcel is illegal
QUOTE> [#norm:Zca_illegal]#A 16-bit instruction with all bits zero is permanently reserved as an
QUOTE> illegal instruction.#

## S11

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/c-st-ext.adoc

Supports: C depends on Zca; on Zcd when D is present
QUOTE> [#norm:C_dep_Zca]#The ext:c[] extension depends upon the extlink:zca[] extension.#
QUOTE> [#norm:C_dep_Zcd]#If the ext:d[] extension is present, the ext:c[] extension additionally depends
QUOTE> upon the extlink:zcd[] extension.#

## S12

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zicsr.adoc

Supports: 4096 CSRs; 12-bit specifier in inst[31:20]; uimm 5-bit zero-extended; atomic read-modify-write
QUOTE> RISC-V defines a separate address space of 4096 Control and Status
QUOTE> All CSR instructions atomically read-modify-write a single CSR, whose
QUOTE> CSR specifier is encoded in the 12-bit _csr_ field of the instruction
QUOTE> held in bits 31-20. The immediate forms use a 5-bit zero-extended

Supports: csrrw/csrrs/csrrc semantics (rd = zero-extended old value)
QUOTE> The insn:csrrw[] (Atomic Read/Write CSR) instruction atomically swaps values in
QUOTE> zero-extends the value to XLEN bits, then writes it to integer register
QUOTE> of the CSR, zero-extends the value to XLEN bits, and writes it to
QUOTE> value of the CSR, zero-extends the value to XLEN bits, and writes it to

Supports: rs1=x0 / uimm=0 means no write; csrrw rs1=x0 writes zero; rd=x0 on csrrw means no read
QUOTE> For both insn:csrrs[] and insn:csrrc[], if _rs1_=`x0`, then the instruction will not
QUOTE> write to the CSR at all, and so shall not cause any of the side effects
QUOTE> A insn:csrrw[] with _rs1_=`x0` will attempt to write zero to the destination CSR.
QUOTE> insn:csrrwi[], if _rd_=`x0`, then the instruction shall not read the CSR and
QUOTE> |insn:csrrw[] |Yes |- |No |Yes
QUOTE> |insn:csrrw[] |No |- |Yes |Yes

Supports: CSR accesses weakly ordered; CSR space acts as weakly ordered I/O region
QUOTE> ordered by default, so other harts or devices may observe CSR accesses
QUOTE> Informally, the CSR space acts as a weakly ordered memory-mapped I/O

## S13

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zifencei.adoc

Supports: fence.i synchronises writes to instruction memory with fetches on the same hart
QUOTE> to instruction memory and instruction fetches on the same hart. Currently, this
QUOTE> streams. RISC-V does not guarantee that stores to instruction memory will be
QUOTE> made visible to instruction fetches on a RISC-V hart until that hart executes a

Supports: fence.i does not reach other harts
QUOTE> already visible to the same RISC-V hart. insn:fence.i[] does _not_ ensure that
QUOTE> other RISC-V harts' instruction fetches will observe the local hart's stores in
QUOTE> before requesting that all remote RISC-V harts execute a insn:fence.i[].
QUOTE> the insn:fence.i[] in program order before all instruction fetches that follow

## S14

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zicond.adoc

Supports: czero.eqz / czero.nez semantics
QUOTE> If _rs2_ contains the value zero, this instruction writes the value zero to _rd_.  Otherwise, this instruction copies the contents of _rs1_ to _rd_.
QUOTE> If _rs2_ contains a nonzero value, this instruction writes the value zero to _rd_.  Otherwise, this instruction copies the contents of _rs1_ to _rd_.
QUOTE> The ext:zicond[] extension defines two R-type instructions that support branchless

Supports: conditional add / select sequences
QUOTE> |*Conditional add, if non-zero* +
QUOTE> `rd = (rc != 0) ? (rs1 + rs2) : rs1`
QUOTE> `rd = (rc == 0) ? (rs1 + rs2) : rs1`
QUOTE> |*Conditional select, if non-zero* +
QUOTE> `rd = (rc != 0) ? rs1 : rs2`
QUOTE> |czero.eqz  rd, rs1, rc
QUOTE> |czero.nez  rd, rs2, rc
QUOTE> czero.nez  rtmp, rs2, rc

## S15

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/b-st-ext.adoc

Supports: B = Zba + Zbb + Zbs
QUOTE> [#norm:B_extension_composition]#The ext:b[] standard extension comprises
QUOTE> instructions provided by the extlink:zba[], extlink:zbb[], and extlink:zbs[]

## S16

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zba.adoc

Supports: Zba instruction list
QUOTE> |insn:add.uw[rd,rs1,rs2]
QUOTE> |insn:sh1add[rd,rs1,rs2]
QUOTE> |insn:sh3add.uw[rd,rs1,rs2]
QUOTE> |insn:slli.uw[rd,rs1,imm]

## S17

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zbb.adoc

Supports: Zbb instruction list (rol/ror/min/max/clz/orc.b/rev8, sext/zext)
QUOTE> |insn:andn[rd,rs1,rs2]
QUOTE> |insn:clzw[rd,rs]
QUOTE> |insn:cpopw[rd,rs]
QUOTE> |insn:minu[rd,rs1,rs2]
QUOTE> |insn:maxu[rd,rs1,rs2]
QUOTE> |insn:sext.h[rd,rs]
QUOTE> |insn:zext.h[rd,rs]
QUOTE> |insn:rol[rd,rs1,rs2]
QUOTE> |insn:roriw[rd,rs1,shamt]
QUOTE> |insn:orc.b[rd,rs]
QUOTE> |insn:rev8[rd,rs]
QUOTE> insn:rev8[] reverses the byte-ordering of _rs_.

## S18

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zbs.adoc

Supports: Zbs instruction list
QUOTE> |insn:bclr[rd,rs1,rs2]
QUOTE> |insn:bext[rd,rs1,rs2]
QUOTE> |insn:binvi[rd,rs1,imm]
QUOTE> |insn:bseti[rd,rs1,imm]
QUOTE> [#norm:Zbs_single_bit_functionality]#The single-bit instructions provide a mechanism to set, clear, invert, or extract

## S19

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/add_uw.adoc

Supports: zext.w = add.uw rd,rs,zero; add.uw = rs2 + zext32(rs1)
QUOTE> zext.w _rd_, _rs1_ &#8594; add.uw _rd_, _rs1_, zero
QUOTE> This instruction performs an XLEN-wide addition between _rs2_ and the zero-extended least-significant word of _rs1_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/sh1add.adoc

Supports: shNadd: shift rs1 left by N and add rs2
QUOTE> This instruction shifts _rs1_ to the left by 1 bit and adds it to _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/slli_uw.adoc

Supports: slli.uw: zext32(rs1) << imm
QUOTE> This instruction takes the least-significant word of _rs1_, zero-extends it, and shifts it left by the immediate.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/clz.adoc

Supports: clz(0) = XLEN
QUOTE> This instruction counts the number of 0's before the first 1, starting at the most-significant bit (i.e., XLEN-1) and progressing to bit 0. Accordingly, if the input is 0, the output is XLEN, and if the most-significant bit of the input is a 1, the output is 0.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/ctz.adoc

Supports: ctz(0) = XLEN
QUOTE> Accordingly, if the input is 0, the output is XLEN, and if the least-significant bit of the input is a 1, the output is 0.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/cpop.adoc

Supports: cpop counts set bits
QUOTE> This instructions counts the number of 1's (i.e., set bits) in the source register.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/max.adoc

Supports: max = larger of two signed integers
QUOTE> This instruction returns the larger of two signed integers.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/sext_b.adoc

Supports: sext.b sign-extends the low byte
QUOTE> This instruction sign-extends the least-significant byte in the source to XLEN by copying the most-significant bit in the byte (i.e., bit 7) to all of the more-significant bits.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/orc_b.adoc

Supports: orc.b: byte -> 0x00 if zero else 0xff
QUOTE> This sets the bits of each byte in the result _rd_ to all zeros if no bit within the respective byte of _rs_ is set, or to all ones if any bit within the respective byte of _rs_ is set.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/rev8.adoc

Supports: rev8 reverses byte order
QUOTE> This instruction reverses the order of the bytes in _rs_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/rori.adoc

Supports: rotate by low log2(XLEN) bits of the amount
QUOTE> This instruction performs a rotate right of _rs1_ by the amount in the least-significant log2(XLEN) bits of _shamt_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/bclr.adoc

Supports: bclr: index = low log2(XLEN) bits of rs2
QUOTE> The index is read from the lower log2(XLEN) bits of _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/bext.adoc

Supports: bext returns the single bit at that index
QUOTE> This instruction returns a single bit extracted from _rs1_ at the index specified in _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/andn.adoc

Supports: andn = rs1 & ~rs2
QUOTE> This instruction performs the bitwise logical AND operation between _rs1_ and the bitwise inversion of _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/orn.adoc

Supports: orn = rs1 | ~rs2
QUOTE> This instruction performs the bitwise logical OR operation between _rs1_ and the bitwise inversion of _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/xnor.adoc

Supports: xnor = ~(rs1 ^ rs2)
QUOTE> This instruction performs the bit-wise exclusive-NOR operation on _rs1_ and _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/min.adoc

Supports: min signed; minu/maxu unsigned
QUOTE> This instruction returns the smaller of two signed integers.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/minu.adoc

Supports: minu unsigned
QUOTE> This instruction returns the smaller of two unsigned integers.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/maxu.adoc

Supports: maxu unsigned
QUOTE> This instruction returns the larger of two unsigned integers.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/zext_h.adoc

Supports: zext.h zero-extends the low halfword
QUOTE> This instruction zero-extends the least-significant halfword of the source to XLEN by inserting 0's into all of the bits more significant than 15.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/sext_h.adoc

Supports: sext.h sign-extends the low halfword
QUOTE> This instruction sign-extends the least-significant halfword in _rs_ to XLEN by copying the most-significant bit in the halfword (i.e., bit 15) to all of the more-significant bits.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/rol.adoc

Supports: rol: rotate left by the low log2(XLEN) bits of rs2
QUOTE> This instruction performs a rotate left of _rs1_ by the amount in least-significant log2(XLEN) bits of _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/clzw.adoc

Supports: clzw of a zero word = 32
QUOTE> Accordingly, if the least-significant word is 0, the output is 32, and if the most-significant bit of the word (i.e., bit 31) is a 1, the output is 0.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/ctzw.adoc

Supports: ctzw of a zero word = 32
QUOTE> This instruction counts the number of 0's before the first 1, starting at the least-significant bit (i.e., 0) and progressing to the most-significant bit of the least-significant word (i.e., 31). Accordingly, if the least-significant word is 0, the output is 32, and if the least-significant bit of the input is a 1, the output is 0.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/cpopw.adoc

Supports: cpopw counts set bits in the low word
QUOTE> This instructions counts the number of 1's (i.e., set bits) in the least-significant word of the source register.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/rolw.adoc

Supports: rolw: 5-bit amount, result sign-extended
QUOTE> This instruction performs a rotate left on the least-significant word of  _rs1_ by the amount in least-significant 5 bits of _rs2_.
QUOTE> The resulting word value is sign-extended by copying bit 31 to all of the more-significant bits.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/roriw.adoc

Supports: roriw: result sign-extended
QUOTE> The resulting word value is sign-extended by copying bit 31 to all of

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/sh2add.adoc

Supports: sh2add: (rs1 << 2) + rs2
QUOTE> This instruction shifts _rs1_ to the left by 2 places and adds it to _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/sh3add.adoc

Supports: sh3add: (rs1 << 3) + rs2
QUOTE> This instruction shifts _rs1_ to the left by 3 places and adds it to _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/sh1add_uw.adoc

Supports: sh1add.uw: zext32(rs1) << 1 plus rs2
QUOTE> The first addend is _rs2_. The second addend is the unsigned value formed by extracting the least-significant word of _rs1_ and shifting it left by 1 place.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/binv.adoc

Supports: binv: invert bit at index rs2[5:0]
QUOTE> This instruction returns _rs1_ with a single bit inverted at the index specified in _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/bset.adoc

Supports: bset: set bit at index rs2[5:0]
QUOTE> This instruction returns _rs1_ with a single bit set at the index specified in _rs2_.

URL: https://raw.githubusercontent.com/riscv/riscv-bitmanip/main/bitmanip/insns/bseti.adoc

Supports: bseti: set bit at immediate index
QUOTE> This instruction returns _rs1_ with a single bit set at the index specified in _shamt_.

## S20

URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-asm-manual/main/src/asm-manual.adoc

Supports: x0 reads zero, writes ignored
QUOTE> Reading it always returns 0 and writes to it are ignored. As we will see later,

Supports: integer pseudoinstructions
QUOTE> |nop                          | addi x0, x0, 0                                                | No operation |
QUOTE> |li rd, immediate             | *Myriad sequences{fn-8}                                       | Load immediate |
QUOTE> |mv rd, rs                    | addi rd, rs, 0                                                | Copy register |
QUOTE> |not rd, rs                   | xori rd, rs, -1                                               | Ones’ complement |
QUOTE> |neg rd, rs                   | sub rd, x0, rs                                                | Two’s complement |
QUOTE> |negw rd, rs                  | subw rd, x0, rs                                               | Two’s complement word |
QUOTE> |sext.w rd, rs                | addiw rd, rs, 0                                               | Sign extend word |
QUOTE> |zext.b rd, rs                | andi rd, rs, 255                                              | Zero extend byte |
QUOTE> |seqz rd, rs                  | sltiu rd, rs, 1                                               | Set if = zero |
QUOTE> |snez rd, rs                  | sltu rd, x0, rs                                               | Set if != zero |
QUOTE> |sltz rd, rs                  | slt rd, rs, x0                                                | Set if < zero |
QUOTE> |sgtz rd, rs                  | slt rd, x0, rs                                                | Set if > zero |
QUOTE> |beqz rs, offset              | beq rs, x0, offset                                            | Branch if = zero |
QUOTE> |bgt rs, rt, offset           | blt rt, rs, offset                                            | Branch if > |
QUOTE> |bgtu rs, rt, offset          | bltu rt, rs, offset                                           | Branch if >, unsigned |
QUOTE> |j offset                     | jal x0, offset                                                | Jump |
QUOTE> |jr rs                        | jalr x0, 0(rs)                                                | Jump register |
QUOTE> |ret                          | jalr x0, 0(x1)                                                | Return from subroutine |

Supports: zext.w = add.uw with Zba, else shift pair
QUOTE> |add.uw rd, rs, x0
QUOTE> |slli rd, rs, XLEN - 32 +

Supports: call / tail / fence / pause / csrr / csrw
QUOTE> |auipc x1, offset[31:12] +
QUOTE> jalr x1, offset[11:0](x1)
QUOTE> |auipc x6, offset[31:12] +
QUOTE> jalr x0, offset[11:0](x6)
QUOTE> | It will use `x7` as scratch register when `Zicfilp` extension is available.
QUOTE> |fence                        | fence iorw, iorw                                              | Fence on all memory and I/O |
QUOTE> |pause                        | fence w, 0                                                    | PAUSE hint |
QUOTE> |csrr rd, csr      | csrrs rd, csr, x0          | Read CSR
QUOTE> |csrw csr, rs      | csrrw x0, csr, rs          | Write CSR

Supports: la/lla expansions; la depends on .option pic
QUOTE> |With `.option nopic` (Default)
QUOTE> |auipc rd, symbol@GOT[31:12] +
QUOTE> |With `.option pic`
QUOTE> |lla rd, symbol

Supports: relocation operators; %pcrel_lo takes the auipc label
QUOTE> |%hi(symbol)                 | Absolute (HI20)                | lui
QUOTE> |%pcrel_hi(symbol)           | PC-relative (HI20)             | auipc
QUOTE> |%pcrel_lo(label)            | PC-relative (LO12)             | load, store, add
QUOTE> |%got_pcrel_hi(symbol) {asterisk}     | GOT PC-relative (HI20)         | auipc
QUOTE> addi  a0, a0, %pcrel_lo(1b)
QUOTE> 4: eef50513            addi  a0,a0,-273 # deadbeef <CONSTANT+0x0>

Supports: immediate ranges: lui [0,0xfffff]; c.lui; 12-bit signed; unsigned aliases
QUOTE> The immediate argument to `lui` is an integer in the interval [0x0, 0xfffff].
QUOTE> Its compressed form, `c.lui`, accepts only those in the subintervals [0x1, 0x1f] and [0xfffe0, 0xfffff].
QUOTE> accept their immediate argument as an integer in the interval [-2048, 2047].
QUOTE> in [0xfffffffffffff800, 0xffffffffffffffff] on both RV32I and RV64I.

Supports: rounding-mode operand syntax (optional last operand, lowercase, omitted = dyn)
QUOTE> round-to-zero can be written as `fcvt.w.s a0, fa0, rtz`. If unspecified, the
QUOTE> default `dyn` rounding mode will be used.
QUOTE> Supported rounding modes are as follows (must be specified in lowercase):

Supports: far branches: the assembler replaces an unreachable conditional branch with inverted branch + jump
QUOTE> When a conditional branch cannot reach a destination, the assembler will replace
QUOTE> jumps to reach the destination. This is done by inserting a short branch with

Supports: la is preferred; la = lla (non-PIC) / lga (PIC); load/store-global pseudos use the first operand (loads) or a scratch register (stores) with auipc
QUOTE> The `la` pseudoinstruction is the preferred way for getting the address of
QUOTE> * `s{b|h|w|d} <rd>, <symbol expression>, <rt>`: store byte, half word, word or double word to global{empty}

## S21

URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc

Supports: integer register ABI names and preservation
QUOTE> | x0        | zero         | Zero                   | -- (Immutable)
QUOTE> | x1        | ra           | Return address         | No
QUOTE> | x2        | sp           | Stack pointer          | Yes
QUOTE> | x3        | gp           | Global pointer         | -- (Unallocatable)
QUOTE> | x4        | tp           | Thread pointer         | -- (Unallocatable)
QUOTE> | x5 - x7   | t0 - t2      | Temporary registers    | No
QUOTE> | x8 - x9   | s0 - s1      | Callee-saved registers | Yes
QUOTE> | x10 - x17 | a0 - a7      | Argument registers     | No
QUOTE> | x18 - x27 | s2 - s11     | Callee-saved registers | Yes
QUOTE> | x28 - x31 | t3 - t6      | Temporary registers    | No

Supports: do not modify gp/tp; frame pointer is s0
QUOTE> gp, because signal handlers may rely upon their values.
QUOTE> it must reside in x8 (s0); the register remains callee-saved.

Supports: FP register ABI names and preservation
QUOTE> | f0 - f7   | ft0 - ft7    | Temporary registers    | No
QUOTE> | f8 - f9   | fs0 - fs1    | Callee-saved registers | Yes*
QUOTE> | f10 - f17 | fa0 - fa7    | Argument registers     | No
QUOTE> | f18 - f27 | fs2 - fs11   | Callee-saved registers | Yes*
QUOTE> | f28 - f31 | ft8 - ft11   | Temporary registers    | No
QUOTE> *: Floating-point values in callee-saved registers are only preserved across

Supports: stack grows down, sp aligned to 128 bits at entry
QUOTE> The stack grows downwards (towards lower addresses) and the stack pointer shall
QUOTE> be aligned to a 128-bit boundary upon procedure entry.

Supports: integer scalars narrower than XLEN are sign-extended
QUOTE> When passed in registers or on the stack, integer scalars narrower than XLEN
QUOTE> bits are widened according to the sign of their type up to 32 bits, then

## S22

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/rv-32-64g.adoc

Supports: G = IMAFD + Zicsr + Zifencei
QUOTE> ISA (RV32I or RV64I) plus selected standard extensions (IMAFD, Zicsr,
QUOTE> for the IMAFDZicsr_Zifencei combination of instruction-set extensions.

## S23

URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dDirectives.html

Supports: GP-relative relaxation; initial load of GP must not be relaxed; .option norelax
QUOTE> shorter GP-relative sequences when possible the initial load of GP must not be
QUOTE> <pre class="example-preformatted">	.option push
QUOTE> .option norelax

Supports: .option rvc / norvc: opportunistic compression
QUOTE> <dt><code class="code">norvc</code></dt>
QUOTE> disable the generation of all compressed instructions (C and all Zc*
QUOTE> extensions).  Instructions are opportunistically compressed by the RISC-V

Supports: .option relax / norelax
QUOTE> <dt><code class="code">norelax</code></dt>
QUOTE> opportunistically relax some code sequences, but sometimes this behavior is not

## S24

URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dFormats.html

Supports: instruction format bit layouts (I, S, B, U, J)
QUOTE> | simm12[11:0] | rs1 | funct3 | rd | opcode7 |
QUOTE> | simm12[11:5] | rs2 | rs1 | funct3 | simm12[4:0] | opcode7 |
QUOTE> | simm12[12|10:5] | rs2 | rs1 | funct3 | simm12[4:1|11] | opcode7 |
QUOTE> | simm20[19:0] | rd | opcode7 |
QUOTE> | simm20[20] | simm20[10:1] | simm20[11] | simm20[19:12] | rd | opcode7 |

## S25

URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dOptions.html

Supports: -march accepts ISA string or profile
QUOTE> <dd><p>Select the base isa, as specified by ISA or Profiles or Profies_ISA.
QUOTE> For example &lsquo;<samp class="samp">-march=rv32ima</samp>&rsquo; &lsquo;<samp class="samp">-march=RVI20U64</samp>&rsquo;

Supports: -mrelax is the default
QUOTE> required to materialize symbol addresses. (default)

## S26

URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/uabi.rst

Supports: ISA string ordering rules; misaligned scalar accesses supported but slow
QUOTE> The canonical order is "IMAFDQLCBKJTPVH".
QUOTE> Misaligned scalar accesses are supported in userspace, but they may perform
QUOTE> poorly.  Misaligned vector accesses are only supported if the Zicclsm extension

## S27

URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/admin-guide/sysctl/kernel.rst

Supports: riscv perf_user_access: default 1 traps direct cycle/instret reads; time CSR always accessible
QUOTE> The default value is 1, user space can read performance monitor counter
QUOTE> registers through perf, any direct access without perf intervention will trigger
QUOTE> an illegal instruction.
QUOTE> Note that the time CSR is always directly accessible to all modes.

## S28

URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/cmodx.rst

Supports: Linux ABI prohibits fence.i in userspace; alternatives
QUOTE> Though fence.i is an unprivileged instruction, the default Linux ABI prohibits
QUOTE> There are two ways to solve this problem: use the riscv_flush_icache() syscall,
QUOTE> or use the ``PR_RISCV_SET_ICACHE_FLUSH_CTX`` prctl() and emit fence.i in

## S29

URL: https://docs.riscv.org/reference/isa/

Supports: docs.riscv.org/reference/isa/ redirects to the latest version (v20260120)
QUOTE> <p>Redirecting to the latest version: <a href="v20260120/index.html">isa v20260120</a></p>

URL: https://docs.riscv.org/reference/isa/v20260120/index.html

Supports: extension version in manual v20260120 nav
QUOTE> <a class="nav-link"  href="unpriv/rv64.html">Chapter 3. RV64I Base Integer Instruction Set, Version 2.1</a>
QUOTE> <a class="nav-link"  href="unpriv/zicsr.html">Chapter 5. "Zicsr", Extension for Control and Status Register (CSR) Instructions, Version 2.0</a>
QUOTE> <a class="nav-link"  href="unpriv/zicond.html">Chapter 10. "Zicond" Extension for Integer Conditional Operations, Version 1.0.0</a>
QUOTE> <a class="nav-link"  href="unpriv/m-st-ext.html">Chapter 11. "M" Extension for Integer Multiplication and Division, Version 2.0</a>
QUOTE> <a class="nav-link"  href="unpriv/a-st-ext.html">Chapter 12. "A" Extension for Atomic Instructions, Version 2.1</a>
QUOTE> <a class="nav-link"  href="unpriv/zacas.html">Chapter 14. "Zacas" Extension for Atomic Compare-and-Swap (CAS) Instructions, Version 1.0.0</a>
QUOTE> <a class="nav-link"  href="unpriv/f-st-ext.html">Chapter 20. "F" Extension for Single-Precision Floating-Point, Version 2.2</a>
QUOTE> <a class="nav-link"  href="unpriv/d-st-ext.html">Chapter 21. "D" Extension for Double-Precision Floating-Point, Version 2.2</a>
QUOTE> <a class="nav-link"  href="unpriv/c-st-ext.html">Chapter 27. "C" Extension for Compressed Instructions, Version 2.0</a>
QUOTE> <a class="nav-link"  href="unpriv/b-st-ext.html">Chapter 29. "B" Extension for Bit Manipulation, Version 1.0.0</a>

## S30

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zmmul.adoc

Supports: Zmmul = multiplication subset of M; M implies Zmmul
QUOTE> The ext:zmmul[] extension implements the multiplication subset of the ext:m[]
QUOTE> insn:mul[], insn:mulh[], insn:mulhu[], insn:mulhsu[], and (for RV64 only)
QUOTE> corresponding instructions in ext:m[].# [#norm:M_implies_Zmmul]#ext:m[] implies ext:zmmul[].#

## S31

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zihintpause.adoc

Supports: pause is a separate extension (Zihintpause) and is encoded as fence with pred=W, succ=0
QUOTE> === ext:zihintpause[] Extension for Pause Hint
QUOTE> [#norm:pause_enc_fence]#insn:pause[] is encoded as a insn:fence[] instruction with _pred_=`W`, _succ_=`0`, _fm_=`0`,

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zicntr.adoc

Supports: rdcycle/rdtime/rdinstret read the full 64-bit cycle/time/instret CSRs on RV64 (Zicntr)
QUOTE> the full 64-bit CSRs directly. In particular, the insn:rdcycle[], insn:rdtime[], and
QUOTE> insn:rdinstret[] pseudoinstructions read the full 64 bits of the csr:cycle[],

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zcb.adoc

Supports: Zcb adds c.mul (and other forms) beyond C; each expands to one 32-bit instruction; c.mul needs M/Zmmul, c.sext.b Zbb, c.zext.w Zba
QUOTE> The ext:zcb[] extension adds several compressed instructions which, like those
QUOTE> For example, insn:c.mul[] is only implemented if extlink:m[] or extlink:zmmul[] is
QUOTE> in the extlink:zca[] extension, expand into a single 32-bit instruction.
QUOTE> implemented, and insn:c.sext.b[] is only implemented if extlink:zbb[] is
QUOTE> ext:zba[] is also required.

## S32

URL: https://man7.org/linux/man-pages/man2/syscall.2.html

Supports: Linux RISC-V syscall convention: ecall, number in a7, return in a0, args a0..a5
QUOTE> Arch/ABI    Instruction           System  Ret  Ret  Error    Notes
QUOTE> riscv       ecall                 a7      a0   a1   -
QUOTE> Arch/ABI      arg1  arg2  arg3  arg4  arg5  arg6  arg7  Notes
QUOTE> riscv         a0    a1    a2    a3    a4    a5    -

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/Makefile.syscalls

Supports: riscv builds its syscall table from the common entries of the generic table
QUOTE> syscall_abis_64 += riscv rlimit memfd_secret

URL: https://raw.githubusercontent.com/torvalds/linux/master/scripts/syscall.tbl

Supports: generic syscall numbers: write = 64, exit = 93
QUOTE> # This file contains the system call numbers for all of the
QUOTE> # more recently added architectures.
QUOTE> 64	common	write				sys_write
QUOTE> 93	common	exit				sys_exit

## S34

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/mm-explanatory.adoc


Supports: C/C++ atomic loads, stores, fences -> RISC-V (6.1 table rows); relaxed load = plain load, relaxed store = plain store
QUOTE> !`atomic_load(memory_order_relaxed)` !`l{b|h|w|d}`
QUOTE> !`atomic_load(memory_order_acquire)` !`l{b|h|w|d}; fence r,rw`
QUOTE> !`atomic_load(memory_order_seq_cst)` !`fence rw,rw; l{b|h|w|d}; fence r,rw`
QUOTE> !`atomic_store(memory_order_relaxed)` !`s{b|h|w|d}`
QUOTE> !`atomic_store(memory_order_release)` !`fence rw,w; s{b|h|w|d}`
QUOTE> !`atomic_store(memory_order_seq_cst)` !`fence rw,w; s{b|h|w|d}`
QUOTE> !`atomic_thread_fence(memory_order_acquire)` !`fence r,rw`
QUOTE> !`atomic_thread_fence(memory_order_release)` !`fence rw,w`
QUOTE> !`atomic_thread_fence(memory_order_acq_rel)` !`fence.tso`
QUOTE> !`atomic_thread_fence(memory_order_seq_cst)` !`fence rw,rw`

Supports: C/C++ atomic read-modify-write -> AMO forms
QUOTE> !`atomic_<op>(memory_order_relaxed)` !`amo<op>.{w|d}`
QUOTE> !`atomic_<op>(memory_order_acquire)` !`amo<op>.{w|d}.aq`
QUOTE> !`atomic_<op>(memory_order_release)` !`amo<op>.{w|d}.rl`
QUOTE> !`atomic_<op>(memory_order_acq_rel)` !`amo<op>.{w|d}.aqrl`
QUOTE> !`atomic_<op>(memory_order_seq_cst)` !`amo<op>.{w|d}.aqrl`

Supports: C/C++ atomic read-modify-write -> LR/SC loops (aq/rl placement per order)
QUOTE> !`atomic_<op>(memory_order_relaxed)` !`loop:lr.{w|d}; <op>; sc.{w|d};`
QUOTE> !`atomic_<op>(memory_order_acquire)` !`loop:lr.{w|d}.aq; <op>; sc.{w|d};`
QUOTE> !`atomic_<op>(memory_order_release)` !`loop:lr.{w|d}; <op>; sc.{w|d}.rl;`
QUOTE> !`atomic_<op>(memory_order_acq_rel)` !`loop:lr.{w|d}.aq; <op>; sc.{w|d}.rl;`
QUOTE> !`atomic_<op>(memory_order_seq_cst)` !`loop:lr.{w|d}.aqrl; <op>;`
QUOTE> ! !`sc.{w|d}.rl; bnez loop`

Supports: plain loads/stores have no aq/rl, so acquire/release are built from fences
QUOTE> operations onto RISC-V memory instructions. Since RISC-V does not
QUOTE> currently have plain load and store opcodes with _aq_ or _rl_

Supports: a seq_cst store mapped as in the table can be reordered with a later native-acquire seq_cst load unless strengthened
QUOTE> can be reordered unless the <<c11mappings>> mapping of stores is
QUOTE> strengthened by either adding a second fence or mapping the store
QUOTE> to `amoswap.rl` instead.

Supports: Linux kernel memory macros -> RISC-V (the manual calls them subject to change)
QUOTE> That said, these mappings are subject to change as the Linux Kernel
QUOTE> Memory Model evolves.
QUOTE> !`smp_mb()` !`fence rw,rw`
QUOTE> !`smp_rmb()` !`fence r,r`
QUOTE> !`smp_wmb()` !`fence w,w`
QUOTE> !`smp_load_acquire()` !`l{b|h|w|d}; fence r,rw`
QUOTE> !`smp_store_release()` !`fence.tso; s{b|h|w|d}`

## S35

URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-atomic.adoc


Supports: psABI: the manual's mapping may be used except that seq_cst store needs a trailing fence (or amoswap.rl)
QUOTE> be used, _except_ that `atomic_store(memory_order_seq_cst)` must have an
QUOTE> extra trailing fence for compatibility with the "Hypothetical mappings ..."
QUOTE> |`atomic_store(memory_order_seq_cst)` |`fence rw,w; s{b\|h\|w\|d}; fence rw,rw;` |
QUOTE> |`atomic_store(memory_order_seq_cst)` |`amoswap.{w\|d}.rl;` |4

Supports: Ztso mappings
QUOTE> |`atomic_load(memory_order_acquire)` |`l{b\|h\|w\|d}` | 6
QUOTE> |`atomic_load(memory_order_seq_cst)` |`fence rw,rw; l{b\|h\|w\|d}` | 6
QUOTE> |`atomic_store(memory_order_release)` |`s{b\|h\|w\|d}` | 6
QUOTE> |`atomic_store(memory_order_seq_cst)` |`s{b\|h\|w\|d}; fence rw, rw` | 6
QUOTE> |`atomic_thread_fence(memory_order_acquire)` |`nop` | 6
QUOTE> |`atomic_thread_fence(memory_order_release)` |`nop` | 6
QUOTE> |`atomic_thread_fence(memory_order_acq_rel)` |`nop` | 6

Supports: the RCsc load-acquire/store-release mappings need Zalasr (so plain l*/s* have no aq/rl without it)
QUOTE> or a store instruction with an RCsc release annotation. These are provided
QUOTE> by the Zalasr extension.

Supports: AMOs where available, LR/SC for the rest, 32-bit LR/SC for narrower operands, no I/O ordering, FP atomics via integer sequences
QUOTE> instructions, and that LR/SC mappings will be used for the remainder, currently
QUOTE> including compare-exchange operations. Compare-exchange LR/SC sequences
QUOTE> on the containing 32-bit word should be used for shorter operands. Thus,
QUOTE> Atomics do not imply any ordering for IO operations. IO operations
QUOTE> Float and double atomic loads and stores should be implemented using

## S36

URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/rv32.adoc


Supports: fence pred/succ semantics
QUOTE> and memory writes (W) may be ordered with respect to any combination of
QUOTE> the same. Informally, no other RISC-V hart or external device can
QUOTE> observe any operation in the _successor_ set following a insn:fence[] before
QUOTE> any operation in the _predecessor_ set preceding the insn:fence[].

Supports: fence.tso encoding and ordering; may be implemented as fence rw,rw
QUOTE> with _fm_=`1000`, _predecessor_=`RW`, and _successor_=`RW`.
QUOTE> all load operations in its predecessor set before all memory operations
QUOTE> in its successor set, and all store operations in its predecessor set
QUOTE> before all store operations in its successor set. This leaves _non-AMO_
QUOTE> store operations in the _insn:fence.tso[]'s_ predecessor set unordered with
QUOTE> _non-AMO_ loads in its successor set.#
QUOTE> Because insn:fence[RW,RW] imposes a superset of the orderings that
QUOTE> insn:fence.tso[] imposes, it is correct to ignore the _fm_ field and implement insn:fence.tso[] as
QUOTE> insn:fence[RW,RW].
