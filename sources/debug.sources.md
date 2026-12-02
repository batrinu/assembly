# Sources for references/debugging-and-reading.md

Markers in the reference: `[S#]` = entry below (quote copied from the opened page/file; page text with tags stripped, whitespace may be re-wrapped on the page). `[E]` = proven on this machine (binutils 2.42, QEMU 8.2.2 user mode, GDB 15.1; commands shown inline). `[CE]` = captured from Compiler Explorer (rv64-cgcc1420, RISC-V (64-bits) gcc 14.2.0) on 2026-12-02 through the API documented in S38 (S38 is cited only for that definition; the usage details live in tools-and-resources.md).

## S1
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Targets.html
- Quote: `This command sets the current target architecture to arch.`
  - Supports: `set architecture` selects the gdb target architecture; `auto` is also accepted.

## S2
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Connecting.html
- Quote: `target remote host:port`
  - Supports: `target remote` accepts a TCP host:port form.
- Quote: `For both connection types you use the file command to specify the`
  - Supports: `file` names the program on the host.
- Quote: `remote program is already running, so you can use commands like`
  - Supports: With `target remote` the program is already running: `run` is not supported, use `step`/`continue`.
- Quote: `With target remote mode: The run command is not`
  - Supports: `run` is not supported with `target remote` (continues next line).

## S3
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Continuing-and-Stepping.html
- Quote: `Execute one machine instruction, then stop and return to the debugger.`
  - Supports: `stepi` semantics.
- Quote: `Execute one machine instruction, but if it is a function call,`
  - Supports: `nexti` steps over calls.
- Quote: `Continue running until just after function in the selected stack frame`
  - Supports: `finish` runs until the selected frame returns.
- Quote: `without debugging information, use the stepi command, described`
  - Supports: `step` skips functions without debug info; use `stepi` there.

## S4
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Auto-Display.html
- Quote: `number of units, add the expression addr as a memory address to`
  - Supports: `display/i` style (format i or s) re-examines memory at each stop (x/fmt addr).

## S5
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Memory.html
- Quote: `x/nfu addr`
  - Supports: Syntax of the examine command.
- Quote: `counter is shown with a => marker. For example:`
  - Supports: `x/i` marks the current pc with `=>`.
- Quote: `Even though the unit size u is ignored for the formats`
  - Supports: Unit size is ignored for the i and s formats; the count still applies.
- Quote: `For the ‘i’ format, we use line number information in the debug info to accurately locate instruction boundaries while disassembling backward.`
  - Supports: `x/-Ni` needs line info; the next sentence of the page says the command stops with an error if line info is not available.
- Quote: `If a negative number is specified, memory is examined backward from addr.`
  - Supports: Negative repeat count examines backwards.

## S6
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Registers.html
- Quote: `Print the names and values of all registers except floating-point`
  - Supports: `info registers` excludes float and vector registers.
- Quote: `Print the name and value of the registers in each of the specified`
  - Supports: `info registers <reggroup>` prints a register group.
- Quote: `registers, you must select the innermost`
  - Supports: Register values are frame-relative; true hardware values need frame 0.
- Quote: `registers, from the debug info, unwind info, or the`
  - Supports: gdb deduces callee-saved register locations from debug info, unwind info, or by scanning machine code.
- Quote: `The register names $pc and $sp are used for the program counter register and the stack pointer.`
  - Supports: `$pc`, `$sp` (and `$fp`, a frame-pointer register) are the standard names; the page's own example uses `p/x $pc` and `set $sp += 4`.

## S7
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/TUI-Commands.html
- Quote: `Display the assembly and command windows.`
  - Supports: `layout asm`.
- Quote: `Display the source, assembly, and command windows.`
  - Supports: `layout split`.
- Quote: `When in src layout display the register, source, and command`
  - Supports: `layout regs` adds the register window.
- Quote: `Display the vector registers.`
  - Supports: `tui reg vector`.
- Quote: `Display the floating point registers.`
  - Supports: `tui reg float`.

## S8
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Machine-Code.html
- Quote: `In contrast, with /r the bytes of the instruction are displayed`
  - Supports: `disassemble /r` prints raw bytes in instruction order; `/b` prints memory order.
- Quote: `First with /b, the bytes of the instruction are printed, in hex, in memory order:`
  - Supports: `disassemble /b` prints bytes in memory order (the RISC-V example on the page).
- Quote: `The /s option is the preferred choice.`
  - Supports: `/s` preferred over deprecated `/m` for source+asm.
- Quote: `This command controls the passing of target specific information to`
  - Supports: `set disassembler-options` exists.
- Quote: `Currently this command is only supported on targets ARC, ARM, MIPS,`
  - Supports: Doc claims `set disassembler-options` is limited to ARC, ARM, MIPS, PowerPC, S/390 (contradicted by gdb 15.1 on RISC-V, see [E]).
- Quote: `Control whether or not GDB will disassemble the next source`
  - Supports: `set disassemble-next-line`.

## S9
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Set-Watchpoints.html
- Quote: `GDB does software watchpointing by single-stepping your`
  - Supports: Software watchpoints single-step the program.
- Quote: `statement, not the instruction, after the change occurs.`
  - Supports: Software watchpoints report at the next statement, not the instruction.
- Quote: `GDB sets a hardware watchpoint if possible.`
  - Supports: gdb prefers hardware watchpoints.
- Quote: `set can-use-hw-watchpoints 0 command.`
  - Supports: `set can-use-hw-watchpoints 0` forces software watchpoints.
- Quote: `Set a watchpoint that will break when the value of expr is read`
  - Supports: `rwatch`.
- Quote: `Set a watchpoint that will break when expr is either read from`
  - Supports: `awatch`.
- Quote: `Ordinarily a watchpoint respects the scope of variables in expr`
  - Supports: `-location` / `-l` watches the memory instead of the expression scope.

## S10
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Address-Locations.html
- Quote: `generalized form *address.`
  - Supports: Address locations take the form `*address`.
- Quote: `parts of your program which do not have debugging information or`
  - Supports: `break *addr` works where there is no debug info.

## S11
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Backtrace.html
- Quote: `Print the backtrace of the entire stack.`
  - Supports: `backtrace` / `bt`.
- Quote: `Set whether backtraces should continue past the entry point of a program.`
  - Supports: `set backtrace past-entry`.

## S12
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Frame-Info.html
- Quote: `This command prints a verbose description of the selected stack frame,`
  - Supports: `info frame`.
- Quote: `which registers were saved in the frame`
  - Supports: `info frame` lists saved registers.

## S13
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/RISC_002dV-Features.html
- Quote: `feature is required for RISC-V`
  - Supports: The cpu feature (x0-x31, pc) is required for RISC-V gdb targets.
- Quote: `should contain all of the target`
  - Supports: The csr feature carries the standard CSRs.
- Quote: `must be the same size.`
  - Supports: Vector registers v0-v31 must all be the same size in the target description.
- Quote: `Currently the only register expected in this set is the one byte`
  - Supports: The virtual feature carries the one-byte `priv` register.

## S14
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/RISC_002dV.html
- Quote: `set riscv numeric-register-names [on|off]`
  - Supports: Documented in current gdb docs (absent in gdb 15.1, see [E]).

## S15
- URL: https://sourceware.org/binutils/docs/binutils/objdump.html
- Quote: `Display the assembler mnemonics for the machine instructions from the`
  - Supports: `-d`.
- Quote: `Like -d, but disassemble the contents of all non-empty`
  - Supports: `-D`.
- Quote: `objdump will assume that any symbols present in a code section occur`
  - Supports: `-d` assumes symbols in code sections sit on instruction boundaries; `-D` does not (data in text). The page does not mention RISC-V mapping symbols; the `$d` effect (`-d` prints `.word`, `-D` decodes instructions) is [E] in the reference.
- Quote: `Display source code intermixed with disassembly, if possible.`
  - Supports: `-S` (implies `-d`).
- Quote: `Print the relocation entries of the file.`
  - Supports: `-r`; with `-d`/`-D` relocations are interleaved.
- Quote: `-D, the relocations are printed interspersed with the`
  - Supports: `-r` with `-d`/`-D` interleaves relocations.
- Quote: `Disassemble only into canonical instructions. For example, compressed`
  - Supports: RISC-V `-M no-aliases` shows canonical (compressed) forms.
- Quote: `instructions will be represented as such (addi sp,sp,-128 will be`
  - Supports: Example: `c.addi16sp`.
- Quote: `Print numeric register names, rather than ABI names (e.g., print x2`
  - Supports: RISC-V `-M numeric`.
- Quote: `Disassemble without checking architecture string. This is a best effort mode, so`
  - Supports: RISC-V `-M max` appears in current docs (absent in binutils 2.42, see [E]).
- Quote: `Print the CSR according to the chosen privilege spec version (e.g.,`
  - Supports: RISC-V `-M priv-spec=`.
- Quote: `Visualize jumps that stay inside a function by drawing ASCII art between`
  - Supports: `--visualize-jumps`.
- Quote: `Label the display (using debugging information) with the filename and`
  - Supports: `-l`.
- Quote: `mnemonics starting at (all the) symbol.`
  - Supports: `--disassemble=symbol`.
- Quote: `Start displaying data at the specified address.`
  - Supports: `--start-address` (also `--stop-address`).
- Quote: `Normally the disassembly output will skip blocks of zeroes.`
  - Supports: `-z` disassembles zero blocks.
- Quote: `In combination with --no-show-raw-insn`
  - Supports: `--no-addresses` for diffing compiler output.

## S16
- URL: https://sourceware.org/binutils/docs/binutils/readelf.html
- Quote: `Displays the information contained in the ELF header at the start of the`
  - Supports: `readelf -h`.
- Quote: `Displays architecture-specific information in the file, if there`
  - Supports: `readelf -A` (RISC-V: Tag_RISCV_arch).
- Quote: `[-wf|--debug-dump=frames]`
  - Supports: `readelf -wf` dumps `.eh_frame` / CFI.
- Quote: `[-r|--relocs]`
  - Supports: `readelf -r`.
- Quote: `[-S|--section-headers|--sections]`
  - Supports: `readelf -S`.
- Quote: `[-W|--wide]`
  - Supports: `readelf -W` avoids truncated names.
- Quote: `--debug-dump=frames or --debug-dump=frames-interp`
  - Supports: Doc recommends `--debug-dump=frames` where `--unwind` is unsupported.
- Quote: `the unwind sections for IA64 ELF files, as well as ARM unwind tables`
  - Supports: `readelf --unwind` covers only IA64 and ARM tables.

## S20
- URL: https://sourceware.org/binutils/docs/ld/Options.html
- Quote: `--no-relax will disable it.`
  - Supports: `ld --no-relax` disables linker relaxation where supported.

## S21
- URL: https://www.qemu.org/docs/master/user/main.html
- Quote: `Wait gdb connection to a port (e.g., 1234) or a unix socket (e.g.,`
  - Supports: `-g endpoint` waits for gdb.
- Quote: `1234,suspend=n), then the emulated program starts without waiting for a`
  - Supports: `,suspend=n` starts without waiting (newer than QEMU 8.2.2, see [E]).
- Quote: `Activate logging of the specified items`
  - Supports: `-d item,...` log items; `-d help` lists them.
- Quote: `Run the emulation with one guest instruction per translation block.`
  - Supports: `-one-insn-per-tb`.
- Quote: `such as when trying to analyse the logs produced by the -d option.`
  - Supports: `-one-insn-per-tb` is meant for `-d` analysis.
- Quote: `Print system calls and arguments similar to the`
  - Supports: `QEMU_STRACE` / strace-like output.
- Quote: `virtual CPU exceptions (for example SIGFPE when the program`
  - Supports: qemu-user synthesises signals from virtual CPU exceptions.
- Quote: `). At the moment this is`
  - Supports: strace-like output is documented as incomplete.
- Quote: `program will not work because the user`
  - Supports: The real strace does not work on qemu-user (ptrace not implemented).

## S22
- URL: https://www.qemu.org/docs/master/system/invocation.html
- Quote: `Output log in logfile instead of to stderr`
  - Supports: `-D logfile`.
- Quote: `Filter debug output to that relevant to a range of target addresses.`
  - Supports: `-dfilter`.
- Quote: `The filter spec can be either start+size, start-size or start..end`
  - Supports: `-dfilter` range syntax.

## S23
- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
- Quote: `| x1        | ra           | Return address         | No`
  - Supports: `ra` is not preserved across calls.
- Quote: `| x3        | gp           | Global pointer         | -- (Unallocatable)`
  - Supports: `gp` unallocatable.
- Quote: `| x8 - x9   | s0 - s1      | Callee-saved registers | Yes`
  - Supports: `s0`/`s1` callee-saved.
- Quote: `| x18 - x27 | s2 - s11     | Callee-saved registers | Yes`
  - Supports: `s2`-`s11` callee-saved.
- Quote: `Registers s0-s11 shall be preserved across procedure calls.`
  - Supports: Callee-saved rule.
- Quote: `be aligned to a 128-bit boundary upon procedure entry.`
  - Supports: Stack is 16-byte aligned at procedure entry.
- Quote: `aligned throughout procedure execution. Non-standard ABI code must realign the`
  - Supports: Stack stays aligned throughout execution.
- Quote: `gp, because signal handlers may rely upon their values.`
  - Supports: Standard-ABI procedures must not modify `gp`/`tp`.
- Quote: `Frame Address or CFA, which is the stack pointer value on entry to the current`
  - Supports: With a frame pointer, `fp` = CFA after the prologue.
- Quote: `at `fp - PTRSZ/8`, and the previous frame pointer at `fp - 2 * PTRSZ/8`.`
  - Supports: Frame record layout (ra at fp-8, old fp at fp-16 on RV64).
- Quote: `it must reside in x8 (s0); the register remains callee-saved.`
  - Supports: Frame pointer is s0.
- Quote: `Procedures must not rely upon the persistence of`
  - Supports: Data below sp is not preserved.
- Quote: `No floating-point registers, if present, are preserved across calls. (This`
  - Supports: Soft-float: no FP register is preserved.

## S24
- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-elf.adoc
- Quote: `pairs of instructions (`AUIPC+JALR`) generated by the `CALL` or `TAIL``
  - Supports: `call`/`tail` expand to `auipc`+`jalr`.
- Quote: `to the `JAL` instruction when the procedure or PLT entry is within (-1MiB to`
  - Supports: Call relaxation `auipc+jalr` -> `jal` within +-1MiB.
- Quote: `    auipc ra, 0           # R_RISCV_CALL_PLT (symbol), R_RISCV_RELAX`
  - Supports: Relocations on a call sequence.
- Quote: `that can represent an even signed 21-bit offset (-1MiB to +1MiB-2).`
  - Supports: `jal` range.
- Quote: `can represent an even signed 13-bit offset (-4096 to +4094).`
  - Supports: Branch range.
- Quote: ``R_RISCV_PCREL_LO12_I` relocation entry -> label`
  - Supports: LO12 relocations point at the AUIPC label, not the symbol.
- Quote: `HI20:: `(symbol_address - hi20_reloc_offset + 0x800) >> 12``
  - Supports: HI20 computation (+0x800 rounding).
- Quote: `must be 0 or 1, and offset between global-pointer and symbol is within +-2KiB,`
  - Supports: gp relaxation condition.
- Quote: `**Global Pointer**: It is assumed that program startup code will load the value`
  - Supports: Startup code must load gp.
- Quote: `of the `__global_pointer$` symbol into register `gp` (aka `x3`).`
  - Supports: Startup code must load gp (continued).
- Quote: `The linker should only perform such relaxations when a R_RISCV_RELAX relocation`
  - Supports: Relaxation only at R_RISCV_RELAX sites.
- Quote: `Tag_RISCV_arch contains a string for the target architecture taken from`
  - Supports: `Tag_RISCV_arch` is the ISA string.
- Quote: `default value is 16 for RV32I or RV64I, and 4 for RV32E.`
  - Supports: `Tag_RISCV_stack_align` default.
- Quote: `1:: This object may perform unaligned memory accesses.`
  - Supports: `Tag_RISCV_unaligned_access`=1.
- Quote: `| $d       .2+| Start of a sequence of data.`
  - Supports: Mapping symbol `$d`.
- Quote: `| $x       .2+| Start of a sequence of instructions.`
  - Supports: Mapping symbol `$x`.

## S25
- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-dwarf.adoc
- Quote: `| 0 - 31       | x0 - x31      | Integer Registers`
  - Supports: DWARF regs 0-31 = x0-x31.
- Quote: `| 32 - 63      | f0 - f31      | Floating-point Registers`
  - Supports: DWARF 32-63 = f0-f31.
- Quote: `| 64           |               | Alternate Frame Return Column`
  - Supports: DWARF 64 = alternate frame return column.
- Quote: `| 96 - 127     | v0 - v31      | Vector Registers`
  - Supports: DWARF 96-127 = v0-v31.
- Quote: `| 4096 - 8191  |               | CSRs`
  - Supports: DWARF 4096+csr = CSRs.

## S26
- URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-asm-manual/main/src/asm-manual.adoc
- Quote: `|sext.w rd, rs                | addiw rd, rs, 0`
  - Supports: `sext.w` = `addiw rd, rs, 0`.
- Quote: `|add.uw rd, rs, x0`
  - Supports: `zext.w` = `add.uw` with Zba.
- Quote: `|When `Zba` extension is not available`
  - Supports: `zext.w` without Zba is `slli`+`srli`.
- Quote: `|auipc x1, offset[31:12] +`
  - Supports: `call` expansion.
- Quote: `jalr x1, offset[11:0](x1)`
  - Supports: `call` expansion (jalr).
- Quote: `jalr x0, offset[11:0](x6)`
  - Supports: `tail` is `auipc x6`+`jalr x0`: no link, `ra` unchanged.
- Quote: `|ret                          | jalr x0, 0(x1)`
  - Supports: `ret` = `jalr x0, 0(x1)`.
- Quote: `|j offset                     | jal x0, offset`
  - Supports: `j` = `jal x0`.
- Quote: `|bgtu rs, rt, offset          | bltu rt, rs, offset`
  - Supports: `bgtu` prints as `bltu` with swapped operands.
- Quote: `- `C.UNIMP`: `0000`. The all-zeroes pattern is not a valid instruction. Any`
  - Supports: `unimp` is the all-zero halfword.
- Quote: `  into `bne a0, a1, 4; j sym` because `j` has a longer range than `beq`.`
  - Supports: Assembler branch relaxation turns far `beq` into `bne`+`j`.
- Quote: `- Linker Relaxation causes the linker to replace long symbol references with`
  - Supports: Linker relaxation.
- Quote: ``.option exact` can be seen as a version of `.option norelax` which also affects`
  - Supports: `.option exact`.
- Quote: `|With `.option nopic` (Default)`
  - Supports: `la` = `auipc`+`addi` by default (nopic).
- Quote: `addi rd, rd, symbol[11:0]`
  - Supports: `la`/`lla` expansion second instruction.
- Quote: `|Jump to far-away label`
  - Supports: `jump offset, rt` pseudo.

## S27
- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/rv32.html
- Quote: `The base ISA has IALIGN=32, meaning that instructions must be aligned on a four-byte boundary in memory.`
  - Supports: IALIGN=32 base.
- Quote: `This exception is reported on the branch or jump instruction, not on the target instruction.`
  - Supports: Instruction-address-misaligned is reported on the jump, not the target.
- Quote: `loads and stores whose effective addresses are`
  - Supports: Naturally aligned accesses never raise address-misaligned.
- Quote: `may either complete execution successfully or raise an exception.`
  - Supports: Misaligned loads/stores may complete or trap (EEI-dependent).
- Quote: `The behavior upon decoding a reserved instruction is UNSPECIFIED.`
  - Supports: Reserved encodings: unspecified.
- Quote: `The EBREAK instruction is used to return control to a debugging environment.`
  - Supports: `ebreak` returns to a debugger.

## S28
- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/rv64.html
- Quote: `register rd (assembler pseudoinstruction SEXT.W).`
  - Supports: `addiw rd,rs1,0` is `sext.w`.
- Quote: `32 bits of the result sign-extended to 64 bits.`
  - Supports: `addiw` result is sign-extended 32 bits.
- Quote: `The LW instruction loads a 32-bit value from memory and sign-extends this to 64 bits before storing it in register rd for RV64I.`
  - Supports: `lw` sign-extends (a pointer loaded with `lw` gets bit 31 copied upward).
- Quote: `ADDW and SUBW are RV64I-only instructions that are defined analogously`
  - Supports: `addw`/`subw` are RV64 word ops.
- Quote: `to ADD and SUB but operate on 32-bit values and produce signed 32-bit results.`
  - Supports: Word ops operate on 32 bits and sign-extend.

## S29
- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/b-st-ext.html
- Quote: `zext.w rd, rs1 → add.uw rd, rs1, zero`
  - Supports: Zba `zext.w` pseudo.

## S30
- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/intro.html
- Quote: `All the 32-bit`
  - Supports: 32-bit instructions have low two bits 11 (continues on next line).
- Quote: `two bits equal to 00, 01, or 10.`
  - Supports: Compressed 16-bit instructions have low two bits 00/01/10.
- Quote: `IALIGN is 32 bits in the base ISA, but some ISA extensions, including`
  - Supports: IALIGN relaxed to 16 by C.
- Quote: `Instructions are stored in memory as a sequence of 16-bit little-endian`
  - Supports: Instruction memory format: 16-bit little-endian parcels.

## S31
- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/c-st-ext.html
- Quote: `A 16-bit instruction with all bits zero is permanently reserved as an`
  - Supports: All-zero halfword is illegal.

## S32
- URL: https://docs.riscv.org/reference/isa/v20260120/unpriv/v-st-ext.html
- Quote: `CSRs, raise an illegal-instruction exception when mstatus.VS is`
  - Supports: Vector instructions trap illegal when mstatus.VS=Off.
- Quote: `If the vill bit is set, then any attempt to execute a vector instruction`
  - Supports: vill makes vtype-dependent vector instructions illegal.
- Quote: `The XLEN-bit-wide read-only CSR vlenb holds the value VLEN/8,`
  - Supports: `vlenb` = VLEN/8.
- Quote: `The vtype register has five fields, vill, vma, vta,`
  - Supports: vtype fields (vma bit 7, vta bit 6, vsew 5:3, vlmul 2:0 per the layout table).
- Quote: `Vector mask agnostic`
  - Supports: vtype bit 7 is vma.
- Quote: `Vector tail agnostic`
  - Supports: vtype bit 6 is vta.
- Quote: `Selected element width (SEW) setting`
  - Supports: vtype bits 5:3 are vsew.
- Quote: `Table 3. vsew[2:0] (selected element width) encoding vsew[2:0] SEW 0 0 0 8 0 0 1 16 0 1 0 32 0 1 1 64`
  - Supports: vsew = 0b011 is SEW 64, so `vtype` 0xd8 = ma, ta, e64 (vlmul bits 000 = m1).

## S33
- URL: https://docs.riscv.org/reference/isa/v20260120/priv/priv-csrs.html
- Quote: `Attempts to access a CSR without appropriate privilege level`
  - Supports: CSR access without privilege raises illegal-instruction.

## S34
- URL: https://man7.org/linux/man-pages/man7/signal.7.html
- Quote: `SIGILL       P1990      Core    Illegal Instruction`
  - Supports: SIGILL.
- Quote: `SIGBUS       P2001      Core    Bus error (bad memory access)`
  - Supports: SIGBUS.
- Quote: `SIGTRAP      P2001      Core    Trace/breakpoint trap`
  - Supports: SIGTRAP.
- Quote: `SIGTRAP           5           5       5       5`
  - Supports: SIGTRAP = 5 (so exit status 133 from the shell).
- Quote: `SIGSEGV      P1990      Core    Invalid memory reference`
  - Supports: SIGSEGV.
- Quote: `SIGILL           4           4       4       4`
  - Supports: SIGILL = 4.
- Quote: `SIGBUS           7          10      10      10`
  - Supports: SIGBUS = 7 on most architectures.
- Quote: `SIGSEGV         11          11      11      11`
  - Supports: SIGSEGV = 11.
- Quote: `hardware exception: SIGBUS, SIGEMT, SIGFPE, SIGILL, SIGSEGV, and`
  - Supports: Six signals can result from hardware exceptions; the mapping is not documented per exception.

## S35
- URL: https://man7.org/linux/man-pages/man2/sigaction.2.html
- Quote: `ILL_ILLOPC`
  - Supports: si_code for SIGILL: illegal opcode.
- Quote: `SEGV_MAPERR`
  - Supports: si_code for SIGSEGV: address not mapped.
- Quote: `SEGV_ACCERR`
  - Supports: si_code for SIGSEGV: invalid permissions.
- Quote: `BUS_ADRALN`
  - Supports: si_code for SIGBUS: invalid address alignment.

## S36
- URL: https://www.gnu.org/software/bash/manual/html_node/Exit-Status.html
- Quote: `Bash uses the value 128+N as the exit status.`
  - Supports: Shell exit status of a signalled child is 128+N.

## S37
- URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/traps.c
- Quote: `do_trap_error(regs, SIGILL, ILL_ILLOPC, regs->epc,`
  - Supports: RISC-V Linux: illegal-instruction trap -> SIGILL/ILL_ILLOPC.
- Quote: `SIGBUS, BUS_ADRALN, "instruction address misaligned");`
  - Supports: Instruction-address-misaligned -> SIGBUS/BUS_ADRALN.
- Quote: `SIGSEGV, SEGV_ACCERR, "load access fault");`
  - Supports: Load access fault -> SIGSEGV/SEGV_ACCERR.
- Quote: `SIGSEGV, SEGV_ACCERR, "store (or AMO) access fault");`
  - Supports: Store/AMO access fault -> SIGSEGV.
- Quote: `handled = riscv_v_first_use_handler(regs);`
  - Supports: Kernel handles first vector use via the illegal-instruction trap before raising SIGILL.
- Quote: `do_trap_error(regs, SIGBUS, BUS_ADRALN, regs->epc,`
  - Supports: Kernel raises SIGBUS/BUS_ADRALN when its misaligned load/store handler fails.
- Quote: `.handler = handle_misaligned_load,`
  - Supports: Misaligned load path calls `handle_misaligned_load`.
- Quote: `force_sig_fault(SIGTRAP, TRAP_BRKPT, (void __user *)regs->epc);`
  - Supports: `ebreak` in user mode raises SIGTRAP/TRAP_BRKPT (Linux).

## S38
- URL: https://raw.githubusercontent.com/compiler-explorer/compiler-explorer/main/docs/API.md
- Quote: `There's a simple restful API that can be used to do compiles to asm and to list compilers.`
  - Supports: Compiler Explorer REST API.
- Quote: `### `POST /api/compiler/<compiler-id>/compile` - perform a compilation`
  - Supports: Compile endpoint.
- Quote: `Filters include `binary`, `binaryObject`, `labels`, `intel`, `directives`, `demangle`, `commentOnly`, `execute`, `libraryCode`, `trim`, and `debugCalls`, which correspond to the UI buttons on the HTML version.`
  - Supports: `binary` filter corresponds to UI button.
- Quote: `### `GET /api/compilers/<language-id>` - return a list of compilers with matching language`
  - Supports: `GET /api/compilers/c?fields=id,name` lists C compilers (`?fields=` is documented under `GET /api/compilers`).
- Quote: `Recommended approach: save JSON to a file and use `--data-binary @filename``
  - Supports: Use `--data-binary @file` for JSON payloads. Caveat: on the page this sits in the `POST /api/shortener` section (its escaping paragraph), not under `compile`; the advice is applied by analogy.

## S39
- URL: https://sourceware.org/gdb/current/onlinedocs/gdb/Files.html
- Quote: `Use path as the system root for the program being debugged.  Any`
  - Supports: `set sysroot path` makes gdb prefix absolute shared-library paths with `path` (continues: "absolute shared library paths will be prefixed with path").
- Quote: `e.g. a /bin, /lib and /usr/lib hierarchy under`
  - Supports: A `set sysroot` tree must be laid out like the target (`/bin`, `/lib`, `/usr/lib` under the sysroot).
- Quote: `is used after ‘sysroot’ fails to locate the library, or if the`
  - Supports: `set solib-search-path` is consulted only after sysroot fails, or for relative library paths (continues: "path to the library is relative instead of absolute").
- Quote: `‘sysroot’ to a nonexistent directory to prevent GDB from`
  - Supports: To rely on `solib-search-path` alone, set `sysroot` to a nonexistent directory (preceded by "be sure to set").
- Quote: `it to a nonexistent directory may interfere with automatic loading`
  - Supports: Manual caveat: a nonexistent sysroot may interfere with automatic loading of shared library symbols; `sysroot` is preferred.
- Quote: `If this variable is set, path is a colon-separated list of directories to search for shared libraries.`
  - Supports: `set solib-search-path` takes a colon-separated directory list.
- Quote: `target that supports the remote get command (see Sending files to a remote system).`
  - Supports: A `target:` sysroot (libraries fetched from the remote) works only with a remote target that supports `remote get`.

## S40
- URL: https://www.qemu.org/docs/master/user/main.html
- Quote: `-L pathSet the x86 elf interpreter prefix (default=/usr/local/qemu-i386)`
  - Supports: `-L path` sets the ELF interpreter prefix (the page shows the option under the qemu-i386 synopsis; the page text has tags stripped). The installed 8.2.2 `qemu-riscv64-static -h` prints `-L path  QEMU_LD_PREFIX  set the elf interpreter prefix to 'path'` [E], which is the riscv form and the env-var alias.

## S41
- URL: https://raw.githubusercontent.com/qemu/qemu/v8.2.2/docs/user/main.rst
- Quote: `(NOTE: the actual 'strace' program will not work because the user`
  - Supports: The real strace does not work on qemu-user (continues next line: "space emulator hasn't implemented ptrace)").
- Quote: `space emulator hasn't implemented ptrace). At the moment this is`
  - Supports: The reason is that the user-mode emulator does not implement ptrace.

## S42
- URL: https://raw.githubusercontent.com/qemu/qemu/v8.2.2/linux-user/riscv/target_elf.h
- Quote: `    return "max";`
  - Supports: In QEMU 8.2.2 linux-user, `cpu_get_model()` for RISC-V returns `max`, so with no `-cpu` the emulated CPU is `max`.
