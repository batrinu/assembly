# Sources for tools-and-resources.md

Every `[Sn]` marker in the reference maps to one entry. Quotes are copied verbatim from the page at the URL, one source line per quote line (HTML pages: either a raw source line or the text after stripping tags and unescaping entities; curly quotes are the page's own). Fetched 2026-12-02. `[E]` markers in the reference are not entries here: they are commands run on the host, shown next to the claim. `unverified` marks claims with no source and no repro.

## S1

- URL: https://raw.githubusercontent.com/riscv-software-src/riscv-isa-sim/master/README.md
- Supports: Spike is a functional ISA simulator; supported extension versions; runs `spike pk hello`; sequentially consistent; gdb needs OpenOCD.
- Quotes:
  > Spike, the RISC-V ISA Simulator, implements a functional model of one or more
  > RISC-V harts.  It is named after the golden spike used to celebrate the
  > - V extension, v1.0 (_requires a 64-bit host_)
  > - Zba extension, v1.0
  > - Zbb extension, v1.0
  > - Zbs extension, v1.0
  > - Zicond extension, v1.0
  > - Conformance to both RVWMO and RVTSO (Spike is sequentially consistent)
  > Install spike (see Build Steps), riscv-gnu-toolchain, and riscv-pk.
  > $ spike pk hello
  > $ spike -d pk hello
  > An alternative to interactive debug mode is to attach using gdb. Because spike
  > tries to be like real hardware, you also need OpenOCD to do that.

## S2

- URL: https://raw.githubusercontent.com/riscv-software-src/riscv-isa-sim/master/spike_main/spike.cc
- Supports: Spike command-line options: --isa, -m, -l, -d, --log-commits.
- Quotes:
  > --isa=<name>          RISC-V ISA string [default %s]
  > -m<n>                 Provide <n> MiB of target memory [default 2048]
  > -d                    Interactive debug mode
  > -l                    Generate a log of execution
  > --log-commits         Generate a log of commits info

## S3

- URL: https://raw.githubusercontent.com/riscv-software-src/riscv-pk/master/README.md
- Supports: pk hosts statically-linked RISC-V ELF binaries and proxies I/O syscalls to the host.
- Quotes:
  > The RISC-V Proxy Kernel, `pk`, is a lightweight application execution
  > environment that can host statically-linked RISC-V ELF binaries.  It is
  > capability and thus handles I/O-related system calls by proxying them to

## S4

- URL: https://raw.githubusercontent.com/riscv/sail-riscv/master/README.md
- Supports: Sail RISC-V model: adopted by RISC-V International; assembly/encode/decode/semantics; runs ELF; config options; gdbserver; boots Linux; binary releases; experimental-extension flag (README lists only unratified extensions such as Zibi v0.6 behind it; V and B are in the default supported list, not behind the flag).
- Quotes:
  > [Sail](https://github.com/rems-project/sail). It has been adopted by RISC-V International.
  > encoders and decoders, and the instruction semantics. A [reading guide](doc/ReadingGuide.md)
  > $ build/c_emulator/sail_riscv_sim <elf-file>
  > using the `--print-default-config` option. To
  > `--config` option.
  > The simulator can offer a `gdbserver`-like endpoint for debuggers like
  > files and provides platform support sufficient to boot
  > Linux, FreeBSD and seL4.
  > Recent released versions of the model have binaries for the `x86_64`
  > and ARM `aarch64` Linux platforms, available
  > The following unratified extensions are supported and can be enabled using the `--enable-experimental-extensions` flag:
  > - Zibi extension for conditional branches with immediate operands, v0.6
  > - Svnapot extension for NAPOT Translation Contiguity, v1.0
  > - Svpbmt extension for Page-Based Memory Types, v1.0
  > - Shcounterenw extension for writable `hcounteren` enables for any supported counter, v1.0
  > These are verbatim excerpts from the model file containing the base instructions, [I/base_insts.sail](model/extensions/I/base_insts.sail), with a few comments added.

## S5

- URL: https://raw.githubusercontent.com/riscv/riscv-opcodes/master/README.md
- Supports: riscv-opcodes layout, naming policy, line grammar, mask/match artifacts, how to find an instruction, `make` needs uv.
- Quotes:
  > This repo enumerates standard RISC-V instruction opcodes and control and
  > status registers.  It also contains a script to convert them into several
  > tools and projects like Spike, PK, RISC-V Manual, etc.
  > ├── extensions             # instruction opcodes
  > ├── extensions/unratified  # unratified instruction opcodes
  > the `extensions` directory (if the instructions have been ratified) or the `extensions/unratified` directory. The exact
  > 1. `rv_x` - contains instructions common within the 32-bit and 64-bit modes of extension X.
  > lui     rd imm20 6..2=0x0D 1..0=3
  > - mask : a 32-bit hex value indicating the bits of the encodings that must be checked for legality of that instruction
  > - match : a 32-bit hex value indicating the values the encoding must take for the bits which are set as 1 in the mask above
  > - instr\_dict.json : This is always generated by parse.py and contains the
  > From the repository root, you can use `grep "^\s*<instr-name>" extensions/rv* extensions/unratified/rv*` OR run `make` and open
  > To generate all the above artifacts for all instructions currently checked in, simply run `make` from the root-directory. [`uv`](https://docs.astral.sh/uv/) is required (see [easy installation instructions](https://docs.astral.sh/uv/getting-started/installation/)).

## S6

- URL: https://raw.githubusercontent.com/riscv-software-src/riscv-tests/master/README.md
- Supports: riscv-tests: unit tests, test virtual machines, environments, PASS/FAIL macros, self-check caveat.
- Quotes:
  > This repository hosts unit tests for RISC-V processors.
  > `rv64ui` | RV64 user-level, integer only
  > `rv64uf` | RV64 user-level, integer and floating-point
  > `rv64uv` | RV64 user-level, integer, floating-point, and vector
  > `rv64si` | RV64 supervisor-level, integer only
  > `p` | virtual memory is disabled, only core 0 boots up
  > `v` | virtual memory is enabled
  > `RVTEST_CODE_BEGIN`, and continue until execution reaches an `RVTEST_PASS`
  > can explicitly fail by invoking the `RVTEST_FAIL` macro.
  > However, self-checks rely on correct functioning of the processor instructions
  > used to implement the self check (e.g., the branch) and so cannot be the only
  > https://github.com/riscv-collab/riscv-gnu-toolchain) package is installed.

## S7

- URL: https://raw.githubusercontent.com/riscv/riscv-arch-test/act4/README.md
- Supports: riscv-arch-test (ACT4): purpose, not verification tests, Sail as oracle, replaces riscof, supported toolchains, PASS/FAIL strings.
- Quotes:
  > The RISC-V Architectural Certification Tests (ACTs) are a set of assembly language tests intended to help test that a design faithfully implements the RISC-V specification. These are not verification tests and additional verification should be run on all processors.
  > a Makefile and Python based tool that replaces the deprecated riscof tool.
  > configured to match the DUT, to compute the expected results of each test.
  > The ACT4 Framework requires a UDB configuration file specifying the extensions and parameters supported by the DUT;
  > Only the latest release of each is officially supported and tested in CI.
  > Currently, that is GCC 15/Binutils 2.44 or LLVM/Clang 22.
  > The ACTs use the RISC-V Sail model to generate expected results. It is currently compatible with version 0.16 of the model.
  > `RVCP-SUMMARY: TEST PASSED - Test File "<test_name.S>"`
  > `RVCP-SUMMARY: TEST FAILED - Test File "<test_name.S>"`

## S8

- URL: https://godbolt.org/api/compilers/c?fields=id,name,instructionSet,semver
- Supports: Compiler Explorer lists RISC-V gcc and clang targets for C (JSON listing fetched 2026-12-02).
- Quotes:
  > {"id":"rv64-cgcctrunk","name":"RISC-V (64-bits) gcc (trunk)","instructionSet":"riscv64","semver":"(trunk)"}
  > {"id":"rv64-cgcc1420","name":"RISC-V (64-bits) gcc 14.2.0","instructionSet":"riscv64","semver":"14.2.0"}
  > "id":"rv64-cclang","name":"RISC-V rv64gc clang (trunk)"

## S10

- URL: https://raw.githubusercontent.com/wiki/TheThirdOne/rars/Environment-Calls.md
- Supports: RARS ecall ABI: number in a7, args a0-a6; 64-bit mode only considers low 32 bits; call table including Linux-compatible numbers.
- Quotes:
  > They can be called by loading the call number into `a7`, any other arguments into `a0`-`a6` and calling `ecall`.
  > Currently when in 64 bit mode, only the lower 32 bits will be considered and outputs will be sign extended from 32 to 64 bits.
  > Note: all registers besides the output are guaranteed not to change.
  > |PrintInt|1|Prints an integer|a0 = integer to print|N/A|
  > |PrintString|4|Prints a null-terminated string to the console|a0 = the address of the string|N/A|
  > |Exit|10|Exits the program with code 0|N/A|N/A|
  > |GetCWD|17|Writes the path of the current working directory into a buffer|
  > |Close|57|Close a file|a0 = the file descriptor to close|N/A|
  > |Read|63|Read from a file descriptor into a buffer|
  > a0 = the length read or -1 if error|
  > |Write|64|Write to a filedescriptor from a buffer|a0 = the file descriptor<br>a1 = the buffer address<br>a2 = the length to write|
  > |Exit2|93|Exits the program with a code|a0 = the number to exit with|N/A|
  > |Open|1024|Opens a file from a path <br>

## S12

- URL: https://raw.githubusercontent.com/wiki/kvakil/venus/Environmental-Calls.md
- Supports: Venus ecall ABI: ID in a0, arguments in a1-a7; ids 1, 4, 10, 17.
- Quotes:
  > To use an environmental call, load the ID into register `a0`, and load any arguments into `a1` - `a7`.
  > | 1          | print_int       | prints integer in `a1`
  > | 4          | print_string    | prints the null-terminated string whose address is in `a1`
  > | 10         | exit            | ends the program
  > | 17         | exit2           | ends the program with return code in `a1`

## S14

- URL: https://raw.githubusercontent.com/mortbopet/Ripes/master/docs/ecalls.md
- Supports: Ripes ecall ABI: number in a7, argument in a0; 2.0.0 table; 2.1.0+ documented in-app.
- Quotes:
  > All supported environment calls for your version of Ripes is described in the `Help-> System calls` menu, within the application.
  > ### Version 2.1.0 and later
  > ### Version 2.0.0
  > |  `a7`  |          `a0`         |     *Name*     |                          *Description*                         |
  > | 1  | (integer to print)  | print_int    | Prints the value located in `a0` as a signed integer         |
  > | 4  | (pointer to string) | print_string | Prints the null-terminated string located at address in `a0` |
  > | 10 | -                   | exit         | Halts the simulator|
  > | 93 | (status code) | exit | Halts the simulator and exits with status code in `a0` |

## S15

- URL: https://gitlab.com/luplab/rvcodecjs/-/raw/main/README.md
- Supports: rvcodec.js: web encoder/decoder, covered ISAs, maintenance state.
- Quotes:
  > **rvcodec.js** is a RISC-V instruction encoder/decoder available at
  > <https://luplab.gitlab.io/rvcodecjs/>.
  > - RV128I instruction set
  > - Rest of GC extensions
  > - Privileged instruction set *(partially)*
  > This project is now in semi-maintenance mode. The support for all base

## S17

- URL: https://msyksphinz-self.github.io/riscv-isadoc/html/index.html
- Supports: Community instruction-set reference; contents end at RV32C/RV64C and register definitions.
- Quotes:
  > RISC-V Instruction Set Specifications
  > RV32C, RV64C Instructions
  > Register Definitions
  > © Copyright 2019, msyksphinz

## S18

- URL: https://riscv.org/specifications/ratified/
- Supports: riscv.org ratified-specs landing page: stage rules (ratified extensions are never revised; no changes allowed; everything subject to change). The stage names themselves are not among the quotes.
- Quotes:
  > Ratified extensions are never revised.
  > These specifications are all free and publicly available.
  > No changes are allowed. Any necessary or desired modifications must be addressed through a follow-on extension.
  > Assume everything is subject to change.

## S19

- URL: https://docs.riscv.org/reference/home/index.html
- Supports: docs.riscv.org is the ratified specifications library; listed versions of ISA, profiles, SBI, psABI; PDF locations.
- Quotes:
  > Welcome to the RISC-V Ratified Specifications Library. This site provides access to all ratified RISC-V specifications.
  > Unprivileged ISA
  > v20260120
  > January 2026
  > Supervisor Binary Interface
  > v3.0
  > July 2025
  > Standard interface between supervisor software and firmware.
  > Application Binary Interface
  > November 2022
  > Application binary interface definitions for ELF tooling.
  > RVA23 Profile
  > October 2024
  > RISC-V Profiles
  > April 2023
  > RISC-V Profiles Version: v1.0 April 2023
  > RVA23 Profile Version: v1.0 October 2024
  > RVB23 Profile Version: v1.0 October 2024
  > Application Binary Interface Version: v1.0 November 2022
  > Supervisor Binary Interface Version: v3.0 July 2025
  > href="../isa/_attachments/riscv-unprivileged.pdf"
  > href="../isa/_attachments/riscv-privileged.pdf"
  > href="../abi/_attachments/riscv-abi.pdf"
  > href="../sbi/_attachments/riscv-sbi.pdf"
  > href="../rva23/_attachments/rva23-profile.pdf"

## S20

- URL: https://docs.riscv.org/reference/isa/index.html
- Supports: The ISA index redirects to the latest ratified version (v20260120 on 2026-12-02).
- Quotes:
  > Redirecting to the latest version: isa v20260120

## S21

- URL: https://riscv.atlassian.net/wiki/rest/api/content/16154732?expand=body.storage,version
- Supports: RISC-V International's 'Ratified ISA Extensions' table (Confluence, REST view of page 16154732): rule for hyperlinked rows, sample rows, page version/date.
- Quotes:
  > "title":"Ratified ISA Extensions"
  > "when":"2026-10-30T17:37:47.372Z"
  > If you are looking for documentation about a recently ratified extension that is not yet merged into the published specifications listed at the
  > Extensions with hyperlinks reflect specifications that are completely ratified by RISC-V but have not yet been merged into the final specifications.
  > Extensions without links can be found in the published RISC-V ISA specifications
  > RISC-V Integer Conditional (Zicond) operations extension
  > August 2026
  > Sspmp
  > RISC-V Bit-Manipulation ISA-extensions
  > November 2021
  > RISC-V Vector Extension
  > November 2021

## S22

- URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/README.md
- Supports: Official vs draft versions of the ISA manual: official on riscv.org, drafts on GitHub releases and snapshots.
- Quotes:
  > - **Official versions** of the specifications are available at the [RISC-V International website](https://riscv.org/specifications/).
  > - **Compiled versions of the most recent drafts** of the specifications can be found on the [GitHub releases page](https://github.com/riscv/riscv-isa-manual/releases/latest).
  > - [Unprivileged spec](https://riscv.github.io/riscv-isa-manual/snapshot/spec/#vol:unpriv)

## S23

- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/naming.html
- Supports: Ratified naming chapter (v20260120): case, underscores, Z/Ss/Sv/Sh/Sm/X prefixes, version syntax, G abbreviation, default version rule.
- Quotes:
  > Standard ISA extensions are given a name consisting of a single letter.
  > The ISA naming strings are case insensitive.
  > The first letter following the "Z" conventionally indicates the most closely related alphabetical extension category
  > We have also defined an abbreviation "G" to represent the
  > "IMAFDZicsr_Zifencei" base and extensions, as this is intended to
  > Underscores "_" may be used to separate ISA extensions to improve
  > Standard unprivileged extensions can also be named by using a single "Z" followed by an
  > separated from other multi-letter extensions by an underscore, e.g.,
  > architecture are prefixed with the letters "Sv", followed by an alphanumeric
  > prefixed with the letters "Ss", followed by an alphanumeric name. The name
  > with the letters "Sh".
  > letters "Sm".
  > Non-standard extensions are named by using a single "X" followed by the alphanumeric
  > numbers are divided into major and minor version numbers, separated by a
  > "p". If the minor version is "0", then "p0" can be omitted from
  > number. For example, "rv32i2p2"
  > means version 2.2 of RV32I, whereas "rv32i2_p2" means version 2.0 of RV32I with
  > We introduced the version numbering scheme with the second release.
  > version present at that time, e.g., "RV32I" is equivalent to
  > e.g., RV32IMACV is legal, whereas RV32IMAVC is not.

## S24

- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/colophon.html
- Supports: Unprivileged volume preface: the listed modules are ratified.
- Quotes:
  > all of which have been ratified:

## S25

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Supports: psABI: register preservation, gp/tp rule ("should not modify"), 128-bit stack alignment on entry and throughout execution, narrower integer scalars sign-extended to XLEN.
- Quotes:
  > | x1        | ra           | Return address         | No
  > | x2        | sp           | Stack pointer          | Yes
  > | x5 - x7   | t0 - t2      | Temporary registers    | No
  > | x10 - x17 | a0 - a7      | Argument registers     | No
  > | x28 - x31 | t3 - t6      | Temporary registers    | No
  > In the standard ABI, procedures should not modify the integer registers tp and
  > gp, because signal handlers may rely upon their values.
  > The stack grows downwards (towards lower addresses) and the stack pointer shall
  > be aligned to a 128-bit boundary upon procedure entry.
  > In the standard ABI, the stack pointer must remain
  > aligned throughout procedure execution. Non-standard ABI code must realign the
  > bits are widened according to the sign of their type up to 32 bits, then
  > sign-extended to XLEN bits.

## S26

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-toolchain-conventions/main/src/toolchain-conventions.adoc
- Supports: Toolchain conventions: `g` expansion, ISA string rules, profile expansion, objdump behaviour (hides compression, decodes RV32/64GC only).
- Quotes:
  > `IMAFD_Zicsr_Zifencei` (version 20190608 or later) base and extensions,
  > ISA, e.g. `rv32imafd`. The abbreviation `g` can be used to represent either
  > `IMAFD` (when targeting RISC-V ISA specification version 2.2 or earlier) or
  > specification. However, tools do not currently follow this specification
  > (input is case sensitive, ...).
  > to humans, so tools should accept the ISA string in non-canonical order to reduce
  > Single-letter may be non-canonical order.
  > Multi-letter may be non-canonical order.
  > Multi-letter must be separated by underscore.
  > rv32i_zicsrzifence   # Valid ISA string, but it will interpreted as rv32
  > `-march=rva22u64` equals `-march=rv64gcb_zic64b_zicbom_zicbop_zicboz_ziccamoa_ziccif_zicclsm_ziccrse_zicntr_zihpm_za64rs_zfhmin_zkt`
  > doesn't contain enough information to determine which variant of the RISC-V
  > any instruction whose encoding matches one of the standard RV32/RV64GC
  > Perhaps surprisingly, the disassembler will default to hiding the difference
  > between compressed (16-bit) instructions and their 32-bit equivalent. e.g.

## S27

- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-asm-manual/main/src/asm-manual.adoc
- Supports: RISC-V Assembly Programmer's Manual: .align semantics, pseudo-op scratch registers, immediate ranges, far branches, directives table.
- Quotes:
  > Open-source assemblers, such as GNU and LLVM assemblers, adhere to the
  > The `.align` directive for RISC-V is an alias to `.p2align`, which aligns to a
  > power of two, so `.align 2` means align to 4 bytes. Because the definition of
  > |.dword       | expression [, expression]*     | 64-bit comma separated words
  > |.word        | expression [, expression]*     | 32-bit comma separated words
  > accept their immediate argument as an integer in the interval [-2048, 2047].
  > footnote:fn-3[`ra` is implicitly used to save the return address.]
  > * `tail <symbol>, <rt>`: tail call away subroutine{empty}
  > footnote:fn-5[If the `Zicfilp` extension is available, `t2` is implicitly used as a scratch register. Otherwise,`t1` is implicitly used as a scratch register.]
  > * `jump <symbol>, <rt>`: jump to far-away label{empty}
  > * `l{b|h|w|d} <rd>, <symbol expression>`: load byte, half word, word or double word from global{empty}
  > footnote:fn-1[the first operand is implicitly used as a scratch register.]
  > footnote:fn-2[the last operand specifies a scratch register used by the pseudo; its value is unpredictable following the pseudo.]
  > When a conditional branch cannot reach a destination, the assembler will replace
  > these with far branches which use the longer offset available to unconditional

## S28

- URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dOptions.html
- Supports: GNU as RISC-V options: -march forms (including profiles in current docs), ELF attribute section.
- Quotes:
  > -march=ISA|Profiles|Profiles_ISA
  > Select the base isa, as specified by ISA or Profiles or Profies_ISA.
  > If this option and the architecture attributes aren’t set, then assembler
  > will check the default configure setting –with-arch=ISA.
  > Generate the default contents for the riscv elf attribute section if the
  > information that a linker or runtime loader needs to check compatibility.

## S29

- URL: https://sourceware.org/binutils/docs/as/RISC_002dV_002dDirectives.html
- Supports: GNU as RISC-V directives: .align is log2, .option norelax for gp, rvc/norvc, .insn, .half/.word/.dword.
- Quotes:
  > Align to the given boundary, with the size given as log2 the number of bytes to
  > Emits a half-word, word, or double-word value at the current position.
  > since we relax addressing sequences to
  > shorter GP-relative sequences when possible the initial load of GP must not be
  > .option norelax
  > la gp, __global_pointer$
  > disable the generation of all compressed instructions (C and all Zc*
  > extensions).  Instructions are opportunistically compressed by the RISC-V
  > ‘.insn r 0x33, 0, 0, a0, a1, a2’.

## S31

- URL: https://man7.org/linux/man-pages/man2/syscall.2.html
- Supports: Linux riscv syscall ABI: ecall, number in a7, results a0 and a1, no separate error register; arguments a0-a5.
- Quotes:
  > riscv       ecall                 a7      a0   a1   -
  > riscv         a0    a1    a2    a3    a4    a5    -
  > Arch/ABI    Instruction           System  Ret  Ret  Error    Notes

## S32

- URL: https://man7.org/linux/man-pages/man2/_exit.2.html
- Supports: Exit status is truncated to the low 8 bits.
- Quotes:
  > The value status & 0xFF is returned to the parent process as the

## S33

- URL: https://raw.githubusercontent.com/torvalds/linux/master/include/uapi/asm-generic/unistd.h
- Supports: asm-generic syscall numbers used by riscv64 (arch/riscv/include/uapi/asm/unistd.h includes the generic table); no `open`, only `openat`.
- Quotes:
  > #define __NR_io_destroy 1
  > #define __NR_io_getevents 4
  > #define __NR_getcwd 17
  > #define __NR_openat 56
  > #define __NR_close 57
  > #define __NR_read 63
  > #define __NR_write 64
  > #define __NR_exit 93
  > #define __NR_exit_group 94

## S34

- URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/vector.rst
- Supports: Linux: vector registers are clobbered by system calls.
- Quotes:
  > As indicated by version 1.0 of the V extension [1], vector registers are
  > clobbered by system calls.

## S35

- URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/uabi.rst
- Supports: Linux riscv user ABI: misaligned scalar accesses supported but slow.
- Quotes:
  > Misaligned scalar accesses are supported in userspace, but they may perform
  > poorly.  Misaligned vector accesses are only supported if the Zicclsm extension

## S36

- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/rv64.html
- Supports: RV64I: *W ops ignore upper 32 input bits and sign-extend; ADDIW/sext.w; LUI sign-extends; LW/LWU; shift amounts.
- Quotes:
  > instructions ignore the upper 32 bits of their inputs and always produce
  > 32-bit signed values, sign-extending them to 64 bits, i.e. bits XLEN-1
  > 32 bits of the result sign-extended to 64 bits. Note, ADDIW rd, rs1, 0
  > with zeros. The 32-bit result is sign-extended to 64 bits.
  > The LWU instruction, on the other hand, zero-extends the 32-bit value from
  > this to 64 bits before storing it in register rd for RV64I.
  > In RV64I, only the low 6 bits of rs2 are considered
  > results to 64 bits. The shift amount is given by rs2[4:0].

## S37

- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/rv32.html
- Supports: RV32I/RV64I base: x0 hardwired zero; branch and jump ranges; misaligned access behaviour is EEI-dependent.
- Quotes:
  > is hardwired with all bits equal to 0.
  > Jumps can therefore target a ±1 MiB range.
  > The conditional branch range is ±4 KiB.
  > Regardless of EEI, loads and stores whose effective addresses are
  > naturally aligned shall not raise an address-misaligned exception.
  > loads and stores that are not naturally aligned
  > may either complete execution successfully or raise an exception.

## S38

- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/m-st-ext.html
- Supports: M extension: division by zero returns all ones, remainder = dividend; no trap.
- Quotes:
  > The quotient of division by zero has all bits
  > set, and the remainder of division by zero equals the dividend.
  > with overflow is equal to the dividend, and the remainder is zero.

## S39

- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/a-st-ext.html
- Supports: Zalrsc constrained LR/SC loops and unconstrained sequences.
- Quotes:
  > The loop comprises only an LR/SC sequence and code to retry the
  > sequence in the case of failure, and must comprise at most 16
  > instructions placed sequentially in memory.
  > instruction set, excluding loads, stores, backward jumps, taken backward
  > branches, JALR, FENCE, and SYSTEM instructions.
  > LR/SC sequences that do not lie within constrained LR/SC loops are
  > unconstrained. Unconstrained LR/SC sequences might succeed on some
  > attempts on some implementations, but might never succeed on other

## S40

- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/zifencei.html
- Supports: Zifencei: FENCE.I is the only standard mechanism to make stores visible to instruction fetch on the same hart.
- Quotes:
  > FENCE.I instruction that provides explicit synchronization between
  > writes to instruction memory and instruction fetches on the same hart.
  > Currently, this instruction is the only standard mechanism to ensure

## S41

- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/v-st-ext.html
- Supports: V extension: vill makes dependent vector instructions raise illegal-instruction; reset state of vtype is only recommended.
- Quotes:
  > If the vill bit is set, then any attempt to execute a vector instruction
  > that depends upon vtype will raise an illegal-instruction exception.
  > It is recommended that at reset, vtype.vill is set, the

## S42

- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/calling-convention.html
- Supports: Vector calling convention placeholder appendix of the V spec (explicitly NOT authoritative; psABI is to specify it): vector state unspecified after a system call.
- Quotes:
  > In the RISC-V psABI, the vector registers v0-v31 are all caller-saved.
  > Executing a system call causes all caller-saved vector registers
  > (v0-v31, vl, vtype) and vstart to become unspecified.
  > Calling Convention for Vector State (Not authoritative - Placeholder Only)
  > is not considered frozen or part of the ratification process.

## S43

- URL: https://gitlab.com/qemu-project/qemu/-/raw/v8.2.2/docs/user/main.rst
- Supports: QEMU linux-user options: -cpu, -g, -d, -one-insn-per-tb, QEMU_STRACE; syscall translation.
- Quotes:
  > QEMU includes a generic system call translator. This means that the
  > Select CPU model (-cpu help for list and additional feature
  > Activate logging of the specified items (use '-d help' for a list of
  > Wait gdb connection to port
  > Run the emulation with one guest instruction per translation block.
  > Print system calls and arguments similar to the 'strace' program

## S44

- URL: https://gitlab.com/qemu-project/qemu/-/raw/v8.2.2/linux-user/riscv/target_elf.h
- Supports: QEMU 8.2.2 linux-user default RISC-V CPU model is `max`.
- Quotes:
  > static inline const char *cpu_get_model(uint32_t eflags)
  > return "max";

## S45

- URL: https://gitlab.com/qemu-project/qemu/-/raw/v8.2.2/docs/system/riscv/virt.rst
- Supports: QEMU system mode `virt` board is the generic recommended RISC-V machine.
- Quotes:
  > The ``virt`` board is a platform which does not correspond to any real hardware;
  > it is designed for use in virtual machines. It is the recommended board type

## S46

- URL: https://docs.riscv.org/reference/isa/v20260120/index.html
- Supports: ISA library page: available document versions, naming chapter, normative rules entry.
- Quotes:
  > 20260120
  > 20250508
  > 20240411
  > Chapter 36. ISA Extension Naming Conventions
  > Normative Rules

## S47

- URL: https://llvm.org/docs/RISCVUsage.html
- Supports: LLVM RISC-V: targets most recent ratified spec, carries experimental extensions without compatibility promises, ungated zicsr/zifencei.
- Quotes:
  > Unconditionally allowing instructions from zifencei, zicsr, zicntr, and
  > zihpm without gating them on the extensions being enabled. Previous
  > LLVM supports (to various degrees) a number of experimental extensions. All experimental extensions have experimental- as a prefix. There is explicitly no compatibility promised between versions of the toolchain, and regular users are strongly advised not to make use of experimental extensions before they reach ratification.
  > There have been a number of revisions to the RISC-V specifications. LLVM aims
  > to implement the most recent ratified version of the standard RISC-V base ISAs

## S48

- URL: https://llvm.org/docs/CommandGuide/llvm-mc.html
- Supports: llvm-mc: --disassemble of hex bytes, --show-encoding, -mattr.
- Quotes:
  > Parse a series of hex bytes, and print the result out as assembly syntax.
  > Show instruction encodings.
  > Target specific attributes (-mattr=help for details).

## S49

- URL: https://llvm.org/docs/CommandGuide/llvm-objdump.html
- Supports: llvm-objdump needs --mattr/--mcpu to disassemble some instruction sets.
- Quotes:
  > default. On the others, --mcpu or --mattr is needed to
  > enable some instruction sets. Disabled instructions are displayed as

## S50

- URL: http://www.riscvbook.com/
- Supports: The RISC-V Reader book page: price, reference card, glossary, free translations, Green Card link.
- Quotes:
  > The RISC-V Reader: An Open Architecture Atlas
  > $19.99
  > 2-page RISC-V Reference Card that summarizes all instructions
  > 50-page Instruction Glossary that defines every instruction in detail
  > Chinese (free PDF, or buy it)
  > Spanish (free PDF)
  > Portuguese (free PDF)
  > Korean ( free PDF , or buy it )
  > RISC-V Green Card
  > href="greencard-20181213.pdf"

## S51

- URL: https://raw.githubusercontent.com/johnwinans/rvalp/master/README.md
- Supports: rvalp: a free RISC-V assembly programming book; PDFs on the Releases page.
- Quotes:
  > RISC-V Assembly Language Programming
  > See the Releases page for pre-made PDF versions: https://github.com/johnwinans/rvalp/releases

## S52

- URL: https://raw.githubusercontent.com/jameslzhu/riscv-card/master/README.md
- Supports: RISC-V Reference Card by J. Zhu is unofficial, RV32I-based, not actively developed.
- Quotes:
  > An unofficial reference sheet for RISC-V, the free and libre instruction set from Berkeley.
  > - The base 32-bit ISA (RV32I), with opcode values and C-like descriptions
  > This repository is not actively developed, but pull requests are accepted for
  > - RISCV64 64-bit ISA support

## S54

- URL: https://danielmangum.com/categories/risc-v-bytes/
- Supports: Blog series (further reading, opened).
- Quotes:
  > <title>Category: RISC-v Bytes · Daniel Mangum</title>

## S55

- URL: https://github.com/riscv-collab/riscv-gnu-toolchain
- Supports: riscv-gnu-toolchain repository (opened).
- Quotes:
  > <title>GitHub - riscv-collab/riscv-gnu-toolchain: GNU toolchain for RISC-V, including GCC · GitHub</title>

## S56

- URL: https://riscv.github.io/riscv-unified-db/
- Supports: riscv-unified-db published artifacts (opened).
- Quotes:
  > <title>UnifiedDB continuous deployment artifacts for main</title>

## S57

- URL: https://godbolt.org/api/compilers/assembly?fields=id,name,instructionSet
- Supports: Compiler Explorer language `assembly` has RISC-V binutils assemblers, including 2.42.0 and 2.45.0.
- Quotes:
  > {"id":"gnuasriscv64g1420","name":"RISC-V binutils 2.42.0","instructionSet":"riscv64"}
  > {"id":"gnuasriscv64g1510","name":"RISC-V binutils 2.45.0","instructionSet":"riscv64"}

## S58

- URL: https://raw.githubusercontent.com/compiler-explorer/compiler-explorer/main/docs/API.md
- Supports: Compiler Explorer has a documented HTTP compile API: JSON replies need an Accept header (plain text otherwise), the request fields `source`/`options.userArguments`/`options.filters`/`lang`, the filter names and their true/false type, the result shape (`code`, `asm[].text`), and the recommendation to post JSON from a file with `--data-binary`. Fetched 2026-12-02.
- Quotes:
  > ### `GET /api/compilers/<language-id>` - return a list of compilers with matching language
  > ### `POST /api/compiler/<compiler-id>/compile` - perform a compilation
  > request's `Accept` header. To receive JSON responses, include `Accept: application/json` in your request headers; 
  > otherwise responses will be returned in plain text format.
  > "userArguments": "<Compiler-flags>",
  > "lang": "<lang-id (Optional)>",
  > The filters are a JSON object with `true`/`false` values. If not supplied, defaults are used.
  > Filters include `binary`, `binaryObject`, `labels`, `intel`, `directives`, `demangle`, `commentOnly`, `execute`, `libraryCode`, `trim`, and `debugCalls`, which correspond to the UI buttons on the HTML version.
  > When using curl with inline JSON, be careful of shell escaping issues. C++ code containing `<`, `>`, `&`, or other special characters can cause problems. **Recommended approach: save JSON to a file and use `--data-binary @filename`**.
  > "code": 0 if successful, else compiler return code,
  > "asm": [
  > "text": Assembly text,

## S59

- URL: https://github.com/johnwinans/rvalp/tree/master/book
- Supports: rvalp book directory names (rv32, rv32m, priv, toolchain).
- Quotes:
  > "name":"rv32","path":"book/rv32","contentType":"directory"
  > "name":"rv32m","path":"book/rv32m","contentType":"directory"
  > "name":"priv","path":"book/priv","contentType":"directory"
  > "name":"toolchain","path":"book/toolchain","contentType":"directory"

## S60

- URL: https://github.com/johnwinans/rvalp/releases
- Supports: rvalp releases page lists v0.18.4 with rvalp.pdf.
- Quotes:
  > v0.18.4

## S62

- URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/naming.adoc
- Supports: Draft (main branch) naming chapter, more detailed than the ratified text: Su prefix, canonical order list, default versions.
- Quotes:
  > Standard extensions that extend the user-level architecture are prefixed
  > the letters ext:su[].
  > . One-letter extensions, MAFDQCBVPH, in this order
  > . Z-prefixed extensions
  > . Su-prefixed extensions
  > . Ss-prefixed extensions
  > . Sv-prefixed extensions
  > . Sh-prefixed extensions
  > . Sm-prefixed extensions
  > . X-prefixed extensions
  > - Version 2 if the extension is one of the following extensions:
  > - Version 1 otherwise.
  > ext:i[], ext:e[], ext:m[], ext:a[], ext:f[], ext:d[], ext:q[], ext:c[],
  > ext:zicntr[], ext:zicsr[], ext:zifencei[], ext:zihintpause[], ext:zihpm[].
  > ext:xhwacha[] names the Hwacha vector-fetch ISA extension

## S63

- URL: https://raw.githubusercontent.com/bminor/glibc/master/sysdeps/unix/sysv/linux/riscv/sysdep.h
- Supports: glibc's riscv64 raw-syscall wrapper: Linux signals errors as a0 in -4095..-1; the inline `ecall` declares a0 as the only register output and clobbers only `memory` (plus v0-v31, vl, vtype, vxrm, vxsat when V is enabled). This is glibc's practice, not a kernel documentation guarantee.
- Quotes:
  > errors by setting a0 to a value between -1 and -4095.  */
  > : "+r" (__a0)
  > # define __SYSCALL_CLOBBERS "memory"
  > "v30", "v31", "vl", "vtype", "vxrm", "vxsat", "memory"
  > "scall\n\t"

## S65

- URL: https://man7.org/linux/man-pages/man3/__riscv_flush_icache.3.html
- Supports: Linux on RISC-V: `__riscv_flush_icache()` orders stores against instruction fetches on all threads of the process by default.
- Quotes:
  > __riscv_flush_icache() enforces ordering between stores and
  > on all threads in the current process.  Setting the

## S66

- URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/cmodx.rst
- Supports: Linux RISC-V user space: the default ABI prohibits `fence.i` in userspace (a task can migrate to another hart); use the `riscv_flush_icache()` syscall, or the `PR_RISCV_SET_ICACHE_FLUSH_CTX` prctl and then emit `fence.i`. Fetched 2026-12-02.
- Quotes:
  > Though fence.i is an unprivileged instruction, the default Linux ABI prohibits
  > the use of fence.i in userspace applications. At any point the scheduler may
  > There are two ways to solve this problem: use the riscv_flush_icache() syscall,
  > or use the ``PR_RISCV_SET_ICACHE_FLUSH_CTX`` prctl() and emit fence.i in

## S67

- URL: https://raw.githubusercontent.com/torvalds/linux/master/scripts/syscall.tbl
- Supports: `riscv_flush_icache` is syscall number 259 (ABI `riscv`). Fetched 2026-12-02.
- Quotes:
  > 259	riscv	riscv_flush_icache		sys_riscv_flush_icache

## S68

- URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/smepmp.adoc
- Supports: Draft (main branch) privileged manual names the machine-level extension Smepmp. Fetched 2026-12-02.
- Quotes:
  > === ext:smepmp[] Extension for PMP Enhancements for memory access and execution prevention in Machine mode

## S69

- URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/unpriv/zalrsc.adoc
- Supports: Draft (main branch) Zalrsc text: code between LR and SC is limited to the I or E base instruction set minus listed classes; retry code may branch backwards. Draft wording, not the ratified v20260120 text. Fetched 2026-12-02.
- Quotes:
  > ext:i[] or ext:e[] base instruction set, excluding loads, stores, backward jumps, taken backward
  > * [#norm:constrained_lrsc_retry_code]#The code to retry a failing insn:lr[]/insn:sc[] sequence can contain backwards jumps
  > and/or branches to repeat the insn:lr[]/insn:sc[] sequence, but otherwise has the same
