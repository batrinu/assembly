---
name: assembly-riscv
description: Write, review, read and debug RISC-V assembly (RV64, Linux), with every line checked by the real assembler, disassembler and emulator instead of memory. Use for any RISC-V .s/.S file; RV64, RVV, Zba/Zbb/Zbs; reading objdump, gdb or compiler -S / Compiler Explorer output for riscv64; instruction-level gdb under QEMU; the RISC-V calling convention (psABI); Linux syscalls from asm; inline asm and RVV intrinsics in C; memory ordering and fences (C/C++ atomics); linker or relocation errors ("relocation truncated to fit", %pcrel_lo, gp relaxation); bare-metal, CSR, trap, boot or SBI code; vectorising or tuning a hot loop; and crashes at an instruction (SIGILL / SIGSEGV / SIGBUS at a pc) in RISC-V code. Use it even when the user never says "assembly" but asks about RISC-V instructions, registers, encodings or what a compiler emitted for riscv64. Not for x86, ARM or other CPUs (it has no facts for them), WebAssembly, JVM/.NET bytecode, or high-level crashes with no disassembly question.
license: MIT
compatibility: Needs a shell with binutils-riscv64-linux-gnu, qemu-user and gdb-multiarch: Linux with apt (a no-sudo route exists), or any OS with Docker or Podman through the bundled Dockerfile (macOS, Windows). SKILL.md section 2 has each route.
---

# RISC-V assembly

Governing rule: the Oracle is consulted, never assumed. Do not state instruction semantics, encodings, immediate ranges, ABI rules, syscall numbers or assembler behaviour from memory. Look them up in `references/` (each claim there carries a source marker) or the primary spec, then let the assembler, disassembler and emulator judge every line of code before it is shown to the user. Assembly fails silently more often than loudly: a wrong guess usually assembles, links and runs, and returns a wrong number.

The reader of the output is a staff engineer. Give the finding and its evidence, not a tutorial.

## 1. The core loop

1. **Look up** every non-obvious fact in the reference file for the topic (table in section 6). If it is not there, open the primary spec (`references/tools-and-resources.md` section 7 says where each one lives) and quote the line.
2. **Write** the smallest program that exercises the code: a `_start` that calls it, checks results, and reports through the exit status (template in section 3). Exit status is 8 bits (`exit(300)` is 44), so fold wide results to 0/1 or small codes.
3. **Assemble** with an explicit `-march` (the local build's default is `rv64g`, no C, no B, no V). Assembler errors are information: `references/assembler-gas-llvm.md` section 10 decodes them.
4. **Disassemble** with `objdump -dr -M no-aliases`. The default view prints pseudo-instructions and hides whether a `c.*` 16-bit form, a `gp`-relative rewrite, or an inverted-branch-plus-`jal` was emitted. Read what was really produced, not what was written.
5. **Run** under `qemu-riscv64-static -cpu max`, and again with the CPU model that matters (`-cpu rv64` has no V; `-cpu rv64,v=true,vlen=256,vext_spec=v1.0` changes VLEN).
6. **Debug** with `qemu -g PORT` + `gdb-multiarch` when the result is wrong (playbook 5.3).
7. **Present** only code that passed steps 3 to 5, and attach evidence to every non-obvious claim (section 8). If a step could not be run, say which one and label the code `unverified`.

Remember that qemu-user is not hardware: it lets misaligned accesses through, does not discard vector state on `ecall`, defaults agnostic vector policy to "undisturbed", and its `rdcycle`/`rdinstret` are host clock ticks. Passing under QEMU proves functional behaviour of that model only (`references/vector-and-performance.md` sections 9 and 15, `references/debugging-and-reading.md` section 9).

## 2. Toolchain: detect, install, or say it is missing

Detect first, in one line:

```console
$ for t in riscv64-linux-gnu-as riscv64-linux-gnu-ld riscv64-linux-gnu-objdump gdb-multiarch; do command -v $t || echo "missing $t"; done; command -v qemu-riscv64-static || command -v qemu-riscv64 || echo "missing qemu-riscv64(-static)"
```

Packages (`references/linux-userspace.md` section 7; these are Ubuntu noble 24.04 / Linux Mint 22 names, and several embed a GCC or binutils version, so on any other Debian, Ubuntu or Mint release list the real names with `apt-cache search riscv64-linux-gnu` first): `binutils-riscv64-linux-gnu` (as, ld, objdump, readelf), `qemu-user-static` (`qemu-riscv64-static`, self-contained) or `qemu-user` (`qemu-riscv64`), `gdb-multiarch`; for the C side (`references/c-and-inline-asm.md`) `gcc-riscv64-linux-gnu`; for linking against glibc also `libc6-dev-riscv64-cross libc6-riscv64-cross`, and `libgcc-13-dev-riscv64-cross` for static libc links. Installing needs root, so give the user the command rather than running `sudo` yourself:

```console
$ sudo apt install binutils-riscv64-linux-gnu qemu-user-static gdb-multiarch
```

No-sudo fallback, proven on Ubuntu noble: `apt-get download` the packages above (unprivileged), unpack each with `dpkg -x DEB ~/rv/root`, then put `~/rv/root/usr/bin` on `PATH` and `~/rv/root/usr/lib/x86_64-linux-gnu` on `LD_LIBRARY_PATH` (the cross `as`/`ld` load `libbfd-2.42-riscv64.so` from inside the binutils deb). The exact commands and the limits of this route (`gdb-multiarch` needs host libraries, no gcc) are in `references/linux-userspace.md` section 7. With no riscv gcc there, the bundled examples are pure assembly with `_start` and raw syscalls.

Not on Linux with apt (macOS, Windows, other distributions): QEMU user mode exists only for Linux and BSD hosts, so the toolchain runs in a container. `scripts/rv-docker.sh CMD...` builds the bundled `Dockerfile` on first use (Ubuntu 24.04 with the packages above plus riscv gcc; needs Docker or Podman running) and runs `CMD` with the current directory mounted at `/work` and the skill's scripts on `PATH`: `scripts/rv-docker.sh rv-run.sh -d prog.s`, `scripts/rv-docker.sh sh -c '...'` for several commands (qemu `-g` and `gdb-multiarch -batch` go in one such shell). Files must be under the current directory. Tested on an x86-64 Linux host only; on macOS it is `unverified`, so report the first failure exactly. If no container runtime is installed, ask the user to install one (Docker Desktop, OrbStack or colima on macOS) instead of doing it yourself.

No toolchain at all and none can be installed: say so in the answer, still look every fact up in the references, mark the code `unverified (not assembled or run)`, and give the user the exact command to check it.

Helper scripts live in `scripts/` next to this file (`rv-docker.sh` is described above):

- `scripts/rv-run.sh [-m MARCH] [-c CPU] [-d] [-R] [-k] [-g PORT] prog.s|prog.S [args]`: assemble (with `-g`), link, run under qemu-user, print `exit=N` (`128+signal` when the guest is killed) and exit with it. A `.S` file first goes through the host C preprocessor (`cpp`, else `gcc -E`, as `-x assembler-with-cpp -undef`, so host macros such as `linux` stay undefined; `references/assembler-gas-llvm.md` section 12). `-d` prints the linked `objdump -dr -M no-aliases`; `-R` links with `--no-relax`; `-g PORT` waits for gdb and prints the `gdb-multiarch` command to attach; `-k` keeps the build directory (`-g` implies it) and prints the `rm -rf` line that removes it. Exit codes: 125 cpp or `as` failed, 126 `ld` failed, 127 a tool is missing (the message names the packages above; a `.S` with no `cpp`/`gcc` also gives 127), otherwise the program's status.
- `scripts/check_examples.py FILE.md...`: assembles, links and runs every fenced `asm` block in Markdown files, and compiles and runs every `c` block when `riscv64-linux-gnu-gcc` is installed (`// check: compile` or `// check: run ...`, with `cflags="..."`; skipped without it). The first line of each block must be a directive: `# check: assemble [march=...]`, `# check: run exit=N [stdout="..."] [march=...] [cpu=...]`, `# check: system exit=N` (bare metal, section 5.5), (a guest killed by a signal is `exit=128+signal`, so a SIGSEGV example is `exit=139`), or `# check: none <reason>` (only when it truly cannot run here, e.g. M-mode code with no `qemu-system`). Default `-march` is `rv64gcv_zba_zbb_zbs`, default CPU `max`. Use it on any asm you write into a document, including edits to this skill.

The `[E]` facts in the references were measured with GNU binutils 2.42, QEMU 8.2.2 and GDB 15.1 (Ubuntu 24.04). The user-mode examples were also re-run on Ubuntu 26.04 (binutils 2.46, QEMU 10.2.1, gcc 15.2; `README.md` has the table), where the QEMU package is `qemu-user` and the binary `qemu-riscv64`. Check `--version` on the user's tools; when it differs, re-run the relevant check before relying on a toolchain-specific `[E]` claim.

## 3. Program template

Self-checking skeleton: each `chk` exits with its own code on the first mismatch, so the exit status names the failing assertion. It also shows the habits the facts below require: `.option norelax` in a bare `_start` (nothing loaded `gp`), CFI on a non-leaf function, a 16-byte-aligned frame, `exit_group` at the end.

```asm
# check: run exit=0 stdout="ok\n"
        .option norelax                  # bare _start never set gp: keep accesses off gp
        .macro  chk r, v, n              # exit with status n unless register r == v
        li      t6, \v
        beq     \r, t6, 9f
        li      a0, \n
        j       exit
9:
        .endm
        .text
        .globl  _start
_start:
        li      a0, 0x7fffffff
        addiw   a1, a0, 1                # *w op: 32-bit wrap, result sign-extended
        chk     a1, 0xffffffff80000000, 1
        la      a0, vals
        li      a1, 3
        call    sum_x2                   # long sum_x2(const long *p, long n)
        chk     a0, 12, 2
        li      a0, 1
        la      a1, msg
        li      a2, 3
        li      a7, 64                   # write(1, msg, 3)
        ecall
        chk     a0, 3, 3                 # a0 = bytes written or -errno
        li      a0, 0
exit:
        li      a7, 94                   # exit_group(a0)
        ecall

        .globl  sum_x2
        .type   sum_x2, @function
sum_x2:
        .cfi_startproc
        addi    sp, sp, -16
        .cfi_def_cfa_offset 16
        sd      ra, 8(sp)
        .cfi_offset ra, -8
        call    sum
        slli    a0, a0, 1
        ld      ra, 8(sp)
        .cfi_restore ra
        addi    sp, sp, 16
        .cfi_def_cfa_offset 0
        ret
        .cfi_endproc
        .size   sum_x2, .-sum_x2
sum:                                     # leaf: no frame, a0 = p, a1 = n
        li      t0, 0
1:      beqz    a1, 2f
        ld      t1, 0(a0)
        add     t0, t0, t1
        addi    a0, a0, 8
        addi    a1, a1, -1
        j       1b
2:      mv      a0, t0
        ret

        .section .rodata
        .balign 8
vals:   .dword  1, 2, 3
msg:    .ascii  "ok\n"
```

## 4. RV64 facts that bite

Each line is a summary; the cited section has the source and the proof. Re-read it before relying on the detail. File keys: isa-rv64, abi = abi-calling-convention, assembler = assembler-gas-llvm, linux-userspace, debugging = debugging-and-reading, vector = vector-and-performance, priv = privileged-and-bare-metal, tools = tools-and-resources, c = c-and-inline-asm (all in `references/`). A user who comes from Z80, x86 or another flags-based ISA: read `references/from-other-isas.md` first.

| Fact | Where |
|---|---|
| No flags register: carry is `sltu` on the result, signed overflow needs a compare sequence; division by zero and `INT_MIN/-1` do not trap and return defined values | isa-rv64 4, 5 |
| 32-bit values live sign-extended in 64-bit registers, `unsigned int` arguments included; `*w` ops, `lw`, `lui` sign-extend; u32 to u64 needs `zext.w` (Zba) or `slli`+`srli` 32 | isa-rv64 3.2; abi 2 |
| I/S immediates are 12-bit signed (`addi ..., 2048` and `andi ..., 0xfff` are rejected); `lui` takes 0..0xfffff and sign-extends, so `0x7fffffff` is `lui 0x80000` + `addiw -1` | isa-rv64 2, 3.2, 3.5; assembler 3 |
| `li` expands to up to 8 instructions for a 64-bit constant; GNU and LLVM pick different sequences, so compare values, not listings | assembler 3; isa-rv64 3.5 |
| `%pcrel_lo` names the label on the `auipc`, not the symbol; wrong form links to `dangerous relocation: %pcrel_lo missing matching %pcrel_hi` | assembler 7; abi 14 |
| Pseudos use hidden registers: `call` writes `ra`, `tail` clobbers `t1`, `sw rs, sym, rt` clobbers `rt` | assembler 2, 4; abi 14 |
| A conditional branch `as` cannot prove in range (±4 KiB) silently becomes inverted branch + `jal`; past ±1 MiB `ld` fails with `relocation truncated to fit: R_RISCV_JAL`; use `call`/`tail`/`jump sym, rt` | isa-rv64 3.4; assembler 4 |
| Linker relaxation is on by default and rewrites near-data `la`/`lui`+`%lo`/loads into `off(gp)`; a bare `_start` that never loaded `gp` (it is 0 under qemu-user) dies with SIGSEGV. Fix: `.option norelax`, `ld --no-relax`, or load `gp` inside `.option push`/`norelax`/`pop` | abi 9; debugging 9; isa-rv64 13 |
| `sp` is 16-byte aligned at entry and throughout; there is no red zone; `s0`-`s11`, `sp` (and `fs0`-`fs11` under lp64d) are callee-saved; `gp`/`tp` are not yours to change | abi 1, 5 |
| A hand-written function that saves `ra` needs `.cfi_*`, or gdb `bt`/`finish` stop at it on unusual prologues | abi 12; debugging 5 |
| Linux syscalls: `ecall`, number in `a7`, args `a0`-`a5`, result in `a0` only (the kernel restores `a1`-`a7`, but syscall(2) also lists `a1` as a return register: keep no live data in `a1`), error = `a0` in [-4095, -1] (`li t0, -4095; bgeu a0, t0, err`); numbers are the generic table (`write` 64, `openat` 56, `exit_group` 94; no `open`, `fork`, `stat`, `dup2`); an x86-64 number silently runs a different call | linux-userspace 1, 2, 9 |
| At `_start` only `sp` is meaningful: argc at `0(sp)`, argv at `8(sp)`; `a0` is not argc; `_start` cannot `ret` | linux-userspace 3; tools 10 |
| Vector state (`v0`-`v31`, `vl`, `vtype`, `vxrm`, `vxsat`) is caller-saved across calls and discarded by Linux (master; first kernel version unverified) at every `ecall` (`vtype` comes back `vill`); qemu-user does not model the discard | vector 8, 9; linux-userspace 1 |
| `vsetvli x0, x0, ...` keeps `vl`, which is 0 in a fresh qemu-user process (real kernel unverified); write `ta`/`ma` or `tu`/`mu` explicitly (as 2.42 silently defaults to `tu, mu`); agnostic means "old value or all ones", never a guaranteed zero; only VLEN >= 128 is guaranteed | vector 3, 4, 10 |
| `fcvt.w.s` without a rounding operand uses `frm` (dynamic), not truncation: write `rtz` for C casts; a narrow FP value not NaN-boxed reads as NaN | isa-rv64 7 |
| `rdcycle`/`rdinstret` trap in Linux userspace by default (`rdtime` works); under qemu-user `cycle`/`instret` are host ticks | isa-rv64 9.1; vector 14, 15 |
| `.align n` is 2^n bytes on RISC-V; prefer `.p2align`/`.balign` | assembler 6 |
| With C enabled `as` compresses silently; vector tables and patch sites need `.option norvc` | isa-rv64 8; priv 5 |
| `as` never runs the C preprocessor: in a `.s`, `#define`/`#if` lines are comments and an `#if 0` body is assembled; preprocess a `.S` (`cpp -P -x assembler-with-cpp x.S > x.s`, or `rv-run.sh x.S`) | assembler 12 |
| `-march` is lowercase, multi-letter extensions `_`-separated by convention (as 2.42 also takes `rv64gczba`); as 2.42 rejects bare `b` (spell `_zba_zbb_zbs`) and profile names | assembler 8 |
| Without Zalasr, acquire/release are fences: load-acquire `l*; fence r,rw`, store-release `fence rw,w; s*`; the psABI adds a trailing `fence rw,rw` to a `seq_cst` store (gcc 13 emits it, clang 18 does not) | isa-rv64 6.1 |
| `fence.i` is not usable in Linux userspace by default (task migration); use `riscv_flush_icache` (syscall 259) or the vDSO | isa-rv64 9.2; linux-userspace 5.4 |
| From C: gcc defaults to rv64gc (`as` alone to rv64g); GCC does not parse an inline-asm template (errors come from `as`, `-S` hides them); a `register long a7 __asm__("a7")` variable can be clobbered by any call before the asm; an output written early needs `"=&r"` | c 1, 3, 7 |
| Trap `mepc` points at the `ecall`/`ebreak` itself (add the instruction length; `ebreak` may be the 2-byte `c.ebreak`); interrupts resume at `mepc` unchanged | priv 3, 13 |

## 5. Playbooks

### 5.1 Write a function or program

1. Fix the interface from `references/abi-calling-convention.md` sections 1-4: which registers carry what, sign-extension of narrow ints, struct passing, return-by-reference, varargs. Struct fields: one `.equ` offset per field (section 16; `char` is unsigned). Shared data between threads: take each load/store/fence from the C/C++ mapping table in `references/isa-rv64.md` 6.1.
2. Look up each instruction's semantics and range in `references/isa-rv64.md` (scalar) or `references/vector-and-performance.md` (V).
3. Write it with the template's habits: aligned frame, CFI when `ra` is saved, no live value in `t1` across `tail`, a `chk` per edge case (zero length, negative, bit 31 set, maximum value, misaligned input if the caller can pass one).
4. Run `scripts/rv-run.sh -d prog.s` and read the no-aliases listing; then run each edge case. For code that will be called from C, also check it from an asm harness that sets arguments the way the psABI says the compiler will (`references/linux-userspace.md` 6.3).
5. Present the code, the command and the exit code. Mention anything not run (C side, real hardware).

### 5.2 Read disassembly or compiler output

1. Decide which view answers the question: compiler `-S` / Compiler Explorer default shows pseudos and `%hi/%lo`; `objdump` of a linked binary shows relaxed final code (`jal`, `j`, `gp`-relative) (`references/debugging-and-reading.md` 8).
2. On a `.o`, always `objdump -dr`: `auipc ..,0x0`, `mv a0,a0` and `jalr ra` are relocation placeholders; read the reloc line under each.
3. Add `-M no-aliases` to see `c.*` forms and the real instruction behind `sext.w`, `zext.w`, `ret`, `li`. Four hex digits in the raw column = a 16-bit instruction.
4. Match idioms against the table in `references/debugging-and-reading.md` 8 (prologue shapes, `addiw` as `int` arithmetic, `slli`/`srli 32` as zero-extension, jump tables, `gp`-relative data).
5. If unsure what an instruction does, assemble a two-line test and run it rather than reasoning about it. QEMU's `-d in_asm` uses its own disassembler; do not diff it textually against objdump.

### 5.3 Debug a crash

1. Read the shell status: 128+signal if the guest was killed (132 SIGILL, 133 SIGTRAP, 135 SIGBUS, 139 SIGSEGV), but exit codes are 8 bits, so a program that exits with a large value also lands above 128; `qemu: unhandled CPU exception 0` with status 1 is a misaligned jump target on a CPU without C.
2. Match the cause table in `references/debugging-and-reading.md` 9: SIGILL with a sane `x/i $pc` = extension missing in the CPU model (compare `readelf -A` `Tag_RISCV_arch` with `-cpu`); SIGSEGV with small negative offset and `gp` = 0 = relaxation without `gp` init; fault address `0xffffffff........` = pointer through a `*w` op; SIGBUS at `amo*`/`lr`/`sc` = misaligned atomic; garbage `pc` = clobbered `ra`.
3. Attach gdb: `scripts/rv-run.sh -g 12345 prog.s`, then the printed `gdb-multiarch` line. QEMU stops at the first instruction; there is no `run`, use `break *ADDR` + `continue`, `stepi`, `display/i $pc`, `info registers`, `x/4gx $sp`, `bt`. A dynamically linked guest needs the target libraries twice: `qemu-riscv64-static -L SYSROOT` and gdb `set sysroot SYSROOT` before `target remote` (`references/debugging-and-reading.md` 1a).
4. qemu-user has no hardware watchpoints: `set can-use-hw-watchpoints 0`, then `watch -l *(long *)ADDR` (stops after the writing instruction). `$_siginfo` is unavailable over the stub.
5. Without gdb: `qemu-riscv64-static -strace` for syscalls; `-d in_asm,cpu,nochain -one-insn-per-tb` for a per-instruction register trace.
6. State the root cause with the instruction, the register values and the reference section that explains it.

### 5.4 Vectorise or optimise

1. Read `references/vector-and-performance.md` sections 3-9 before writing RVV: strip-mining shape (`vsetvli t0, remaining, ...` at the top of each iteration), policy, masking, memory-op variants, widening rules, pitfalls. FP arithmetic, multiply-add and ordered vs unordered FP reductions: section 17; slides, gathers, compress and their register-overlap rules: section 18.
2. Test at several VLENs (`-c rv64,v=true,vlen=N,vext_spec=v1.0` for N in 128..1024) and with `-c max,rvv_ta_all_1s=on,rvv_ma_all_1s=on`, since QEMU's default hides agnostic all-ones behaviour.
3. Check what the target may assume (profiles table, vector section 13: V is optional in RVA22, mandatory in RVA23) and detect at run time with `AT_HWCAP` or `riscv_hwprobe` (`references/linux-userspace.md` 5).
4. Instruction counts from QEMU (`-one-insn-per-tb -d exec,nochain`, count `Trace` lines) are fine for comparing variants. Never quote QEMU time or `rdcycle` as performance; latency, throughput and fusion are `unverified` without real hardware.
5. Scalar wins first: Zba `sh*add` for indexing, Zbb `clz/ctz/cpop/orc.b/rev8/min/max`, Zicond `czero.*` for branchless selects (vector section 12). Each needs its extension in `-march` and on the target.

### 5.5 Bare metal, CSRs, traps, boot

1. Read `references/privileged-and-bare-metal.md`. M/S-mode code needs `qemu-system-riscv64` (package `qemu-system-misc`); qemu-user traps on privileged CSRs.
2. Assemble every block, link boot code with the linker script shape in section 12 and check `readelf -lW` (first LOAD at 0x80000000 for `-bios none`). Test pure arithmetic (PTE, `satp`, cause decoding) in user mode.
3. With `qemu-system-riscv64` installed, make the code self-checking and run it: a block marked `# check: system exit=N` is linked at 0x80000000 and run on `virt` with `-bios none`, and ends by writing `(N << 16) | 0x3333` (or 0x5555 for 0) to 0x100000. Without it, mark trap/boot code `# check: assemble` and tell the user it is reviewed but not executed; give the `qemu-system-riscv64 -machine virt -nographic -bios none -kernel prog.elf` command (plus `-gdb tcp::1234 -S`) to run it.
4. Topic map in that file: S-mode trap entry that tells U from S with `sscratch` (6.1); external interrupts through the PLIC on `virt` (8.1: priority, enable, threshold, claim/complete); raw images with `objcopy -O binary` and how QEMU loads ELF vs raw (12.1).

### 5.6 Linker and relocation errors

Decode with `references/assembler-gas-llvm.md` section 10, reproduce with the smallest file, and inspect with `readelf -rW` / `objdump -dr`. Range errors: `R_RISCV_HI20` means `%hi` beyond the low/high 2 GiB (use PC-relative); `R_RISCV_PCREL_HI20` / `CALL_PLT` means beyond ±2 GiB; `R_RISCV_JAL` means beyond ±1 MiB. Mixed float ABIs fail at link time (`can't link soft-float modules with double-float modules`; `references/abi-calling-convention.md` 6).

## 6. Which reference to read when

| Question | File |
|---|---|
| What an instruction does, encodings, immediates, `*w`, M/A/F/D/C, Zicsr, Zicond, Zba/Zbb/Zbs, overflow idioms, `fence` and the C/C++ atomics mapping | `references/isa-rv64.md` |
| Argument passing, callee-saved sets, stack/frame, varargs, code models, relocations, relaxation and `gp`, TLS, ELF attributes, CFI directives and register numbers, struct field offsets | `references/abi-calling-convention.md` |
| Assembler syntax, pseudo expansions, `li`, `la/lla/lga`, `.option`, `.insn`, alignment, `-march`/`-mabi`, GNU vs LLVM, error messages, `.s` vs `.S` (C preprocessor) | `references/assembler-gas-llvm.md` |
| Syscall ABI and numbers, errno, process entry stack, auxv, hwprobe, vDSO, linking with glibc, toolchain packages, qemu-user options | `references/linux-userspace.md` |
| gdb with qemu (also dynamically linked programs: `-L` + `set sysroot`), registers, watchpoints, unwinding, QEMU tracing, objdump/readelf, compiler idioms, crash triage | `references/debugging-and-reading.md` |
| RVV 1.0, policies, strip-mining, reductions, FP and multiply-add, slides/gather/compress, calls and vector state, profiles, counters, perf, what QEMU cannot tell you | `references/vector-and-performance.md` |
| M/S/U modes, CSRs, trap flow, `mcause`, `mtvec`, S-mode entry (`sscratch`), delegation, PLIC, PMP, Sv39/Sv48, SBI, booting QEMU `virt`, raw images (`objcopy -O binary`) | `references/privileged-and-bare-metal.md` |
| Cross gcc and its defaults, mixing `.c`/`.s`/`.S`, inline asm (constraints, clobbers, register variables), `naked`, RVV intrinsics from C, clang notes | `references/c-and-inline-asm.md` |
| Habits from Z80 and x86-64 mapped to RISC-V, both sides run: carry chains, compare-and-branch, DJNZ/`loop`, LDIR/`rep movsb`, CALL/PUSH, addressing modes, sub-registers, divide faults, rotates through carry, self-modifying code | `references/from-other-isas.md` |
| Which tool answers what, Compiler Explorer (REST API, binary mode), Spike/Sail/RARS caveats, encoders, where the ratified specs live, extension naming, pitfalls checklist | `references/tools-and-resources.md` |

Each file's `[Sn]` markers resolve to a verbatim quote and URL in `sources/<topic>.sources.md`; `[E]` means reproduced with the local toolchain; `unverified` means neither. Do not upgrade an `unverified` item to a fact in an answer; verify it or carry the label.

## 7. Other ISAs

This skill has facts for RISC-V only. If the question turns out to be about x86-64, AArch64 or another ISA, say so and do not transfer a RISC-V rule (sign-extension of 32-bit values, no flags, `.align` meaning, syscall numbers, register roles): none of section 4 holds elsewhere. The loop of section 1 still works with that ISA's vendor manual, its platform ABI document, and its own cross binutils and qemu-user binary; code that was not assembled and run is labelled `unverified`.

## 8. How to cite

- **Normative claims** (what an instruction or the ABI requires): spec name and section, e.g. "RISC-V Unprivileged ISA, M extension (divide by zero table)", "psABI riscv-cc.adoc, integer calling convention", or the reference file section plus its `[Sn]`. Quote the line when the user is likely to rely on it.
- **Empirical claims** (what this assembler, linker, emulator or debugger did): the command and the relevant output, with the tool version when behaviour is version-specific (binutils 2.42 rejects `-march=rv64gcb`; newer releases may not).
- **Everything else** gets the word `unverified`, plus what would verify it (a run on real hardware, a newer toolchain, a spec section not yet read).
- Online manuals track master and can be newer than the installed tool; where they disagree, the installed tool's behaviour is the fact for this user, and the disagreement is worth one line.
