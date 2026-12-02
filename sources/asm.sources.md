# Sources for references/assembler-gas-llvm.md

Every `[S#]` marker in the reference maps to one entry below. Each `>` line is copied verbatim from the page/file at the given URL; the line after it is the claim it supports.
Matching rules: for `.adoc`, source code and other raw files the quote is an exact substring of one physical line of the file (table rows keep their column padding). For GNU as and LLVM HTML pages the quote is an exact substring of the page text after removing tags, decoding entities and collapsing whitespace (the texinfo HTML wraps paragraphs across physical lines, so grep the stripped text, not the raw HTML).
Version pinning: GitHub files are pinned to the commit shown (the fetch date was 2026-12-02; `main`/`master` have moved on since). binutils files are members of the official release tarball `binutils-2.42.tar.xz` (same version as the installed `riscv64-linux-gnu-as`; `tar -xJf binutils-2.42.tar.xz binutils-2.42/<member>` then grep). The sourceware cgit/gitweb copies of the same tag are behind a bot-check page and cannot be fetched by scripts. The sourceware `as` manual HTML is the current (master) manual and is newer than 2.42; claims where 2.42 differs are proven with `[E]` in the reference, not here.
`[E]` markers have no entry here: they are proven by the command/example shown next to them in the reference.

## S1  RISC-V Assembly Programmer's Manual (asm-manual.adoc), pinned to commit 9d99308 of riscv-non-isa/riscv-asm-manual main

URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-asm-manual/9d993086319f068813de0c725aa56fa6c21a5409/src/asm-manual.adoc

> |nop                          | addi x0, x0, 0                                                | No operation |

Claim: nop = addi x0, x0, 0

> |li rd, immediate             | *Myriad sequences{fn-8}                                       | Load immediate |

Claim: li expands to "myriad sequences"

> |mv rd, rs                    | addi rd, rs, 0                                                | Copy register |

Claim: mv = addi rd, rs, 0

> |not rd, rs                   | xori rd, rs, -1                                               | Ones’ complement |

Claim: not = xori rd, rs, -1

> |neg rd, rs                   | sub rd, x0, rs                                                | Two’s complement |

Claim: neg = sub rd, x0, rs

> |negw rd, rs                  | subw rd, x0, rs                                               | Two’s complement word |

Claim: negw = subw rd, x0, rs

> |sext.w rd, rs                | addiw rd, rs, 0                                               | Sign extend word |

Claim: sext.w = addiw rd, rs, 0

> |slli rd, rs, XLEN - 8 +

Claim: sext.b expansion (slli/srai by XLEN-8)

> |This is a single instruction when `Zbb` extension is available.

Claim: sext.b/sext.h/zext.h become one instruction with Zbb

> |zext.b rd, rs                | andi rd, rs, 255                                              | Zero extend byte |

Claim: zext.b = andi rd, rs, 255

> |slli rd, rs, XLEN - 32 +

Claim: zext.w without Zba = slli/srli by XLEN-32

> |add.uw rd, rs, x0

Claim: zext.w with Zba = add.uw rd, rs, x0

> |seqz rd, rs                  | sltiu rd, rs, 1                                               | Set if = zero |

Claim: seqz = sltiu rd, rs, 1

> |snez rd, rs                  | sltu rd, x0, rs                                               | Set if != zero |

Claim: snez = sltu rd, x0, rs

> |sltz rd, rs                  | slt rd, rs, x0                                                | Set if < zero |

Claim: sltz = slt rd, rs, x0

> |sgtz rd, rs                  | slt rd, x0, rs                                                | Set if > zero |

Claim: sgtz = slt rd, x0, rs

> |sgt  rd, rs, rt              | slt rd, rt, rs                                                | Set if > |

Claim: sgt = slt rd, rt, rs

> |sgtu rd, rs, rt              | sltu rd, rt, rs                                               | Set if >, unsigned |

Claim: sgtu = sltu rd, rt, rs

> |fmv.s frd, frs               | fsgnj.s frd, frs, frs                                         | Copy single-precision register |

Claim: fmv.s = fsgnj.s frd, frs, frs

> |fabs.s frd, frs              | fsgnjx.s frd, frs, frs                                        | Single-precision absolute value |

Claim: fabs.s = fsgnjx.s frd, frs, frs

> |fneg.s frd, frs              | fsgnjn.s frd, frs, frs                                        | Single-precision negate |

Claim: fneg.s = fsgnjn.s frd, frs, frs

> |fgt.s rd, frs, frt           | flt.s rd, frt, frs                                            | Single-precision > |

Claim: fgt.s = flt.s rd, frt, frs

> |fge.s rd, frs, frt           | fle.s rd, frt, frs                                            | Single-precision >= |

Claim: fge.s = fle.s rd, frt, frs

> |beqz rs, offset              | beq rs, x0, offset                                            | Branch if = zero |

Claim: beqz = beq rs, x0, offset

> |bnez rs, offset              | bne rs, x0, offset                                            | Branch if != zero |

Claim: bnez = bne rs, x0, offset

> |blez rs, offset              | bge x0, rs, offset                                            | Branch if ≤ zero |

Claim: blez = bge x0, rs, offset

> |bgez rs, offset              | bge rs, x0, offset                                            | Branch if ≥ zero |

Claim: bgez = bge rs, x0, offset

> |bltz rs, offset              | blt rs, x0, offset                                            | Branch if < zero |

Claim: bltz = blt rs, x0, offset

> |bgtz rs, offset              | blt x0, rs, offset                                            | Branch if > zero |

Claim: bgtz = blt x0, rs, offset

> |bgt rs, rt, offset           | blt rt, rs, offset                                            | Branch if > |

Claim: bgt = blt rt, rs, offset

> |ble rs, rt, offset           | bge rt, rs, offset                                            | Branch if ≤ |

Claim: ble = bge rt, rs, offset

> |bgtu rs, rt, offset          | bltu rt, rs, offset                                           | Branch if >, unsigned |

Claim: bgtu = bltu rt, rs, offset

> |bleu rs, rt, offset          | bgeu rt, rs, offset                                           | Branch if ≤, unsigned |

Claim: bleu = bgeu rt, rs, offset

> |j offset                     | jal x0, offset                                                | Jump |

Claim: j = jal x0, offset

> |jal offset                   | jal x1, offset                                                | Jump and link |

Claim: jal offset = jal x1, offset

> |jr rs                        | jalr x0, 0(rs)                                                | Jump register |

Claim: jr rs = jalr x0, 0(rs)

> |jr offset(rs)                | jalr x0, offset(rs)                                           | Jump register plus offset |

Claim: jr offset(rs) = jalr x0, offset(rs)

> |jalr rs                      | jalr x1, 0(rs)                                                | Jump and link register |

Claim: jalr rs = jalr x1, 0(rs)

> |jalr offset(rs)              | jalr x1, offset(rs)                                           | Jump and link register plus offset |

Claim: jalr offset(rs) = jalr x1, offset(rs)

> |jalr rd, rs                  | jalr rd, 0(rs)                                                | Jump and link register |

Claim: jalr rd, rs = jalr rd, 0(rs)

> |ret                          | jalr x0, 0(x1)                                                | Return from subroutine |

Claim: ret = jalr x0, 0(x1)

> |call offset

Claim: call expansion (header cell)

> |auipc x1, offset[31:12] +

Claim: call = auipc x1 ... jalr x1

> |call rt, offset

Claim: call rt, offset form

> |auipc rt, offset[31:12] +

Claim: call rt/jump use auipc rt

> |tail offset

Claim: tail expansion header

> |auipc x6, offset[31:12] +

Claim: tail uses x6 (t1) as scratch

> | It will use `x7` as scratch register when `Zicfilp` extension is available.

Claim: tail uses x7 (t2) with Zicfilp

> |tail offset, rt

Claim: tail offset, rt form is documented

> |jump offset, rt

Claim: jump offset, rt = auipc rt + jalr x0

> |fence                        | fence iorw, iorw                                              | Fence on all memory and I/O |

Claim: fence = fence iorw, iorw

> |pause                        | fence w, 0                                                    | PAUSE hint |

Claim: pause = fence w, 0

> |la rd, symbol

Claim: la rows (nopic and pic variants)

> |auipc rd, symbol@GOT[31:12] +

Claim: PIC la / lga use the GOT

> |With `.option nopic` (Default)

Claim: la default is nopic

> |With `.option pic`

Claim: la under .option pic loads from GOT

> |lla rd, symbol

Claim: lla row

> |lga rd, symbol

Claim: lga row

> For non-PIC this is an alias for the `lla` pseudoinstruction documented below.

Claim: la = lla when non-PIC

> For PIC this is an alias for the `lga` pseudoinstruction documented below.

Claim: la = lga when PIC

> * `l{b|h|w|d} <rd>, <symbol expression>`: load byte, half word, word or double word from global{empty}

Claim: global load pseudos

> * `s{b|h|w|d} <rd>, <symbol expression>, <rt>`: store byte, half word, word or double word to global{empty}

Claim: global store pseudos take a scratch rt

> footnote:fn-2[the last operand specifies a scratch register used by the pseudo; its value is unpredictable following the pseudo.]

Claim: rt is clobbered by store/fl/fs pseudos

> footnote:fn-5[If the `Zicfilp` extension is available, `t2` is implicitly used as a scratch register. Otherwise,`t1` is implicitly used as a scratch register.]

Claim: tail scratch t2 with Zicfilp else t1

> |rdinstret[h] rd   | csrrs rd, instret[h], x0   | Read instructions-retired counter

Claim: rdinstret = csrrs rd, instret, x0

> |rdcycle[h] rd     | csrrs rd, cycle[h], x0     | Read cycle counter

Claim: rdcycle = csrrs rd, cycle, x0

> |rdtime[h] rd      | csrrs rd, time[h], x0      | Read real-time clock

Claim: rdtime = csrrs rd, time, x0

> |csrr rd, csr      | csrrs rd, csr, x0          | Read CSR

Claim: csrr = csrrs rd, csr, x0

> |csrw csr, rs      | csrrw x0, csr, rs          | Write CSR

Claim: csrw = csrrw x0, csr, rs

> |csrs csr, rs      | csrrs x0, csr, rs          | Set bits in CSR

Claim: csrs = csrrs x0, csr, rs

> |csrc csr, rs      | csrrc x0, csr, rs          | Clear bits in CSR

Claim: csrc = csrrc x0, csr, rs

> |csrwi csr, imm    | csrrwi x0, csr, imm        | Write CSR, immediate

Claim: csrwi = csrrwi x0, csr, imm

> |frcsr rd          | csrrs rd, fcsr, x0         | Read FP control/status register

Claim: frcsr = csrrs rd, fcsr, x0

> |fscsr rd, rs      | csrrw rd, fcsr, rs         | Swap FP control/status register

Claim: fscsr rd, rs = csrrw rd, fcsr, rs

> |frrm rd           | csrrs rd, frm, x0          | Read FP rounding mode

Claim: frrm = csrrs rd, frm, x0

> |fsrm rd, rs       | csrrw rd, frm, rs          | Swap FP rounding mode

Claim: fsrm rd, rs = csrrw rd, frm, rs

> |fsrmi rd, imm     | csrrwi rd, frm, imm        | Swap FP rounding mode, immediate

Claim: fsrmi = csrrwi rd, frm, imm

> |frflags rd        | csrrs rd, fflags, x0       | Read FP exception flags

Claim: frflags = csrrs rd, fflags, x0

> |fsflags rd, rs    | csrrw rd, fflags, rs       | Swap FP exception flags

Claim: fsflags rd, rs = csrrw rd, fflags, rs

> |fsflagsi rd, imm  | csrrwi rd, fflags, imm     | Swap FP exception flags, immediate

Claim: fsflagsi = csrrwi rd, fflags, imm

> Supported rounding modes are as follows (must be specified in lowercase):

Claim: rounding-mode operand names are lowercase

> * `rne`: round to nearest, ties to even

Claim: rne mode

> round-to-zero can be written as `fcvt.w.s a0, fa0, rtz`. If unspecified, the

Claim: rounding mode is an extra last operand; default dyn

> The `.align` directive for RISC-V is an alias to `.p2align`, which aligns to a

Claim: .align is an alias of .p2align

> power of two, so `.align 2` means align to 4 bytes. Because the definition of

Claim: .align n = 2^n bytes

> accept their immediate argument as an integer in the interval [-2048, 2047].

Claim: 12-bit signed immediate range

> The immediate argument to `lui` is an integer in the interval [0x0, 0xfffff].

Claim: lui immediate range

> Numeric labels are used for local references. References to local labels are

Claim: numeric local labels

> suffixed with 'f' for a forward reference or 'b' for a backwards reference.

Claim: 1f / 1b syntax

> The following example shows the `la` pseudoinstruction which is used to load

Claim: la description

> This option will be deprecated soon after `.option arch` has been widely

Claim: .option rvc/norvc to be deprecated

> NOTE: There is a difference between `.option rvc`/`.option norvc` and

Claim: rvc vs arch,+c difference

> `.option arch, +c`/`.option arch, -c`. The latter won't set EF_RISCV_RVC in the

Claim: manual claims arch,+c does not set EF_RISCV_RVC (contradicted on 2.42, see [E])

> The default behaviour is `.option noexact`.

Claim: .option exact/noexact exists in the manual

> Enabling `.option exact` implies `.option norelax` from that point onwards, so

Claim: exact implies norelax

> `.option exact` can be seen as a version of `.option norelax` which also affects

Claim: exact semantics

> NOTE: A code region followed by `.option relax` will emit

Claim: .option relax emits RELAX/ALIGN

> `R_RISCV_RELAX`/`R_RISCV_ALIGN` even if the linker does not support relaxation.

Claim: .option relax emits RELAX/ALIGN even without linker support

> NOTE: `.option arch, +` will also enable all required extensions, for example,

Claim: arch,+ enables implied extensions

> `.option arch, -` only disables the specific extension, so the result might be

Claim: arch,- only removes the named extension

> Branch Relaxation turns short branches of too long or unknown range into code

Claim: assembler branch relaxation

> When a conditional branch cannot reach a destination, the assembler will replace

Claim: far-branch expansion by the assembler

> * `.insn <value>` - emit a raw instruction with the given value

Claim: .insn raw form

> * `.insn <insn_length>, <value>` - the same, but also verify that the instruction length has the given value in bytes

Claim: .insn length form

> The order of the fields is achieved by grouping them and listing

Claim: .insn field ordering

>   opcode7, func3, func7, rd, rs1, rs2

Claim: .insn field order example

> |.type        | symbol, @function              | accepted for source compatibility

Claim: .type is accepted

> |.option      | {arch,rvc,norvc,pic,nopic,relax,norelax,push,pop} | RISC-V options. Refer to <<.option, .option>> for a more detailed description.

Claim: .option argument list

> |.attribute   | name, value                    | RISC-V object attributes, more detailed description see <<.attribute, .attribute>>.

Claim: .attribute directive

> |.variant_cc  | symbol_name                    | annotate the symbol with variant calling convention

Claim: .variant_cc directive

> |.dtprelword  | expression [, expression]*     | 32-bit thread local word

Claim: .dtprelword directive

> |.dword       | expression [, expression]*     | 64-bit comma separated words

Claim: .dword directive

> |.2byte       | expression [, expression]*     | 16-bit comma separated words

Claim: .2byte directive

> |.zero        | integer                        | zero bytes

Claim: .zero directive

> |.section     | [{.text,.data,.rodata,.bss}]   | emit section (if not present, default .text) and make current

Claim: .section shorthands

> `.attribute` take two arguments. The first argument of `.attribute` is the

Claim: .attribute arguments

> symbolic name of attribute or the attribute number, the prefix `Tag_RISCV_`

Claim: Tag_RISCV_ prefix may be omitted

> |%hi(symbol)                 | Absolute (HI20)                | lui

Claim: %hi = HI20 on lui

> |%lo(symbol)                 | Absolute (LO12)                | load, store, add

Claim: %lo = LO12 on load/store/add

> |%pcrel_hi(symbol)           | PC-relative (HI20)             | auipc

Claim: %pcrel_hi = auipc

> |%pcrel_lo(label)            | PC-relative (LO12)             | load, store, add

Claim: %pcrel_lo takes a label

> |%tprel_hi(symbol)           | TLS LE "Local Exec"            | lui

Claim: %tprel_hi on lui

> |%tprel_add(symbol)          | TLS LE "Local Exec"            | add

Claim: %tprel_add on add

> |%tls_ie_pcrel_hi(symbol) {asterisk}  | TLS IE "Initial Exec" (HI20)   | auipc

Claim: %tls_ie_pcrel_hi

> |%tls_gd_pcrel_hi(symbol) {asterisk}  | TLS GD "Global Dynamic" (HI20) | auipc

Claim: %tls_gd_pcrel_hi

> |%got_pcrel_hi(symbol) {asterisk}     | GOT PC-relative (HI20)         | auipc

Claim: %got_pcrel_hi

> {asterisk} These reuse %pcrel_lo(label) for their lower half

Claim: TLS/GOT hi operators reuse %pcrel_lo(label)

>    0: deadc537            lui a0,0xdeadc

Claim: RV32 li 0xdeadbeef = lui + addi

> - `UNIMP` : `C0001073`. This is an alias for `CSRRW x0, cycle, x0`. Since

Claim: UNIMP 32-bit encoding

> - `C.UNIMP`: `0000`. The all-zeroes pattern is not a valid instruction. Any

Claim: C.UNIMP = 0000

> |x8          | s0 _or_ fp  | saved register 0 _or_ frame pointer   | yes

Claim: x8 is s0 and fp (register ABI names)

> in the interval [0xfffff800, 0xffffffff] on RV32I, and

Claim: RV32 unsigned aliases of negative 12-bit immediates

> in [0xfffffffffffff800, 0xffffffffffffffff] on both RV32I and RV64I.

Claim: 64-bit unsigned aliases of negative 12-bit immediates

> in the C and C++ standards (i.e., decimal floating-point literals with decimal

Claim: manual: FP literals use C/C++ formats (2.42 only accepts hex-float in fli operands; see [E])

## S2  GNU as manual: RISC-V Options (binutils master docs)

URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dOptions.html

> Select the base isa, as specified by ISA or Profiles or Profies_ISA.

Claim: -march accepts ISA strings or profiles (master)

> Select the default isa spec version.

Claim: -misa-spec

> Select the privileged spec version.

Claim: -mpriv-spec

> Selects the ABI, which is either "ilp32" or "lp64", optionally followed

Claim: -mabi forms

> by "f", "d", or "q" to indicate single-precision, double-precision, or

Claim: -mabi f/d/q suffix

> Take advantage of linker relaxations to reduce the number of instructions

Claim: -mrelax

> required to materialize symbol addresses. (default)

Claim: -mrelax is default

> Generate position-independent code

Claim: -fpic

> Generate the default contents for the riscv elf attribute section if the

Claim: -march-attr

> Enable the CSR checking for the ISA-dependent CRS and the read-only CSR.

Claim: -mcsr-check

> Generate code for a little endian machine.

Claim: -mlittle-endian

## S3  GNU as manual: RISC-V Directives (binutils master docs)

URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dDirectives.html

> Align to the given boundary, with the size given as log2 the number of bytes to

Claim: .align on RISC-V is log2

> Pushes or pops the current option stack.

Claim: .option push/pop

> Enable the generation of base compressed instructions (C extension), or

Claim: .option rvc

> disable the generation of all compressed instructions (C and all Zc*

Claim: .option norvc disables C and Zc*

> Enables or disables position-independent code generation.

Claim: .option pic/nopic

> know what you’re doing, this should only be at the top of a file.

Claim: .option pic belongs at the top of a file

> Enables or disables relaxation.

Claim: .option relax/norelax

> Enables or disables the CSR checking.

Claim: .option csr-check

> Enable or reset the extensions for specific code region.

Claim: .option arch

> la gp, __global_pointer$

Claim: GP init must not be relaxed (inside push/norelax/pop)

> This directive permits the numeric representation of an instruction

Claim: .insn purpose

> an instruction; it is shown as data.

Claim: .word in text shows as data because of mapping symbols

> Emits signed or unsigned LEB128 values at the current position.

Claim: .uleb128/.sleb128

> accepts constant expressions, because symbol addresses can change with

Claim: LEB128 only takes constants / symbol differences

> Floating point constructors for the bfloat16 type, example usage:

Claim: .bfloat16 documented (master)

> Set the object attribute tag to value.

Claim: .attribute

> Tag_RISCV_arch, Tag_RISCV_stack_align,

Claim: .attribute tag names

## S4  GNU as manual: RISC-V Assembler Modifiers (binutils master docs)

URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dModifiers.html

> The low 12 bits of absolute address for symbol.

Claim: %lo

> The high 20 bits of absolute address for symbol.

Claim: %hi

> The symbol is related to the high part instruction which is marked

Claim: %pcrel_lo takes the label of the high-part instruction

> This is usually used with the %pcrel_lo modifier to represent a +/-2GB

Claim: %pcrel_hi range

> This is used purely to associate the R_RISCV_TPREL_ADD relocation for

Claim: %tprel_add

> 3 operand add instruction.

Claim: %tprel_add is the fourth operand of add

> Also, the pseudo la instruction with PIC has similar behavior.

Claim: la with PIC uses the GOT sequence

> The pseudo la.tls.ie instruction can be expended to

Claim: la.tls.ie pseudo

## S5  GNU as manual: RISC-V Instruction Formats (.insn) (binutils master docs)

URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dFormats.html

> R type: .insn r opcode7, funct3, funct7, rd, rs1, rs2

Claim: .insn r syntax

> I type: .insn i opcode7, funct3, rd, rs1, simm12

Claim: .insn i syntax

> U type: .insn u opcode7, rd, simm20

Claim: .insn u syntax

> CR type: .insn cr opcode2, funct4, rd, rs2

Claim: .insn cr syntax

> CI type: .insn ci opcode2, funct3, rd, simm6

Claim: .insn ci syntax

> Opcode space for customize instructions.

Claim: CUSTOM_0..3 opcode names

> An instruction is two or four bytes in length and must be aligned

Claim: instruction length/alignment

## S6  GNU as manual: RISC-V Object Attribute (binutils master docs)

URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dATTRIBUTE.html

> Tag_RISCV_arch contains a string for the target architecture taken from the

Claim: Tag_RISCV_arch from -march

> has to be recorded in the attribute as RV32I2P0 in which 2P0 stands

Claim: versions are explicit in the arch attribute

## S7  GNU as manual: RISC-V Floating Point (binutils master docs)

URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dFloating_002dPoint.html

> Error: improper fli value operand

Claim: fli strtof-mismatch error text

> fli.s ft1, 0x1p-4 # hex floating-point literal

Claim: hex floating-point literal is a valid fli.s operand (the page does not claim it for .float/.double)



## S8  GNU as manual: .align

URL: https://sourceware.org/binutils/docs/as/Align.html

> This inconsistency is due to the different behaviors of the various

Claim: .align semantics differ per target

> native assemblers for these systems which GAS must emulate.

Claim: .align semantics differ per target

## S9  GNU as manual: .p2align

URL: https://sourceware.org/binutils/docs/as/P2align.html

> number of low-order zero bits the location counter must have after

Claim: .p2align argument is log2

> counter until it is a multiple of 8.

Claim: .p2align 3 = 8-byte boundary

> it is the maximum number of bytes that should be skipped by this alignment

Claim: third argument is a skip limit

## S10  GNU as manual: .balign

URL: https://sourceware.org/binutils/docs/as/Balign.html

> alignment request in bytes.

Claim: .balign argument is bytes

## S11  GNU as manual: Symbol Names (internal symbols, numeric local labels)

URL: https://sourceware.org/binutils/docs/as/Symbol-Names.html

> An internal symbol is any symbol beginning with certain local label prefixes.

Claim: .L-style internal symbols

> normally not saved in object files.

Claim: internal symbols are not in the object file

> Numeric local labels are different from internal symbols.

Claim: numeric local labels

> There is no restriction on how you can use these labels, and you can reuse them

Claim: numeric labels are reusable

> So for example, the first 1: may be named .L1C-B1, and

Claim: numeric label internal naming

## S13  GNU as manual: .section

URL: https://sourceware.org/binutils/docs/as/Section.html

> This is one of the ELF section stack manipulation directives.  The others are

Claim: ELF .section form

> section is mergeable

Claim: M flag

> section contains zero terminated strings

Claim: S flag

> section is allocatable

Claim: a flag

## S14  GNU as manual: .macro

URL: https://sourceware.org/binutils/docs/as/Macro.html

> The commands .macro and .endm allow you to define macros that

Claim: .macro/.endm

> indicate whether all invocations must specify a non-blank value (through

Claim: :req qualifier

> When you call a macro, you can specify the argument values either by

Claim: positional or keyword macro args

> position, or by keyword.

Claim: positional or keyword macro args

> subject to the .purgem directive

Claim: .purgem is required to redefine a macro

## S15  RISC-V Toolchain Conventions (src/toolchain-conventions.adoc), pinned to commit 741b6ad

URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-toolchain-conventions/741b6adcc98e5641535fcb929ecaa37ca842d883/src/toolchain-conventions.adoc

> The compiler and assembler both accept the `-march` flag to specify the target

Claim: -march accepted by compiler and assembler

> `IMAFD_Zicsr_Zifencei` (version 20190608 or later) base and extensions,

Claim: g expansion depends on spec version

> . First letter must be `i`, `e` or `g`.

Claim: -march rule 1

> . Single-letter may be non-canonical order.

Claim: -march rule 2

> . Multi-letter may be non-canonical order.

Claim: -march rule 3

> . Multi-letter must be separated by underscore.

Claim: -march rule 4

> . Version separator(`p`) has higher priority than `p` extension.

Claim: -march rule 5

> NOTE: Any output of ISA string like `Tag_RISCV_arch` must be canonical order.

Claim: Tag_RISCV_arch is canonical

> Similar to the target ISA, the `-march` flag can be used to set the target

Claim: profiles in -march

> The profile name is expanded to its base ISA and mandatory extensions.

Claim: profile expansion

> `-march=rvi20u64_zbkb_zkne` equals `-march=rv64i_zbkb_zkne`

Claim: profile + extension example

> impossible combinations of `-march` and `-mabi` such as `-march=rv32i` and

Claim: -march/-mabi consistency

> objdump will default to showing pseudoinstructions and ABI register names. The

Claim: objdump default view

> `no-aliases` disassembler argument will ensure

Claim: -M no-aliases

> Perhaps surprisingly, the disassembler will default to hiding the difference

Claim: objdump hides RVC vs 32-bit

> within a single 2GiB address range, between the absolute addresses -2GiB and

Claim: medlow code model

> The assembler will produce compressed instructions whenever possible if the

Claim: assembler compresses automatically when C is enabled

## S16  RISC-V ELF psABI (riscv-elf.adoc), pinned to commit 56561cb

URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/56561cb3e7330fe99a98fd27457229707b2786ae/riscv-elf.adoc

> `R_RISCV_CALL` and `R_RISCV_CALL_PLT` relocations are associated with

Claim: call relocations

> interchangeable,  `R_RISCV_CALL` is deprecated, suggest using `R_RISCV_CALL_PLT`

Claim: R_RISCV_CALL deprecated

> Procedure call linker relaxation allows the `AUIPC+JALR` pair to be relaxed

Claim: call relaxation to jal

> HI20:: `(symbol_address + 0x800) >> 12`

Claim: absolute HI20 formula (R_RISCV_HI20 / LO12 pair; fetched 2026-12-02, line 1391)

> LO12:: `symbol_address`

Claim: absolute LO12 formula (fetched 2026-12-02, line 1392)

> HI20:: `(symbol_address - hi20_reloc_offset + 0x800) >> 12`

Claim: PC-relative HI20 formula

> LO12:: `symbol_address - hi20_reloc_offset`

Claim: PC-relative LO12 formula

> relocation label points to a valid HI20 PC-relative relocation pointing to

Claim: %pcrel_lo label constraint

> that can represent an even signed 21-bit offset (-1MiB to +1MiB-2).

Claim: R_RISCV_JAL range

> The relocation type `R_RISCV_ALIGN` marks a location that must be aligned to

Claim: R_RISCV_ALIGN

> and then insert `N` - <<IALIGN>> padding bytes before the location where we need to

Claim: alignment padding is N-IALIGN

> is the number of padding bytes.

Claim: R_RISCV_ALIGN addend is the number of padding bytes inserted (psABI)

## S17  binutils 2.42 gas/config/tc-riscv.c (the installed assembler version)

URL: https://ftp.gnu.org/gnu/binutils/binutils-2.42.tar.xz (member binutils-2.42/gas/config/tc-riscv.c)

> const char comment_chars[] = "#";

Claim: comment char

> const char line_separator_chars[] = ";";

Claim: statement separator

> as_warn (_("unrecognized .option directive: %s"), name);

Claim: unknown .option is a warning; no "exact" handler in 2.42

> as_bad (_(".option pop with no .option push"));

Claim: unbalanced pop error

> s->subset_list = riscv_rps_as.subset_list;

Claim: .option push saves the extension subset list

> /* Reduce to a signed 32-bit constant using SLLI and ADDI.  */

Claim: li algorithm for 64-bit constants

> while (((upper.X_add_number >> shift) & 1) == 0)

Claim: li shift = lowest set bit of upper part

> /* Simply emit LUI and/or ADDI to build a 32-bit signed constant.  */

Claim: li 32-bit path

> md_assemblef ("slli x%d, x%d, 0x%x", reg, reg, shift);

Claim: li uses slli

> /* Global PIC symbol.  */

Claim: la under PIC uses GOT

> else if ((riscv_opts.pic && mask == M_LA)

Claim: la under pic -> GOT for any symbol (no locality test)

> as_bad (_("offset too large"));

Claim: la/lla/lga offset error

> elf_flags |= EF_RISCV_RVC;

Claim: riscv_set_rvc sets EF_RISCV_RVC (called by .option arch when c/zca present)

> as_bad (_("improper CSR address (%"PRIu64")"),

Claim: CSR address error

> as_bad (_("improper CSRxI immediate (%"PRIu64")"),

Claim: CSRxI immediate error

> as_bad (_("unknown CSR `%s'"),

Claim: unknown CSR error

> as_bad (_("lui expression not in range 0..1048575"));

Claim: lui range error

> error.msg = _("illegal operands");

Claim: illegal operands error

> as_bad (_("unsupported large constant"));

Claim: large constant error

> /* Use at most one 2-byte NOP.  */

Claim: alignment NOP mix

> as_warn (_("invalid CSR `%s', needs `%s' extension"),

Claim: -mcsr-check warning

> as_bad ("ilp32d/lp64d ABI can't be used when d extension "

Claim: -mabi vs d extension

## S18  binutils 2.42 opcodes/riscv-opc.c (opcode/pseudo table of the installed assembler)

URL: https://ftp.gnu.org/gnu/binutils/binutils-2.42.tar.xz (member binutils-2.42/opcodes/riscv-opc.c)

> {"tail",        0, INSN_CLASS_I, "c",         (X_T1 << OP_SH_RS1), (int) M_CALL, NULL, INSN_MACRO },

Claim: tail uses t1 (X_T1) as scratch; only the 1-operand form exists

> {"call",        0, INSN_CLASS_I, "d,c",       (X_T1 << OP_SH_RS1), (int) M_CALL, NULL, INSN_MACRO },

Claim: call rd,sym uses X_T1 as the auipc temp

> {"la",          0, INSN_CLASS_I, "d,B",       0, (int) M_LA, match_rd_nonzero, INSN_MACRO },

Claim: la is a macro, rd must be nonzero

> {"li",          0, INSN_CLASS_I, "d,I",       0, (int) M_LI,  NULL, INSN_MACRO },

Claim: li is the M_LI macro

> {"unimp",       0, INSN_CLASS_C, "",          0, 0xffffU, match_opcode, INSN_ALIAS },

Claim: unimp is 0x0000 with C

> {"pause",       0, INSN_CLASS_ZIHINTPAUSE, "", MATCH_PAUSE, MASK_PAUSE, match_opcode, 0 },

Claim: pause requires zihintpause

> {"add",         0, INSN_CLASS_I, "d,s,j",     MATCH_ADDI, MASK_ADDI, match_opcode, INSN_ALIAS },

Claim: add rd,rs,imm is an alias of addi

> {"sub",         0, INSN_CLASS_I, "d,s,t",     MATCH_SUB, MASK_SUB, match_opcode, 0 },

Claim: the only integer `sub` row takes three registers; `grep -n '^{"sub"' riscv-opc.c` lists just this row and the C.SUB row, so there is no `d,s,j` alias (contrast the `add ... "d,s,j"` alias row above)

> {"addw",       64, INSN_CLASS_I, "d,s,j",     MATCH_ADDIW, MASK_ADDIW, match_opcode, INSN_ALIAS },

Claim: addw rd,rs,imm is an alias of addiw (RV64 only)

## S19  binutils 2.42 ld/ldmain.c (linker diagnostics)

URL: https://ftp.gnu.org/gnu/binutils/binutils-2.42.tar.xz (member binutils-2.42/ld/ldmain.c)

> relocation truncated to fit: %s against `%pT'

Claim: ld message text for overflowed relocations

> dangerous relocation: %s

Claim: ld message prefix for dangerous relocations

## S20  binutils 2.42 bfd/elfnn-riscv.c (RISC-V relocation processing)

URL: https://ftp.gnu.org/gnu/binutils/binutils-2.42.tar.xz (member binutils-2.42/bfd/elfnn-riscv.c)

> string = _("%pcrel_lo missing matching %pcrel_hi");

Claim: %pcrel_lo without matching HI20 is a dangerous relocation

## S28  binutils 2.42 bfd/elfxx-riscv.c (-march / ISA-string parser of the installed assembler)

URL: https://ftp.gnu.org/gnu/binutils/binutils-2.42.tar.xz (member binutils-2.42/bfd/elfxx-riscv.c)

> (_("%s: ISA string cannot contain uppercase letters"),

Claim: ISA strings must be lowercase

> _("%s: ISA string must begin with rv32 or rv64"),

Claim: ISA string prefix rule

> (_("%s: first ISA extension must be `e', `i' or `g'"),

Claim: first extension must be e/i/g

> (_("%s: unknown prefixed ISA extension `%s'"),

Claim: unknown z/s/x extension error

> (_("cannot find default versions of the ISA extension `%s'"),

Claim: b has no default version in 2.42

> (_("x ISA extension `%s' must be set with the versions"),

Claim: x extensions need explicit versions

> riscv_parse_add_implicit_subsets (rps);

Claim: after `.option arch` adds/removes a subset, the implicit-subset pass runs again (re-adding implied extensions)

> {"g", "d",

Claim: `g` implies `d` in the implicit table, so removing `d` while `g` stays in the list re-adds it

> {"d", "f",

Claim: `d` implies `f`

## S21  LLVM RISC-V Usage (docs, current)

URL: https://llvm.org/docs/RISCVUsage.html

> Unconditionally allowing instructions from zifencei, zicsr, zicntr, and

Claim: LLVM does not gate Zifencei/Zicsr/Zicntr/Zihpm instructions

> zihpm without gating them on the extensions being enabled.

Claim: LLVM does not gate Zifencei/Zicsr/Zicntr/Zihpm instructions

> Allowing CSRs to be named without gating on specific extensions.

Claim: LLVM accepts any CSR name

> The ordering of z*, s*, and x* prefixed extension names is not

Claim: z/s/x order not enforced

> enforced in user-specified ISA naming strings (e.g. -march).

Claim: z/s/x order not enforced

> Supported profile names can be passed using -march instead of a standard

Claim: LLVM supports profile names in -march

> To use an experimental extension from clang, you must add -menable-experimental-extensions to the command line

Claim: experimental extensions need a flag

## S22  LLVM RISCVAsmParser.cpp (commit 97f7027)

URL: https://raw.githubusercontent.com/llvm/llvm-project/97f70274082a1fa4b9727426a476372bfc0da6f1/llvm/lib/Target/RISCV/AsmParser/RISCVAsmParser.cpp

>     ParserOptions.IsPicEnabled = MOFI->isPositionIndependent();

Claim: initial PIC state from target

>   //   lla rdest, symbol

Claim: la = lla when non-PIC

>   //   lga rdest, symbol

Claim: la = lga when PIC

>     ParserOptions.IsPicEnabled = true;

Claim: .option pic

>     ParserOptions.IsPicEnabled = false;

Claim: .option nopic

>   if (Option == "exact") {

Claim: LLVM implements .option exact

>   if (Option == "arch") {

Claim: LLVM implements .option arch

> "unknown option, expected 'push', 'pop', "

Claim: unknown .option warning text

>       return "operand must be a constant 64-bit integer";

Claim: RV64 li operand diagnostic

>     return Range(std::numeric_limits<int32_t>::min(),

Claim: RV32 li range diagnostic (lower)

>                  std::numeric_limits<uint32_t>::max());

Claim: RV32 li range diagnostic (upper)

>                  "operand must be a valid system register name or an integer "

Claim: CSR diagnostic

>         Message.Message = "invalid operand for instruction";

Claim: generic operand diagnostic

>       Message.Message = "instruction requires the following:";

Claim: missing-extension diagnostic

>     return Error(IDLoc, "unrecognized instruction mnemonic" + Suggestion);

Claim: unknown mnemonic diagnostic

>       // Just convert to an addi. This allows compatibility with gas.

Claim: li reg, %lo(sym) becomes addi

>     // Try parsing .insn [ length , ] value

Claim: LLVM .insn [length,] value form

>     Parser.addAliasForDirective(".half", ".2byte");

Claim: .half alias

>     Parser.addAliasForDirective(".word", ".4byte");

Claim: .word alias

>     Parser.addAliasForDirective(".dword", ".8byte");

Claim: .dword alias

>   return Error(ErrorLoc, Msg + " [" + Twine(Lower) + ", " + Twine(Upper) + "]");

Claim: range diagnostics format

>     const Twine &Msg = "immediate must be an integer in the range") {

Claim: default immediate diagnostic text

## S23  LLVM RISCVInstrInfo.td (commit 97f7027)

URL: https://raw.githubusercontent.com/llvm/llvm-project/97f70274082a1fa4b9727426a476372bfc0da6f1/llvm/lib/Target/RISCV/RISCVInstrInfo.td

> def : InstAlias<"add $rd, $rs1, $imm12",

Claim: LLVM also accepts add rd, rs1, imm

> // Annoyingly we have to clobber X6 and X7 because the assembler may use Zicfilp

Claim: tail scratch register t1/t2

> // PseudoTAILReg is the asm form of "tail address, register" where the

Claim: LLVM has tail sym, reg

> def : InstAlias<"csrw $csr, $imm", (CSRRWI X0, csr_sysreg:$csr, uimm5:$imm)>;

Claim: csrw csr, imm alias

> def PseudoLongBEQ : LongBccPseudo;

Claim: LLVM defines long-branch pseudos for conditional branches (BEQ/BNE/BLT/BGE/BLTU/BGEU)

## S24  LLVM RISCVAsmBackend.cpp (commit 97f7027)

URL: https://raw.githubusercontent.com/llvm/llvm-project/97f70274082a1fa4b9727426a476372bfc0da6f1/llvm/lib/Target/RISCV/MCTargetDesc/RISCVAsmBackend.cpp

> // Given a compressed control flow instruction this function returns

Claim: assembler relaxation maps only compressed control-flow insns

>   case RISCV::C_BEQZ:

Claim: c.beqz relaxes to beq

>   case RISCV::C_J:

Claim: c.j relaxes to jal

>       Ctx.reportError(Fixup.getLoc(), "fixup value out of range");

Claim: out-of-range diagnostic

>       Ctx.reportError(Fixup.getLoc(), "fixup value must be 2-byte aligned");

Claim: alignment diagnostic

>     // For conditional branch instructions the immediate must be

Claim: branch range 4 KiB

>     return RISCV::PseudoLongBEQ;

Claim: getRelaxedOpcode maps BEQ to PseudoLongBEQ (conditional-branch relaxation exists at this commit)

>     return Offset > 4094 || Offset < -4096;

Claim: out-of-range test for fixup_riscv_branch drives relaxation

>     // We can only relax JAL if we have Xqcilb

Claim: plain jal is relaxable only with Xqcilb



## S25  LLVM RISCVMatInt.cpp (commit 97f7027)

URL: https://raw.githubusercontent.com/llvm/llvm-project/97f70274082a1fa4b9727426a476372bfc0da6f1/llvm/lib/Target/RISCV/MCTargetDesc/RISCVMatInt.cpp

>   // Use BSETI for a single bit that can't be expressed by a single LUI or ADDI.

Claim: Zbs BSETI in li

>   // Perform optimization with SH*ADD in the Zba extension.

Claim: Zba SH*ADD in li

>     // Try to use SLLI_UW for Val when it is uint32 but not int32.

Claim: Zba SLLI.UW in li

>   // Perform optimization with BCLRI in the Zbs extension.

Claim: Zbs BCLRI in li

## S26  LLVM RISCVMCAsmInfo.cpp (commit 97f7027)

URL: https://raw.githubusercontent.com/llvm/llvm-project/97f70274082a1fa4b9727426a476372bfc0da6f1/llvm/lib/Target/RISCV/MCTargetDesc/RISCVMCAsmInfo.cpp

>   CommentString = "#";

Claim: comment char #

>   AlignmentIsInBytes = false;

Claim: .align is log2 (power of two)

## S27  LLVM RISCVELFObjectWriter.cpp (commit 97f7027)

URL: https://raw.githubusercontent.com/llvm/llvm-project/97f70274082a1fa4b9727426a476372bfc0da6f1/llvm/lib/Target/RISCV/MCTargetDesc/RISCVELFObjectWriter.cpp

>     case RISCV::fixup_riscv_call:

Claim: call fixup

>       return ELF::R_RISCV_CALL_PLT;

Claim: LLVM emits R_RISCV_CALL_PLT for call

## S29  LLVM RISCVMCCodeEmitter.cpp (commit 97f7027)

URL: https://raw.githubusercontent.com/llvm/llvm-project/97f70274082a1fa4b9727426a476372bfc0da6f1/llvm/lib/Target/RISCV/MCTargetDesc/RISCVMCCodeEmitter.cpp

> void RISCVMCCodeEmitter::expandLongCondBr(const MCInst &MI,

Claim: LLVM expands the long conditional-branch pseudo in the MC layer

>     unsigned InvOpc = getInvertedBranchOp(Opcode);

Claim: long branch = inverted conditional branch ...

>   // Emit an unconditional jump to the destination.

Claim: ... over an unconditional `jal x0` to the destination

>         Opcode == RISCV::PseudoLongBNE ? RISCV::C_BEQZ : RISCV::C_BNEZ;

Claim: compressed inverted branch (c.beqz/c.bnez) is used for eq-tests of x8..x15 against x0 with Zca

## S30  GNU as manual: Preprocessing (binutils master docs)

URL: https://sourceware.org/binutils/docs/as/Preprocessing.html

> It does not do macro processing, include file handling, or anything else you may get from your C compiler’s preprocessor.

Claim: as has no C preprocessor (no #define, no #include)

> You can use the GNU C compiler driver to get other “CPP” style preprocessing by giving the input file a ‘.S’ suffix.

Claim: CPP-style preprocessing comes from the gcc driver and the .S suffix

## S31  GNU as manual: Comments (binutils master docs)

URL: https://sourceware.org/binutils/docs/as/Comments.html

> Anything from ‘/*’ through the next ‘*/’ is a comment.

Claim: /* */ comments are understood by as

> Anything from a line comment character up to the next newline is considered a comment and is ignored.

Claim: a line comment character starts a comment to end of line (RISC-V: #)

> To be compatible with past assemblers, lines that begin with ‘#’ have a special interpretation.

Claim: lines starting with # may carry line-number information

> Following the ‘#’ should be an absolute expression (see Expressions): the logical line number of the next line.

Claim: # <number> sets the logical line number (what cpp linemarkers rely on)

> Then a string (see Strings) is allowed: if present it is a new logical file name.

Claim: # <number> "file" sets the logical file name

> This feature is deprecated, and may disappear from future versions of as.

Claim: the # line-marker feature is deprecated in the manual

> If the first non-whitespace characters on the line are not numeric, the line is ignored.

Claim: a # line that is not a line marker is an ordinary comment (so #define/#if are ignored)

## S32  GCC manual: Options Controlling the Kind of Output (file suffixes, -x, -E)

URL: https://gcc.gnu.org/onlinedocs/gcc/Overall-Options.html

> file.s Assembler code.

Claim: .s is plain assembler

> file.S file.sx Assembler code that must be preprocessed.

Claim: .S/.sx are assembler that must be preprocessed

> assembler assembler-with-cpp

Claim: assembler-with-cpp is a valid -x language

> Input files that don’t require preprocessing are ignored.

Claim: gcc -E ignores files that need no preprocessing (a .s)

## S33  GCC manual: Options Controlling the Preprocessor (-P)

URL: https://gcc.gnu.org/onlinedocs/gcc/Preprocessor-Options.html

> Inhibit generation of linemarkers in the output from the preprocessor.

Claim: -P drops linemarkers

> This might be useful when running the preprocessor on something that is not C code, and will be sent to a program which might be confused by the linemarkers.

Claim: -P is meant for non-C output such as assembler

## S34  GNU CPP manual: Preprocessor Output (linemarkers)

URL: https://gcc.gnu.org/onlinedocs/cpp/Preprocessor-Output.html

> Source file name and line number information is conveyed by lines of the form

Claim: cpp emits linemarkers

## S35  GNU CPP manual: Standard Predefined Macros (__ASSEMBLER__)

URL: https://gcc.gnu.org/onlinedocs/cpp/Standard-Predefined-Macros.html

> __ASSEMBLER__ This macro is defined with value 1 when preprocessing assembly language.

Claim: __ASSEMBLER__ is 1 in assembler preprocessing

## S36  GNU CPP manual: Overview (cpp on non-C input)

URL: https://gcc.gnu.org/onlinedocs/cpp/Overview.html

> So is assembly, with caution.

Claim: cpp is usable on assembly, with caution

> Many of the problems can be avoided by writing C or C++ style comments instead of native language comments, and keeping macros simple.

Claim: use C-style comments and simple macros

## S37  GNU CPP manual: System-specific Predefined Macros

URL: https://gcc.gnu.org/onlinedocs/cpp/System-specific-Predefined-Macros.html

> it is common to find unix defined on Unix systems.

Claim: cpp historically predefines unprefixed system macros such as unix (the page does not name linux; that is [E] in the reference)

## S38  GNU CPP manual: Invocation (-undef)

URL: https://gcc.gnu.org/onlinedocs/cpp/Invocation.html

> Do not predefine any system-specific or GCC-specific macros.

Claim: -undef drops the system macros

> The standard predefined macros remain defined.

Claim: __ASSEMBLER__ (a standard predefined macro) survives -undef
