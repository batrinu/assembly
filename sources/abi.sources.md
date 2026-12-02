# Sources for abi-calling-convention.md

Every `[Sn]` marker in the reference maps to one entry. Quotes are copied verbatim from the page at the URL, one source line per quote line (HTML pages: text after stripping tags and unescaping entities; curly apostrophes are the page's own). Fetched 2026-12-02. psABI repo master HEAD at fetch time: `56561cb3e7330fe99a98fd27457229707b2786ae` (2026-11-16); riscv-cc.adoc last changed in `28d1c441d0a5fde3ccaf2f9ef75d46efac9aefce` (2026-11-04). Newest psABI tag: `v2.0-rc0` (commit 04c0eb8, 2026-10-08, a release candidate); newest non-rc tag: `v1.0`. Quotes are from the live master text, which is ahead of both. Master moved during verification (to `9d1eacc`, 2026-12-02; compared with 56561cb, only riscv-cc.adoc and riscv-atomic.adoc differ): commit c64b828 changed two sentences in riscv-cc.adoc (FP reals under the integer convention now follow "the scalar rules above"; a one-real struct is a standalone real only "if it is passed in a floating-point register"); S6 and S9 quote the new text. Master moved again the same day to `699b8f1b8e2086a54834f5a44de8ee62651a474f` (merge of PR #520 "plt-entry-rules", 2026-12-02): riscv-cc.adoc is byte-identical to 9d1eacc; riscv-elf.adoc "Procedure Calls" and the call-relaxation conditions were reworded. S26 and S36 were re-copied from 699b8f1 (re-fetched 2026-12-02 with `git ls-remote` showing master = 699b8f1); every other psABI quote line in this file was checked to still appear verbatim at 699b8f1. S81 and S82 were copied from 699b8f1.

## S1

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: Integer register table: names, roles, which registers are preserved across calls.
- Quotes:
  > | x1        | ra           | Return address         | No
  > | x2        | sp           | Stack pointer          | Yes
  > | x3        | gp           | Global pointer         | -- (Unallocatable)
  > | x4        | tp           | Thread pointer         | -- (Unallocatable)
  > | x5 - x7   | t0 - t2      | Temporary registers    | No
  > | x8 - x9   | s0 - s1      | Callee-saved registers | Yes
  > | x10 - x17 | a0 - a7      | Argument registers     | No
  > | x18 - x27 | s2 - s11     | Callee-saved registers | Yes
  > | x28 - x31 | t3 - t6      | Temporary registers    | No
  > | x0        | zero         | Zero                   | -- (Immutable)

## S2

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: gp/tp must not be modified; frame pointer, if any, is s0; dedicated platform register should be gp with gp relaxation disabled. The procedure-calling-convention chapter also says gp and tp "never change".
- Quotes:
  > In the standard ABI, procedures should not modify the integer registers tp and
  > gp, because signal handlers may rely upon their values.
  > it must reside in x8 (s0); the register remains callee-saved.
  > it is recommended to use gp (x3). The platform ABI
  > gp in a way incompatible with the platform specific purpose, and that global
  > pointer relaxation is disabled in the toolchain.
  > contents of any fixed registers like `gp` and `tp` never change.

## S3

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: FP register table and the proviso that callee-saved FP values are preserved only up to the ABI FP register width.
- Quotes:
  > | f8 - f9   | fs0 - fs1    | Callee-saved registers | Yes*
  > | f10 - f17 | fa0 - fa7    | Argument registers     | No
  > *: Floating-point values in callee-saved registers are only preserved across
  > calls if they are no larger than the width of a floating-point register in the
  > targeted ABI. Therefore, these registers can always be considered temporaries
  > if targeting the base integer calling convention.

## S4

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: Vector registers under the standard convention are all caller-saved temporaries and carry no arguments; vstart rule; variant convention registers.
- Quotes:
  > | v0-v31  |              | Temporary registers          | No
  > | vl      |              | Vector length                | No
  > | vtype   |              | Vector data type register    | No
  > NOTE: Vector registers are not used for passing arguments or return values in this
  > Procedures may assume that `vstart` is zero upon entry. Procedures may assume
  > that `vstart` is zero upon return from a procedure call.
  > | v0      |              | Argument register            | No
  > | v1-v7   |              | Callee-saved registers       | Yes
  > | v8-v23  |              | Argument registers           | No
  > | v24-v31 |              | Callee-saved registers       | Yes
  > marked with `STO_RISCV_VARIANT_CC`, see <<Dynamic Linking>> for the meaning of
  > | vxrm    |              | Vector fixed-point rounding mode register    | No
  > | vxsat   |              | Vector fixed-point saturation flag register  | No
  > v0 is used to pass the first vector mask argument to a function, and to return

## S5

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: Integer calling convention: argument registers, scalar rules, sign-extension of narrow integers, 2xXLEN scalars, by-reference for wider, stack argument alignment.
- Quotes:
  > The base integer calling convention provides eight argument registers,
  > a0-a7, the first two of which are also used to return values.
  > Scalars that are at most XLEN bits wide are passed in a single argument
  > register, or on the stack by value if none is available.
  > When passed in registers or on the stack, integer scalars narrower than XLEN
  > bits are widened according to the sign of their type up to 32 bits, then
  > sign-extended to XLEN bits.
  > When passed in registers or on the stack, floating-point types narrower than
  > XLEN bits are widened to XLEN bits, with the upper bits undefined.
  > Scalars that are 2×XLEN bits wide are passed in a pair of argument registers,
  > with the low-order XLEN bits in the lower-numbered register and the high-order
  > register is available, the low-order XLEN bits are passed in the register and
  > Scalars wider than 2×XLEN bits are passed by reference and are replaced in
  > Aggregates or scalars passed on the stack are aligned to the greater of the
  > type alignment and XLEN bits, but never more than the stack alignment.

## S6

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: Aggregates in registers, by reference when larger than 2xXLEN, return-value rules incl. hidden pointer, empty structs, FP reals (scalar rules; before psABI commit c64b828 (authored 2026-11-30, merged 2026-12-02) the text said "the same way as aggregates of the same size") and complex in the integer convention.
- Quotes:
  > Aggregates whose total size is no more than XLEN bits are passed in
  > Aggregates whose total size is no more than 2×XLEN bits are passed in a pair
  > the lower-numbered register holds the lower-addressed XLEN-sized chunk of
  > padding, and bits past the end of an aggregate whose size in bits is not
  > Aggregates larger than 2×XLEN bits are passed by reference and are replaced in
  > the argument list with the address, as are {Cpp} aggregates with nontrivial copy
  > Values are returned in the same manner as a first named argument of the same
  > reference, the caller allocates memory for the return value, and passes the
  > address as an implicit first parameter.
  > NOTE: There is no requirement that the address be returned from the function
  > Empty structs or union arguments or return values are ignored by C compilers
  > Floating-point reals are passed according to the scalar rules above;
  > complex floating-point numbers are passed the same way as a struct containing
  > Fixed-length vectors are treated as aggregates.

## S7

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: Variadic arguments in the base convention: aligned register pair for 2xXLEN-aligned args, spill rule.
- Quotes:
  > In the base integer calling convention, variadic arguments are passed in the
  > same manner as named arguments, with one exception.  Variadic arguments with
  > 2×XLEN-bit alignment and size at most 2×XLEN bits are passed in an
  > *aligned* register pair (i.e., the first register in the pair is
  > variadic argument has been passed on the stack, all future arguments will also
  > be passed on the stack (i.e. the last argument register may be left unused due

## S8

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: Stack grows down, 16-byte alignment on entry and throughout, first stack argument at offset 0 of sp, no persistence below sp (no red zone), s0-s11 preserved.
- Quotes:
  > The stack grows downwards (towards lower addresses) and the stack pointer shall
  > be aligned to a 128-bit boundary upon procedure entry.
  > The first argument passed on the stack is located at offset zero of the stack pointer
  > In the standard ABI, the stack pointer must remain
  > aligned throughout procedure execution.
  > Procedures must not rely upon the persistence of
  > stack-allocated data whose addresses lie below the stack pointer.
  > Registers s0-s11 shall be preserved across procedure calls.
  > No floating-point registers, if present, are preserved across calls. (This

## S9

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: Hardware FP calling convention: fa0-fa7, ABI_FLEN rules, NaN-boxing, struct flattening and the one-FP/two-FP/FP+int cases, unions, variadic via integer convention, fs0-fs11 preservation.
- Quotes:
  > The hardware floating-point calling convention adds eight floating-point
  > argument registers, fa0-fa7, the first two of which are also used to return
  > values.  Values are passed in floating-point registers whenever possible,
  > whether or not the integer registers have been exhausted.
  > The remainder of this section applies only to named arguments.  Variadic
  > arguments are passed according to the integer calling convention.
  > A real floating-point argument is passed in a floating-point argument
  > register if it is no more than ABI_FLEN bits wide and at least one floating-point
  > floating-point register, it is 1-extended (NaN-boxed) to FLEN bits.
  > Fields containing zero-length bit-fields or zero-length arrays are
  > A struct containing just one floating-point real is passed as though it were
  > a standalone floating-point real, if it is passed in a floating-point register.
  > Otherwise, it is passed according to the integer calling convention as an
  > aggregate.
  > A struct containing two floating-point reals is passed in two floating-point
  > argument registers are available.  (The registers need not be an aligned pair
  > A struct containing one floating-point real and one integer (or bitfield), in
  > Unions are never flattened and are always passed according to the integer
  > A complex floating-point number, or a struct containing just one complex
  > Floating-point registers fs0-fs11 shall be preserved across procedure calls,
  > provided they hold values no more than ABI_FLEN bits wide.

## S10

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: Named ABIs lp64/lp64f/lp64d/lp64q: ABI_FLEN, e_flags float field, ISA requirements.
- Quotes:
  > LP64:: Integer calling-convention only, hardware
  > LP64F:: LP64 with hardware floating-point calling
  > convention for ABI_FLEN=32 (i.e. <<ELFCLASS64,ELFCLASS64>> and
  > <<EF_RISCV_FLOAT_ABI_SINGLE,EF_RISCV_FLOAT_ABI_SINGLE>>).
  > LP64D:: LP64 with hardware floating-point calling
  > convention for ABI_FLEN=64 (i.e. <<ELFCLASS64,ELFCLASS64>> and
  > <<EF_RISCV_FLOAT_ABI_DOUBLE,EF_RISCV_FLOAT_ABI_DOUBLE>>).
  > LP64Q:: LP64 with hardware floating-point calling
  > convention for ABI_FLEN=128 (i.e. <<ELFCLASS64,ELFCLASS64>> and
  > <<EF_RISCV_FLOAT_ABI_QUAD,EF_RISCV_FLOAT_ABI_QUAD>>).
  > The LP64* ABIs are only compatible with RV64* ISAs. The ILP32* are compatible
  > The *F ABIs require the *F ISA extension, the *D ABIs require the *D ISA
  > extension, and the LP64Q ABI requires the Q ISA extension.

## S11

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: Default ABIs (RV64G -> LP64D) and the Zfinx note.
- Quotes:
  > on RV32G:: <<abi-ilp32d,ILP32D>>
  > on RV64G:: <<abi-lp64d,LP64D>>
  > NOTE: This means code targeting the Zfinx extension always uses the ILP32,
  > ILP32E or LP64 integer calling-convention only ABIs as there is no dedicated

## S12

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: Frame pointer convention: optional, s0, frame record layout, fp = CFA after prologue, platform decides conformance.
- Quotes:
  > The presence of a frame pointer is optional.  If a frame pointer exists,
  > it must reside in x8 (s0); the register remains callee-saved.
  > consists of two pointers on the stack; the return address and the link to
  > shall point to the previous frame, while the next pointer value shall be the
  > return address. The end of the frame record chain is indicated by a `NULL`
  > After the prologue, the frame pointer register will point to the Canonical
  > Frame Address or CFA, which is the stack pointer value on entry to the current
  > at `fp - PTRSZ/8`, and the previous frame pointer at `fp - 2 * PTRSZ/8`.
  > It is left to the platform to determine the level of conformance with this

## S13

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: va_list is a void*; varargs save area built immediately below entry sp from unused integer argument registers.
- Quotes:
  > The `va_list` type has the same representation as `void*` and points to a
  > passed in a register.  The function is then expected to construct a _varargs
  > save area_ immediately below the entry `sp` and fill it with the entry values
  > of all integer argument registers not used for named arguments, in sequence.
  > before continuing to variadic arguments passed on the stack, if any.

## S14

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: LP64 type sizes/alignments (long, __int128, long double, max_align_t) and Linux wchar_t.
- Quotes:
  > | long                 |  8            |  8                |
  > | +++__int128+++       | 16            | 16                |
  > | long double          | 16            | 16                | Quadruple precision floating point (binary128 in IEEE 754-2008)
  > The alignment of `max_align_t` is 16.
  > | wchar_t |  4           |  4
  > `wchar_t` is signed.  `wint_t` is unsigned.
  > | void *               |  8            |  8                |

## S15

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: System call convention is outside the psABI.
- Quotes:
  > The calling convention for system calls does not fall within the scope of this

## S16

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: C/C++ type sizes and alignments for the LP64 ABIs (the same rows appear in the ILP32 table), `char` is unsigned, struct alignment and size rule. Section "C/{Cpp} Type Details", read in full.
- Quotes:
  > LP64, LP64F, LP64D, and LP64Q:: Use the following type sizes and
  > | bool/_Bool           |  1            |  1                |
  > | char                 |  1            |  1                |
  > | short                |  2            |  2                |
  > | int                  |  4            |  4                |
  > | long long            |  8            |  8                |
  > | float                |  4            |  4                | Single precision floating point (binary32 in IEEE 754-2008)
  > | double               |  8            |  8                | Double precision floating point (binary64 in IEEE 754-2008)
  > `char` is unsigned.
  > Structs and unions are aligned to the alignment of their most strictly aligned
  > member. The size of any object is a multiple of its alignment.

## S20

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: Code models medlow, medany, medium-PIC, large: reach and instruction sequences; undefined weak symbols via GOT.
- Quotes:
  > The medium low code model, or `medlow`, allows the code to address the whole RV32
  > address space or the lower 2 GiB and highest 2 GiB of the RV64 address space
  > (`0xFFFFFFFF7FFFF800` ~ `0xFFFFFFFFFFFFFFFF` and `0x0` ~ `0x000000007FFFF7FF`).
  > The medium any code model, or `medany`, allows the code to address the range
  > between -2 GiB and +2 GiB from the current position (more precisely between PC-0x80000800
  > and PC+0x7FFFF7FF). By using `auipc` and load / store instructions, when referring
  > made indirectly through the GOT as is used for position-independent code. Not
  > This model is similar to the medium any code model, but uses the
  > The `large` code model allows the code to address the whole RV64 address space.
  > Thus, this model is only available for RV64. By putting object addresses
  > NOTE: Large code model is disallowed to be used with PIC code model.

## S21

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: e_flags layout and flag values; float ABI flags do not control whether FP instructions are used internally.
- Quotes:
  > | RVC   | Float ABI  | RVE   | TSO   | RV64ILP32 | *Reserved*  | *Non-standard extensions*
  > EF_RISCV_RVC (0x0001)::: This bit is set when the binary targets the C ABI,
  > EF_RISCV_FLOAT_ABI_SOFT (0x0000):::
  > EF_RISCV_FLOAT_ABI_SINGLE (0x0002):::
  > EF_RISCV_FLOAT_ABI_DOUBLE (0x0004):::
  > EF_RISCV_FLOAT_ABI_QUAD (0x0006):::
  > that ends up in registers as part of the ABI (but do not control if code
  > generation is allowed to use floating-point internally).
  > EF_RISCV_FLOAT_ABI (0x0006)::: This macro is used as a mask to test for one
  > EF_RISCV_RVE (0x0008)::: This bit is set when the binary targets the E ABI.
  > EF_RISCV_TSO (0x0010)::: This bit is set when the binary requires the RVTSO
  > EF_RISCV_RV64ILP32 (0x0020)::: This bit is set when the binary requires the
  > Non-standard extensions are free to use bits 24-31 for any purpose.

## S22

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: Linker merge policy for e_flags fields.
- Quotes:
  > `e_ident` and `e_machine` should have exact same value otherwise linker should
  > RVC::: Input file could have different values for the RVC field; the linker
  > should set this field into EF_RISCV_RVC if any of the input objects has
  > Float ABI::: Linker should report errors if object files of different value
  > RVE::: Linker should report errors if object files of different value
  > TSO::: Input files can have different values for the TSO field; the linker
  > RV64ILP32::: Linker should report errors if object files of different value

## S23

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: RISC-V relocation table rows: enum numbers, names, fields, descriptions for the relocations discussed.
- Quotes:
  > .2+| 16      .2+| BRANCH        .2+| Static  | _B-Type_          .2+| 12-bit PC-relative branch offset
  > .2+| 17      .2+| JAL           .2+| Static  | _J-Type_          .2+| 20-bit PC-relative jump offset
  > .2+| 18      .2+| CALL          .2+| Static  | _U+I-Type_        .2+| *Deprecated, please use CALL_PLT instead* 32-bit PC-relative function call, macros `call`, `tail`
  > .2+| 19      .2+| CALL_PLT      .2+| Static  | _U+I-Type_        .2+| 32-bit PC-relative function call, macros `call`, `tail` (PIC)
  > .2+| 20      .2+| GOT_HI20      .2+| Static  | _U-Type_          .2+| High 20 bits of 32-bit PC-relative GOT access, `%got_pcrel_hi(symbol)`, the addend must be 0
  > .2+| 21      .2+| TLS_GOT_HI20  .2+| Static  | _U-Type_          .2+| High 20 bits of 32-bit PC-relative TLS IE GOT access, macro `la.tls.ie`, the addend must be 0
  > .2+| 22      .2+| TLS_GD_HI20   .2+| Static  | _U-Type_          .2+| High 20 bits of 32-bit PC-relative TLS GD GOT reference, macro `la.tls.gd`, the addend must be 0
  > .2+| 23      .2+| PCREL_HI20    .2+| Static  | _U-Type_          .2+| High 20 bits of 32-bit PC-relative reference, `%pcrel_hi(symbol)`
  > .2+| 24      .2+| PCREL_LO12_I  .2+| Static  | _I-type_          .2+| Low 12 bits of a 32-bit PC-relative, `%pcrel_lo(address of %pcrel_hi)`, the addend must be 0
  > .2+| 25      .2+| PCREL_LO12_S  .2+| Static  | _S-Type_          .2+| Low 12 bits of a 32-bit PC-relative, `%pcrel_lo(address of %pcrel_hi)`, the addend must be 0
  > .2+| 26      .2+| HI20          .2+| Static  | _U-Type_          .2+| High 20 bits of 32-bit absolute address, `%hi(symbol)`
  > .2+| 27      .2+| LO12_I        .2+| Static  | _I-Type_          .2+| Low 12 bits of 32-bit absolute address, `%lo(symbol)`
  > .2+| 28      .2+| LO12_S        .2+| Static  | _S-Type_          .2+| Low 12 bits of 32-bit absolute address, `%lo(symbol)`
  > .2+| 29      .2+| TPREL_HI20    .2+| Static  | _U-Type_          .2+| High 20 bits of TLS LE thread pointer offset, `%tprel_hi(symbol)`
  > .2+| 30      .2+| TPREL_LO12_I  .2+| Static  | _I-Type_          .2+| Low 12 bits of TLS LE thread pointer offset, `%tprel_lo(symbol)`
  > .2+| 31      .2+| TPREL_LO12_S  .2+| Static  | _S-Type_          .2+| Low 12 bits of TLS LE thread pointer offset, `%tprel_lo(symbol)`
  > .2+| 32      .2+| TPREL_ADD     .2+| Static  |                   .2+| TLS LE thread pointer usage, `%tprel_add(symbol)`
  > .2+| 43      .2+| ALIGN         .2+| Static  |                   .2+| Alignment statement. The addend indicates the number of bytes occupied by `nop` instructions at the relocation offset. The alignment boundary is specified by the addend rounded up to the next power of two.
  > .2+| 51      .2+| RELAX         .2+| Static  |                   .2+| Instruction can be relaxed, paired with a normal relocation at the same address
  > .2+| 57      .2+| 32_PCREL      .2+| Static  | _word32_          .2+| 32-bit PC relative
  > .2+| 58      .2+| IRELATIVE     .2+| Dynamic | _wordclass_       .2+| Relocation against a non-preemptible ifunc symbol
  > .2+| 62      .2+| TLSDESC_HI20      .2+| Static  | _U-Type_          .2+| High 20 bits of a 32-bit PC-relative offset into a TLS descriptor entry, `%tlsdesc_hi(symbol)`, the addend must be 0
  > .2+| 63      .2+| TLSDESC_LOAD_LO12 .2+| Static  | _I-Type_          .2+| Low 12 bits of a 32-bit PC-relative offset into a TLS descriptor entry, `%tlsdesc_load_lo(address of %tlsdesc_hi)`, the addend must be 0
  > .2+| 64      .2+| TLSDESC_ADD_LO12  .2+| Static  | _I-Type_          .2+| Low 12 bits of a 32-bit PC-relative offset into a TLS descriptor entry, `%tlsdesc_add_lo(address of %tlsdesc_hi)`, the addend must be 0
  > .2+| 65      .2+| TLSDESC_CALL      .2+| Static  |                   .2+| Annotate call to TLS descriptor resolver function, `%tlsdesc_call(address of %tlsdesc_hi)`, for relaxation purposes only
  > .2+| 3       .2+| RELATIVE      .2+| Dynamic | _wordclass_       .2+| Adjust a link address (A) to its load address (B + A)
  > .2+| 5       .2+| JUMP_SLOT     .2+| Dynamic | _wordclass_       .2+| Indicates the symbol associated with a PLT entry
  > .2+| 11      .2+| TLS_TPREL64   .2+| Dynamic | _word64_          .2+|
  > .2+| 7       .2+| TLS_DTPMOD64  .2+| Dynamic | _word64_          .2+|
  > .2+| 9       .2+| TLS_DTPREL64  .2+| Dynamic | _word64_          .2+|
  > .2+| 12      .2+| TLSDESC       .2+| Dynamic | See <<TLS Descriptors>> .2+|
  > .2+| 1       .2+| 32            .2+| Both    | _word32_          .2+| 32-bit relocation
  > .2+| 2       .2+| 64            .2+| Both    | _word64_          .2+| 64-bit relocation
  > .2+| 33      .2+| ADD8          .2+| Static  | _word8_           .2+| 8-bit label addition
  > .2+| 36      .2+| ADD64         .2+| Static  | _word64_          .2+| 64-bit label addition
  > .2+| 37      .2+| SUB8          .2+| Static  | _word8_           .2+| 8-bit label subtraction
  > .2+| 40      .2+| SUB64         .2+| Static  | _word64_          .2+| 64-bit label subtraction
  > .2+| 53      .2+| SET6          .2+| Static  | _word6_           .2+| Local label assignment
  > .2+| 56      .2+| SET32         .2+| Static  | _word32_          .2+| Local label assignment

## S24

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: Absolute addresses: HI20/LO12 pair and the +0x800 rounding formula.
- Quotes:
  > 32-bit absolute addresses in position dependent code are loaded with a pair
  > `R_RISCV_HI20` plus `R_RISCV_LO12_I` or `R_RISCV_LO12_S`.
  > HI20:: `(symbol_address + 0x800) >> 12`
  > LO12:: `symbol_address`

## S25

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: PC-relative pairs: PCREL_LO12 names a label on the auipc carrying the HI20; formulas; pairs need not be adjacent.
- Quotes:
  > The `R_RISCV_PCREL_LO12_I` or `R_RISCV_PCREL_LO12_S` relocations contain
  > a label pointing to an instruction in the same section with a high-part
  > relocation entry that points to the target symbol:
  > HI20:: `(symbol_address - hi20_reloc_offset + 0x800) >> 12`
  > LO12:: `symbol_address - hi20_reloc_offset`
  > Note the compiler emitted instructions for PC-relative symbol addresses are
  > not necessarily sequential or in pairs.

## S26

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: call/tail expand to auipc+jalr with CALL(_PLT)+RELAX; CALL deprecated; JAL and BRANCH ranges.
- Quotes:
  > `R_RISCV_CALL_PLT` (and `R_RISCV_CALL`) relocations are associated with pairs of
  > instructions (`AUIPC+JALR`) generated by the `CALL` or `TAIL`
  > interchangeable. Tools should primarily use `R_RISCV_CALL_PLT`, and treat
  > `R_RISCV_CALL` as a deprecated alias that does the same thing.
  > expand to the following assembly and relocations. The `@plt` suffix is
  > optional and ignored:
  > `R_RISCV_CALL_PLT` must use a PLT entry when the destination symbol is
  > preemptible or of type `STT_GNU_IFUNC`. When neither of those cases apply,
  > `R_RISCV_CALL_PLT` must not use a PLT entry when the destination symbol is in
  > the same input section as the relocated instructions.
  >     auipc ra, 0           # R_RISCV_CALL (symbol), R_RISCV_RELAX
  > Unconditional jump (J-Type) instructions have a `R_RISCV_JAL` relocation
  > that can represent an even signed 21-bit offset (-1MiB to +1MiB-2).
  > can represent an even signed 13-bit offset (-4096 to +4094).

## S27

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: TLS: Variant I with tp one past the TCB; local exec, initial exec (DF_STATIC_TLS, dlopen caveat), global/local dynamic equivalence, __tls_get_addr; relocations of the standard sequences.
- Quotes:
  > which is pointed to by the TCB (Thread Control Block). RISC-V uses Variant I as
  > described by the ELF TLS specification, with `tp` containing the address one
  > past the end of the TCB.
  > Local exec is a form of static thread local storage. This model is used
  > Initial exec is is a form of static thread local storage that can be used in
  > when using the initial exec thread local storage model as TLS offsets must all
  > ELF flags:: DF_STATIC_TLS
  > RISC-V local dynamic and global dynamic TLS models generate equivalent object code.
  > `__tls_get_addr` to locate TLS offsets into the dynamic thread vector at runtime.
  >     lui  a5,%tprel_hi(i)           # R_RISCV_TPREL_HI20 (symbol)
  >     auipc a5, 0                   # R_RISCV_TLS_GOT_HI20 (symbol)
  >     auipc a0,0                    # R_RISCV_TLS_GD_HI20 (symbol)
  >     call  __tls_get_addr@plt
  > The Global dynamic thread local storage model is used for PIC Shared libraries and
  > additionally allows libraries to be loaded and unloaded at runtime using `dlopen`.
  > are not referenced directly like regular segments, rather they are copied or
  > allocated to the thread local storage space of newly created threads.

## S28

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: TLS descriptors: special calling convention (a0 arg/result, t0 link, others callee-saved except vector state) and %tlsdesc_* sequence.
- Quotes:
  > TLS Descriptors (TLSDESC) are an alternative implementation of the Global Dynamic model
  > - `a0` is used to pass the argument and return value.
  > - `t0` is used as the link register.
  > - Any other registers are callee-saved excepting the vector registers and vector CSRs when the vector extension is supported, which should be caller-saved.
  > returning `<address of thread local variable> - tp`.
  > auipc tX, %tlsdesc_hi(symbol)         // R_RISCV_TLSDESC_HI20 (symbol)
  > that allows the dynamic linker to achieve performance close to that
  > of Initial Exec when the library was not loaded dynamically with `dlopen`.

## S29

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: ELF attributes: tag encoding, mandatory/optional rule, tag list, stack_align default, arch merge, unaligned_access merge, atomic_abi, x3_reg_usage values and merge, SHT_RISCV_ATTRIBUTES.
- Quotes:
  > - RISC-V attributes have a string value if the tag number is odd and an integer
  > modulo 128 is less than 64 (`(N % 128) < 64`), errors should be reported.
  > | SHT_RISCV_ATTRIBUTES  | 0x70000003  | none
  > | Tag_RISCV_stack_align               |        4 | uleb128        | Indicates the stack alignment requirement in bytes.
  > | Tag_RISCV_arch                      |        5 | NTBS           | Indicates the target architecture of this object.
  > | Tag_RISCV_unaligned_access          |        6 | uleb128        | Indicates whether to impose unaligned memory accesses in code generation.
  > | Tag_RISCV_priv_spec                 |        8 | uleb128        | *Deprecated*, indicates the major version of the privileged specification.
  > | Tag_RISCV_atomic_abi                |       14 | uleb128        | Indicates which version of the atomics ABI is being used.
  > | Tag_RISCV_x3_reg_usage              |       16 | uleb128        | Indicates the usage definition of the X3 register.
  > default value is 16 for RV32I or RV64I, and 4 for RV32E.
  > The linker should report erros if link object files with different `Tag_RISCV_stack_align` values.
  > The linker should merge the different architectures into a superset when
  > the linker should set this field into 1 if any of the input objects has
  > | A6C and A7          | No          | -
  > 0:: This object uses `x3` as a fixed register with unknown purpose.
  > 1:: This object uses `x3` as the global pointer, for relaxation purposes.
  > 2:: This object uses `x3` as the shadow stack pointer.
  > 3:: This object uses `X3` as a temporary register.
  > combined. However, an exception exists: the value `0` can merge with `1` or `2`
  > | Tag_RISCV_priv_spec_minor           |       10 | uleb128        | *Deprecated*, indicates the minor version of the privileged specification.
  > | Tag_RISCV_priv_spec_revision        |       12 | uleb128        | *Deprecated*, indicates the revision version of the privileged specification.
  > | 0     | UNKNOWN  | This object uses unknown atomic ABI.
  > | 1     | A6C      | This object uses the A6 classical atomic ABI, which is defined in table A.6 in <<riscv-unpriv-20191213>>.
  > | 2     | A6S      | This object uses the strengthened A6 ABI, which uses the atomic mapping defined by <<Mappings from C/{Cpp} primitives to RISC-V primitives>> and does not rely on any note 3 annotated mappings.
  > | 3     | A7       | This object uses the A7 atomic ABI, which uses the atomic mapping defined by <<Mappings from C/{Cpp} primitives to RISC-V primitives>> and may rely on note 3 annotated mappings.

## S30

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: Global-pointer relaxation: conditions, gp initialisation by startup code with relaxation disabled, x3_reg_usage default, __global_pointer$ in dynsym.
- Quotes:
  >   Condition:: Global-pointer relaxation requires that Tag_RISCV_x3_reg_usage
  >   must be 0 or 1, and offset between global-pointer and symbol is within +-2KiB,
  > **Global Pointer**: It is assumed that program startup code will load the value
  > of the `__global_pointer$` symbol into register `gp` (aka `x3`).
  > NOTE: This relaxation requires the program to initialize the `gp` register with
  > linker relaxation to prevent initialization instruction relaxed into a NOP-like
  > instruction (e.g. `mv gp, gp`).
  >     .option norelax
  > 1:  auipc gp, %pcrel_hi(__global_pointer$)
  > NOTE: Tag_RISCV_x3_reg_usage is treated as 0 if it is not present.
  > `__global_pointer$` must be exported in the dynamic symbol table of dynamically-linked
  > executables if there are any GP-relative accesses present in the executable.

## S31

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: The linker relaxes only where R_RISCV_RELAX sits at the same position as a candidate relocation.
- Quotes:
  > The linker should only perform such relaxations when a R_RISCV_RELAX relocation
  > is at the same position as a candidate relocation.

## S32

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: R_RISCV_ALIGN: linker can only delete bytes, so assembler/compiler inserts padding plus an ALIGN relocation when relaxation is possible.
- Quotes:
  > relocation is only required if the containing section has any `R_RISCV_RELAX`
  > To ensure the linker can always satisfy the required alignment solely by
  > deleting bytes, the compiler or assembler must emit a `R_RISCV_ALIGN` relocation
  > NOTE: `R_RISCV_ALIGN` relocation is needed because linker relaxation can shrink

## S33

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: Mapping symbols $d / $x / $x<ISA>.
- Quotes:
  > The mapping symbol should set the type to `STT_NOTYPE`, binding to `STB_LOCAL`,
  > The mapping symbol for data(`$d`) indicates the start of a sequence of data
  > The mapping symbol for instruction(`$x`) indicates the start of a sequence of
  > | $x<ISA>  .2+| Start of a sequence of instructions with <ISA> extension.

## S34

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: STO_RISCV_VARIANT_CC, DT_RISCV_VARIANT_CC, deprecated PT_RISCV_ATTRIBUTES.
- Quotes:
  > Any functions that use registers in a way that is incompatible with
  > `STO_RISCV_VARIANT_CC`, as defined in <<Symbol Table>>.
  > | STO_RISCV_VARIANT_CC | 0x80
  > An object must have the dynamic tag `DT_RISCV_VARIANT_CC` if it has one or more
  > | DT_RISCV_VARIANT_CC | 0x70000001 | d_val | Platform specific | Platform specific
  > WARNING: `PT_RISCV_ATTRIBUTES` is deprecated.

## S35

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: Default PLT entry sequence uses t3 and jalr t1, t3; the PLT header uses t0-t3; the landing-pad style entry uses t2.
- Quotes:
  > 1:  auipc   t3, %pcrel_hi(function@.got.plt)
  >     jalr    t1, t3
  > Subsequent function entry stubs in the PLT take up 16 bytes.
  > 1:  auipc  t2, %pcrel_hi(.got.plt)
  > sub    t1, t1, t3               # shifted .got.plt offset + hdr size + 12
  > l[w|d] t0, PTRSIZE(t0)          # link map
  > jr     t3
  > auipc   t2, %pcrel_hi(function@.got.plt)
  > jalr    t1, t2

## S36

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: Call relaxation: AUIPC+JALR to JAL within +-1MiB; compressed forms within +-2KiB (C.JAL RV32 only).
- Quotes:
  >   Description:: This relaxation type can relax `AUIPC+JALR` into `JAL`.
  >   the PLT entry of the target symbol is within +-1MiB.
  >   Description:: This relaxation type can relax `AUIPC+JALR` into `C.JAL`
  >   instruction in the instruction sequence is `X1`/`RA` and if it is RV32.
  >   Description:: This relaxation type can relax `AUIPC+JALR` into `C.J`
  >   the PLT entry of the target symbol is within +-2KiB and rd operand of second

## S37

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Supports: Other relaxations: thread-pointer, zero-page, compressed LUI, GOT load. GOT-load relaxation needs R_RISCV_RELAX on both the GOT_HI20 and the PCREL_LO12_I; its results are c.li / addi rd,zero (absolute symbol) or auipc+addi (relative symbol).
- Quotes:
  >   Condition:: Offset between thread-pointer and thread-local symbol is within
  >   Condition:: The symbol address located within `0x0` ~ `0x7ff` or
  >   Condition:: The symbol address can be presented by a `C.LUI` plus an `ADDI`
  >   Description:: This relaxation can relax a GOT indirection into load
  >   - If the symbol is relative, it's bound at link time to be within the
  >   symbol should be within a range of +-2GiB.
  >   - Instruction associated with `R_RISCV_HI20` can be replaced with `C.LUI`.
  > - Both `R_RISCV_GOT_HI20` and `R_RISCV_PCREL_LO12_I` are marked with
  > c.li    tY, <symbol-value>
  > addi    tY, zero, <symbol-value>
  > Relaxation result (relative symbol):
  > auipc   tX, <hi>

## S40

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-dwarf.adoc
- Supports: DWARF register numbers for RISC-V.
- Quotes:
  > | 0 - 31       | x0 - x31      | Integer Registers
  > | 32 - 63      | f0 - f31      | Floating-point Registers
  > | 64           |               | Alternate Frame Return Column
  > | 96 - 127     | v0 - v31      | Vector Registers
  > | 4096 - 8191  |               | CSRs
  > The alternate frame return column is meant to be used when unwinding from
  > signal handlers, and stores the address where the signal handler will return

## S50

- URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dModifiers.html
- Supports: GNU as relocation modifiers and the relocations they produce (%hi, %lo, %pcrel_hi/lo, %got_pcrel_hi, %tprel_*, %tls_ie/gd_pcrel_hi).
- Quotes:
  > The low 12 bits of absolute address for symbol.
  > The high 20 bits of absolute address for symbol.  This is usually
  > The low 12 bits of relative address between pc and symbol.
  > The symbol is related to the high part instruction which is marked
  > The high 20 bits of relative address between pc and symbol.
  > The high 20 bits of relative address between pc and the GOT entry of
  > This is used purely to associate the R_RISCV_TPREL_ADD relocation for
  > TLS relaxation.  This one is only valid as the fourth operand to the normally
  > The high 20 bits of relative address between tp and symbol.  This is
  > auipc a5, %tls_ie_pcrel_hi(symbol) // R_RISCV_TLS_GOT_HI20
  > auipc a0, %tls_gd_pcrel_hi(symbol) // R_RISCV_TLS_GD_HI20

## S51

- URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dDirectives.html
- Supports: GNU as .option push/pop/relax/norelax and the gp-load example; .attribute directive and its tags.
- Quotes:
  > Pushes or pops the current option stack.
  > Enables or disables relaxation.  The RISC-V assembler and linker
  > specific set of options.  For example, since we relax addressing sequences to
  > shorter GP-relative sequences when possible the initial load of GP must not be
  > Set the object attribute tag to value.
  > Tag_RISCV_arch, Tag_RISCV_stack_align,
  > Tag_RISCV_unaligned_access, Tag_RISCV_priv_spec,
  > Tag_RISCV_priv_spec_minor, Tag_RISCV_priv_spec_revision.

## S52

- URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dOptions.html
- Supports: GNU as options: -mrelax is the default, -mno-relax disables linker relaxations; -mno-arch-attr suppresses the default attribute section.
- Quotes:
  > Take advantage of linker relaxations to reduce the number of instructions
  > required to materialize symbol addresses. (default)
  > -mno-relax
  > Don’t do linker relaxations.
  > -mno-arch-attr
  > Don’t generate the default riscv elf attribute section if the .attribute

## S53

- URL: https://sourceware.org/binutils/docs/as/CFI-directives.html
- Supports: GNU as CFI directives used for hand-written functions: section list incl. .sframe, startproc/endproc and `simple`, CFA rules, offset/rel_offset/val_offset, restore/undefined/register/same_value, remember/restore_state, return_column, signal_frame, escape. Section 7.13, read in full.
- Quotes:
  > .cfi_sections may be used to specify whether CFI directives
  > .sframe section. If section_list contains .eh_frame,
  > is .cfi_sections .eh_frame.
  > .cfi_startproc is used at the beginning of each function that
  > should have an entry in .eh_frame. It initializes some internal
  > Unless .cfi_startproc is used along with parameter simple
  > it also emits some architecture dependent initial CFI instructions.
  > .cfi_def_cfa defines a rule for computing CFA as: take
  > .cfi_def_cfa_register modifies a rule for computing CFA. From
  > .cfi_def_cfa_offset modifies a rule for computing CFA. Register
  > absolute offset that will be added to a defined register to compute
  > Same as .cfi_def_cfa_offset but offset is a relative
  > Previous value of register is saved at offset offset from
  > Previous value of register is CFA + offset.
  > This is often easier to use, because the number will match the
  > .cfi_restore says that the rule for register is now the
  > From now on the previous value of register can’t be restored anymore.
  > Previous value of register1 is saved in register register2.
  > Current value of register is the same like in the previous frame,
  > .cfi_remember_state pushes the set of rules for every register onto an
  > implicit stack, while .cfi_restore_state pops them off the stack and
  > Change return column register, i.e. the return address is either
  > Mark current function as signal trampoline.
  > Allows the user to add arbitrary bytes to the unwind info. One

## S54

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-asm-manual/main/src/asm-manual.adoc
- Supports: RISC-V asm manual: la is lla (non-PIC) or lga (PIC); .option pic/nopic; store pseudos need a scratch register; relocation function table. The asm manual expands `tail` through x6 (t1; x7 = t2 with Zicfilp) and `call` through x1.
- Quotes:
  > For non-PIC this is an alias for the `lla` pseudoinstruction documented below.
  > For PIC this is an alias for the `lga` pseudoinstruction documented below.
  > Set the code model to PIC (position independent code) or non-PIC. This will
  > the last operand specifies a scratch register used by the pseudo; its value is unpredictable following the pseudo.
  > |%hi(symbol)                 | Absolute (HI20)                | lui
  > |%pcrel_lo(label)            | PC-relative (LO12)             | load, store, add
  > |auipc x6, offset[31:12] +
  > jalr x0, offset[11:0](x6)
  > | It will use `x7` as scratch register when `Zicfilp` extension is available.
  > |auipc x1, offset[31:12] +

## S55

- URL: https://sourceware.org/binutils/docs/as/Struct.html
- Supports: GNU as `.struct expression` defines symbols as offsets in the absolute section.
- Quotes:
  > Switch to the absolute section, and set the section offset to expression,
  > field1:
  > This would define the symbol field1 to have the value 0, the symbol
  > field2 to have the value 4, and the symbol field3 to have the
  > value 8. Assembly would be left in the absolute section, and you would need to

## S81

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/699b8f1b8e2086a54834f5a44de8ee62651a474f/riscv-cc.adoc
- Supports: One-real-plus-one-integer struct under the hardware FP convention: width limits, needs one free FP and one free integer arg register, narrow integer leaves remaining bits unspecified, else integer convention.
- Quotes:
  > A struct containing one floating-point real and one integer (or bitfield), in
  > either order, is passed in a floating-point register and an integer register,
  > provided the floating-point real is no more than ABI_FLEN bits wide and the
  > integer is no more than XLEN bits wide, and at least one floating-point
  > argument register and at least one integer argument register is available.
  > If the struct is passed in this manner, and the integer is narrower than XLEN
  > bits, the remaining bits are unspecified.
  > If the struct is not passed in this manner, then it is passed according to the
  > integer calling convention.

## S82

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/699b8f1b8e2086a54834f5a44de8ee62651a474f/riscv-elf.adoc
- Supports: e_flags bit 0x40 EF_RISCV_RVY (pure-capability RVY ABI); its calling conventions not yet defined.
- Quotes:
  > EF_RISCV_RVY (0x00000040)::: This bit is set when the binary targets the
  > <<rvy-spec,RVY>> base ISA using a pure-capability ABI.
  > NOTE: The pure-capability RVY calling conventions are not yet defined in this specification.

## S60

- URL: https://gcc.gnu.org/onlinedocs/gcc/RISC-V-Options.html
- Supports: GCC -mabi semantics: ABI string meaning, -march/-mabi combinations, default is system dependent. GCC lists only ilp32/ilp32f/ilp32d and lp64/lp64f/lp64d: no lp64q. Of the e ABIs, gcc 13.3 accepts only ilp32e: `-mabi=lp64e` -> `valid arguments to '-mabi=' are: ilp32 ilp32d ilp32e ilp32f lp64 lp64d lp64f` (checked 2026-12-02; the page was not re-read for this).
- Quotes:
  > Specify integer and floating-point calling convention.  ABI-string
  > ‘-march=rv64ifd -mabi=lp64’, in which no floating-point arguments are
  > The default for this argument is system dependent; if you want a specific
  > invalid because the ABI requires 64-bit values be passed in F registers, but F
  > calling convention you should specify one explicitly.  The valid calling
  > ‘lp64f’, and ‘lp64d’.  Some calling conventions are impossible to

## S61

- URL: https://gcc.gnu.org/onlinedocs/gcc/RISC-V-Options.html
- Supports: GCC -mcmodel=medlow (default) / medany semantics; -mrelax default.
- Quotes:
  > Generate code for the medium-low code model. The program and its statically
  > This is the default code model unless GCC has been
  > The code generated by the medium-any code model is position-independent, but is
  > not guaranteed to function correctly when linked into position-independent
  > required to materialize symbol addresses. The default is to take advantage of

## S70

- URL: https://man7.org/linux/man-pages/man2/syscall.2.html
- Supports: Linux syscall(2): riscv uses ecall, number in a7, return in a0/a1, arguments in a0-a5.
- Quotes:
  > riscv       ecall                 a7      a0   a1   -
  > riscv         a0    a1    a2    a3    a4    a5    -

## S80

- URL: https://docs.kernel.org/arch/riscv/vector.html
- Supports: Linux: vector registers are clobbered by system calls.
- Quotes:
  > clobbered by system calls.

## E (empirical evidence, not URL-sourced)

Toolchain: GNU Binutils 2.42 (riscv64-linux-gnu-as/ld/objdump/readelf), QEMU 8.2.2 user mode, GDB 15.1 (gdb-multiarch), riscv64-linux-gnu-gcc 13.3.0. Each [E] claim in the reference is backed by the adjacent example, which `check_examples.py` assembles/links/runs, or by the commands shown. Additional one-off observations, all made on this host:

- `as -march=rv64gc` (no -mabi): `readelf -h` -> `Flags: 0x5, RVC, double-float ABI`; `-mabi=lp64` -> `0x1, RVC, soft-float ABI`; `-mabi=lp64f` -> `0x3, RVC, single-float ABI`; `-march=rv64imac` -> `0x1, RVC, soft-float ABI`.
- `as -march=rv64imac -mabi=lp64d`: `Error: ilp32d/lp64d ABI can't be used when d extension isn't supported`.
- `ld a_lp64d.o m_lp64.o`: `can't link soft-float modules with double-float modules` (likewise single vs double).
- Link at 0x100000000: `lui %hi` gives `relocation truncated to fit: R_RISCV_HI20 against `var'`; `auipc %pcrel_hi` version exits 42 at both 0x10000 and 0x100000000.
- `%pcrel_lo(var)` (symbol instead of auipc label): `ld`: `dangerous relocation: %pcrel_lo missing matching %pcrel_hi`.
- Default ld relaxation turned `lbu a0, var` into `lbu a0,-2032(gp)`; with gp never initialised the program exits 139 under qemu-user; with the `.option norelax` init block it exits 42.
- At `_start` under qemu-user: `sp & 15 == 0`, `gp == 0`, `tp == 0`, `0(sp) == argc`.
- `call fact` assembled to `auipc ra / jalr ra` with `R_RISCV_CALL_PLT` + `R_RISCV_RELAX` and linked to `jal ra, <fact>`; `tail ext` -> `auipc t1 / jr t1` with `R_RISCV_CALL_PLT`.
- `as -fpic`: `la a0, ext` -> `auipc` `R_RISCV_GOT_HI20` + `ld` `R_RISCV_PCREL_LO12_I`; `la.tls.ie` -> `R_RISCV_TLS_GOT_HI20`; `la.tls.gd` -> `R_RISCV_TLS_GD_HI20`.
- binutils 2.42 `as` rejects `%tlsdesc_hi/%tlsdesc_load_lo/%tlsdesc_add_lo/%tlsdesc_call` ("illegal operands") and the `la.tlsdesc` pseudo ("unrecognized opcode").
- ld 2.42, `-static`, `la a0, var` under `-fpic` with a global `var` in `.data`: the GOT load was left as `auipc`+`ld` (no GOT-load relaxation observed).
- Local-exec TLS in a static link with `tp` pointing at a data block: `counter` resolved to TP offset 0 (`sw t0,0(tp)` after relaxation).
- `readelf -A` on default `as -march=rv64gcv_zba_zbb_zbs` output shows only `Tag_RISCV_arch`; `.attribute stack_align, 16` adds `Tag_RISCV_stack_align: 16-bytes`; `-mno-arch-attr` emits no attributes section; merging rv64i and rv64imac objects gives `Tag_RISCV_arch: "rv64i2p0_m2p0_a2p0_c2p0_zmmul1p0"` and e_flags RVC.
- `.cfi_offset fs0` -> `DW_CFA_offset: r40 (fs0)`; `.cfi_offset 104` -> `DW_CFA_offset_extended: r104 (v8)`; `.cfi_offset ra/s0/s1` -> r1/r8/r9; `.cfi_startproc` puts `DW_CFA_def_cfa_register: r2 (sp)` in the CIE with return address column 1.
- gdb-multiarch 15.1 over `qemu-riscv64-static -g`: with CFI, `bt` shows 6 frames of the recursive `fact`; with every `.cfi_*` line removed: `#1 0x...100d6 in fact ()` then `Backtrace stopped: frame did not save the PC`.
- `.p2align 4` at offset 0 in relaxed `.text` assembled to 14 bytes of nop padding with `R_RISCV_ALIGN *ABS*+0xe`; with `-mno-relax` no RELAX/ALIGN relocations and ld performed no gp relaxation.
- `zext.w a0, a1` with `-march=rv64gc_zba` -> `zext.w` (`add.uw`); with `-march=rv64gc` -> `slli a0,a1,0x20; srli a0,a0,0x20`.
- Boundary links (`ld -Ttext=T -Tdata=D`, no relax): `lui %hi(var)` + `lbu %lo(var)` with `var` at 0x7ffff7ff links and exits 42; at 0x7ffff800 `ld` reports `relocation truncated to fit: R_RISCV_HI20 against symbol `var' defined in .data section`. `auipc %pcrel_hi` with `var` PC+0x7ffff7ff links and exits 42; at PC+0x80000000 `ld` reports `relocation truncated to fit: R_RISCV_PCREL_HI20`.
- `-march=rv64gcq -mabi=lp64q` -> `Flags: 0x7, RVC, quad-float ABI`; `-march=rv64gc -mabi=lp64q` -> `Error: ilp32q/lp64q ABI can't be used when q extension isn't supported`; `-march=rv64imafc` (no -mabi) -> `0x1, RVC, soft-float ABI`. Link of lp64d with lp64 / lp64f / lp64e objects: `can't link soft-float modules with double-float modules` / `can't link single-float modules with double-float modules` / `can't link soft-float modules with double-float modules`, each followed by `failed to merge target specific data`. `-march=rv64g` (no C) object linked with an rv64gc object -> `Flags: 0x5` (RVC OR-ed); `-march=rv64gc_ztso` object linked with rv64gc -> `0x15` (TSO OR-ed).
- Explicit-operand forms and RELAX (`as -march=rv64gc`, relax on): `lui %hi` / `%lo`, `auipc %pcrel_hi` / `%pcrel_lo`, `%tprel_hi` / `%tprel_add` / `%tprel_lo` and the `%pcrel_lo` after `%got_pcrel_hi` each carry `R_RISCV_RELAX`; the `auipc` carrying `%got_pcrel_hi` (`R_RISCV_GOT_HI20`) does not. `la a0, ext` under `-fpic` and `lga` give GOT_HI20 plus RELAX on the `auipc`. `j ext` and `beq` to an undefined symbol carry `R_RISCV_JAL` with no RELAX. `tail ext` -> `auipc t1` / `jalr zero,0(t1)`, `call t0, ext` -> `auipc t1` / `jalr t0,0(t1)`; `tail ext, t2` -> `illegal operands`; `-march=rv64gc_zicfilp` -> `unknown prefixed ISA extension`.
- `call far` with `far` 0xFF000 bytes after the call links to `jal ra,<far>`; with 0x200000 bytes it stays `auipc ra` / `jalr ra,16(ra)` and runs (exit 7).
- gp init without `.option norelax` (`auipc gp,%pcrel_hi(__global_pointer$)` + `addi gp,gp,%pcrel_lo`): ld relaxes it to `addi gp,gp,0`, gp stays 0, exit 139. `ld --no-relax` on the program with no gp init: exit 42 and `auipc`/`lbu 46(a0)` forms kept.
- ld 2.42 and attributes: linking two objects where either carries `.attribute 14, N` or `.attribute 16, N` segfaulted (exit 139) in every combination tried (A6C+A7, A6C+UNKNOWN, 0+1, 1+3, 1+plain, same value twice); one object alone links; two objects without those tags link. `readelf -A` prints `Tag_unknown_16`. `unaligned_access` 0 + 1 merged to `Tag_RISCV_unaligned_access: Unaligned access`; `stack_align` 8 + 16 -> `ld: error: s16.o use 16-byte stack aligned but the output use 8-byte stack aligned`. `.attribute arch/stack_align/unaligned_access` short names and the long `Tag_RISCV_*` names are both accepted.
- `.cfi_startproc simple` emits no initial CIE instructions; `.cfi_offset 4096+0x300` -> `r4864 (mstatus)`; `.cfi_offset 64` -> `DW_CFA_offset_extended: r64`.
- ld 2.42 `-static`, `la a0, var` under `-fpic` (GOT_HI20 + RELAX present in the object, `.got` section created): the output keeps `auipc` + `ld -312(a0)`; same for a local (non-.globl) `var`.
- gp crash diagnosis (`lbu a0, var; la a1, var; lbu a1,0(a1)` with `.data` `pad: .skip 16` / `var: .byte 21`, no gp init, `as -march=rv64gc`, default ld): exit 139; `objdump -d` shows `lbu a0,-2032(gp)` and `addi a1,gp,-2032`; `__global_pointer$` = 0x118fe (`readelf -s`); gdb-multiarch over `qemu-riscv64-static -g`: `Program received signal SIGSEGV` at the first `lbu`, `p/x $gp` = 0x0. `as -mno-relax`, `.option norelax` as first line, and `ld --no-relax` each give exit 42 (the `.option norelax` object has no RELAX relocations).
- TLS example fragility: with `la tp, tlsblk` not wrapped in `.option norelax`, `.data` `tlsblk` at gp-2048 (0x12000) stayed `auipc`+`addi`, but after adding `.skip 16` before it (0x12010) ld produced `addi tp,gp,-2032` and the program exited 139.
- Struct example: a record macro using `.org 9b + REC_xxx` before each field assembles and runs (exit 59 for the two records in the reference, the second with the top bit set in kind/port/id); `REC_ID` = 1, `REC_PORT` = 4, `REC_VAL` = 16 or `REC_SIZE` = 16 gives `Error: attempt to move .org backwards`; `REC_SIZE` = 32 or `REC_FLAG` = 17 still exits 59 (self-consistent layout); swapping `lbu`/`lhu`/`lwu` for `lb`/`lh`/`lw` (one at a time) exits 58 (with the earlier all-small data, exit 96, the swap was invisible). `.if node1 - node0 != REC_SIZE` gives `non-constant expression in ".if" statement` on this riscv `as`, so it cannot be used as the layout assertion. `.struct 0` + `label: .struct label + N` chain assembles and a `li a0, r_val` exits 8. Host `gcc` (x86-64, not RISC-V) `offsetof`/`sizeof`/`_Alignof` for `struct rec { uint8_t kind; uint16_t port; uint32_t id; uint64_t val; uint8_t flag; }` after dropping the pointer member: same numbers as the reference lists (0 2 4 8 16, size 24, align 8); with `struct rec *next` between `val` and `flag` the host gives next 16, flag 24, size 32.
- CFI early epilogue (sp-only frame, `.cfi_remember_state` before the epilogue, `.cfi_restore_state` after `ret`, run under qemu-user: exit 8 for a recursive 2*n): `readelf --debug-dump=frames` FDE shows `DW_CFA_def_cfa_offset: 16`, `DW_CFA_offset: r1 (ra) at cfa-8`, `DW_CFA_remember_state`, `DW_CFA_restore: r1 (ra)`, `DW_CFA_def_cfa_offset: 0`, `DW_CFA_restore_state`. `.cfi_undefined ra` placed directly after the first `.cfi_startproc` lands in the CIE.
- gdb 15.1 over qemu `-g` on the reference's `fact` example (`as -g`): breakpoint at the `mul` line, `bt` = `#0 fact` ... `#4 _start ()` (every frame); with all `.cfi_*` lines removed: `#0 fact ()`, `#1 ... in fact ()`, then `Backtrace stopped: frame did not save the PC`.
- `.p2align 4` at offset 0: `-march=rv64gc` -> 14 bytes of padding + `R_RISCV_ALIGN` addend 0xe; with `-mno-relax` there are no relocations and no padding before the code: `.text` is 16 bytes, but `.p2align 4; li a0, 5` puts `li a0,5` at offset 0 and the rest is end-of-section nop fill (the 14-byte padding with relax puts it at 0xe).
- riscv64-linux-gnu-gcc 13.3.0 (added 2026-12-02): `_Static_assert` on `offsetof`/`sizeof`/`_Alignof` of `struct rec` (0 2 4 8 16, 24, 8) compiles; `flag` == 17 fails with `static assertion failed: "flag"`. `-O2`: `take_ld(1.0L)` -> `ld a0,0(a5); ld a1,8(a5)`; `take7(1..7, 1.0L)` -> `ld a7,0(a5)` + `sd a4,0(sp)` (high half); `struct {double d; int i;}` {2.0,-1} -> `fld fa0` + `li a0,-1`.
- Host `objdump -dr r.o` (x86-64 binutils 2.42) on a RISC-V object: `can't disassemble for architecture UNKNOWN!`; `riscv64-linux-gnu-objdump -dr` works.
- Branches, as 2.42 `-march=rv64gc`, same output with `-mno-relax`: `beq a0,a1,ext` (undefined) -> `bne a0,a1,8` + `j` `R_RISCV_JAL ext`; `beq` to a label in `.text.other` -> `bne` + `j` `R_RISCV_JAL loc`; `beq` to a `.globl` label in the same section -> `beq` `R_RISCV_BRANCH glob`.
- `as -mno-arch-attr` with `.attribute stack_align, 16`: `readelf -A` shows `Tag_RISCV_stack_align: 16-bytes` and `Tag_RISCV_arch`; without any `.attribute`, no attributes section.
- gp init without `.option norelax`: objdump prints `00018193  mv gp,gp` at `_start` (the `auipc` deleted), exit 139.
- CFI early epilogue with `.cfi_restore ra` / `.cfi_def_cfa_offset 0` also after the second `ld`/`addi`: FDE shows after `DW_CFA_restore_state` a second `DW_CFA_restore: r1 (ra)` and `DW_CFA_def_cfa_offset: 0`.
- CFI placement (`.option norvc`): with `.cfi_def_cfa_offset 16` written before `addi sp, sp, -16`, `readelf --debug-dump=frames` shows the rule with no `DW_CFA_advance_loc` (in force from the function's first byte); written after the `addi`, it follows `DW_CFA_advance_loc: 4`.
