# Debugging with gdb and reading disassembly (RISC-V RV64, Linux user mode)

Markers: `[S#]` sourced fact (quote in `sources/debug.sources.md`), `[E]` proven here with the command shown or in the adjacent block (binutils 2.42, QEMU 8.2.2 user mode, GDB 15.1, 2026-12-02), `[CE]` captured from Compiler Explorer (`rv64-cgcc1420`, gcc 14.2.0) through its REST API [S38]. Untagged = derived from tagged facts on the same line. Where current online docs and the installed tools disagree, section 11 says so.

Contents: 1 Debug loop (1a dynamically linked programs) | 2 Stepping and examining | 3 Registers | 4 Breakpoints and watchpoints | 5 Stack, frames, CFI | 6 QEMU as tracer | 7 objdump / readelf | 8 Compiler idioms | 9 Crash triage | 10 Compiler Explorer | 11 Pitfalls | 12 Further reading

Owners elsewhere: CFI directives (`abi-calling-convention.md`, "DWARF registers and CFI for hand-written functions"); gp / relaxation (same file, "Linker relaxation and gp"); pseudo-instruction expansions (`assembler-gas-llvm.md`, "Pseudo-instruction table"); godbolt usage (`tools-and-resources.md`, "Compiler Explorer").

## 1. The debug loop

Terminal 1 (blocks until gdb connects; `-g` takes a port; `-cpu max` enables V, which plain `-cpu rv64` lacks, while Zba/Zbb already executed on `-cpu rv64` in 8.2.2; with no `-cpu` the 8.2.2 user-mode default model is already `max` [S42], and a `vsetivli` test exited 0 with no `-cpu`, 132 (SIGILL) with `-cpu rv64` [E]) [S21][E]:

```console
$ qemu-riscv64-static -cpu max -g 12345 ./demo
```

Terminal 2:

```console
$ gdb-multiarch -q -ex 'set architecture riscv:rv64' -ex 'file demo' -ex 'target remote :12345'
```

- `set architecture` picks the ISA [S1]; `file` names the host-side binary [S2]; `target remote host:port` is the TCP form [S2]. With `target remote`, `run` is unsupported: the program is already running and stopped at its entry [S2][E].
- `set architecture` and `file` are optional here: bare `target remote :PORT` auto-detected rv64 and loaded symbols from the remote (`Reading symbols from target:/path/demo`) [E]; keep them explicit in scripts and for non-QEMU stubs. `QEMU_GDB=PORT` is the env form of `-g` [E: `-h`]. Unix-socket endpoints and `,suspend=n` are in the master docs [S21], but 8.2.2 only documents `-g port` and `-g PORT,suspend=n ./demo` sat waiting [E].
- Paste-safe batch form: `(qemu-riscv64-static -cpu max -g 12345 ./demo & sleep 1; gdb-multiarch -q -batch -x s1.gdb; wait) 2>&1 | grep -v 'corrupt string table'`. The grep drops a harmless `BFD: warning: system-supplied DSO at 0x... has a corrupt string table index` (the vdso) [E]. A `-x` script aborts at its first failing command; use separate `-ex` flags when a command may fail (`x/i $pc` at a bad pc) [E].
- Build for debugging: `riscv64-linux-gnu-as -march=rv64gcv_zba_zbb_zbs -g -o demo.o demo.s && riscv64-linux-gnu-ld -o demo demo.o`. `-g` on `as` gives line info (source lines in stops, `disassemble /s`); without it stops print `0x... in _start ()` [E].

Program used below (the file behind every gdb transcript; `.cfi_*` make unwinding work, section 5; the `la gp` block is the gp initialisation, see section 9; it exits with `sum>>2` = 25 so the checker notices a wrong `sum`):

```asm
# check: run exit=25
        .text
        .globl  _start
_start:
        .cfi_startproc
        .cfi_undefined ra
        .option push
        .option norelax
        la      gp, __global_pointer$
        .option pop
        la      a0, array
        li      a1, 4
        call    sum
        la      t0, result
        sd      a0, 0(t0)
        fmv.d.x ft0, a0
        vsetivli t2, 2, e64, m1, ta, ma
        vmv.v.x v1, a0
        srli    a0, a0, 2       # exit status 25 = sum(10,20,30,40)>>2, so the check fails if sum is wrong
        li      a7, 93
        ecall
        .cfi_endproc

        .globl  sum
        .type   sum, @function
sum:
        .cfi_startproc
        addi    sp, sp, -16
        .cfi_def_cfa_offset 16
        sd      ra, 8(sp)
        .cfi_offset ra, -8
        sd      s0, 0(sp)
        .cfi_offset s0, -16
        li      s0, 0
1:      beqz    a1, 2f
        ld      t1, 0(a0)
        add     s0, s0, t1
        addi    a0, a0, 8
        addi    a1, a1, -1
        j       1b
2:      mv      a0, s0
        ld      s0, 0(sp)
        .cfi_restore s0
        ld      ra, 8(sp)
        .cfi_restore ra
        addi    sp, sp, 16
        .cfi_def_cfa_offset 0
        ret
        .cfi_endproc
        .size   sum, .-sum

        .data
        .balign 8
array:  .dword  10, 20, 30, 40
result: .dword  0
```

Real session (verbatim apart from the vdso warning and QEMU's `Terminated via GDBstub` line; `sp` shifts with the size of environment and argv, by multiples of 0x10, so expect other numbers); `s1.gdb` = `set pagination off`, `set architecture riscv:rv64`, `file demo`, `target remote :12345`, `break *0x1011c`, `continue`, `display/i $pc`, `stepi`, `stepi`, `nexti`, `x/6i $pc`, `info registers pc sp ra a0 a1 s0`, `x/2gx $sp`, `bt`, `finish` [E]:

```console
$ (qemu-riscv64-static -cpu max -g 12345 ./demo & sleep 1; gdb-multiarch -q -batch -x s1.gdb; wait)
The target architecture is set to "riscv:rv64".
_start () at demo.s:8
8	        la      gp, __global_pointer$
Breakpoint 1 at 0x1011c: file demo.s, line 27.

Breakpoint 1, sum () at demo.s:27
27	        addi    sp, sp, -16
29	        sd      ra, 8(sp)
1: x/i $pc
=> 0x1011e <sum+2>:	sd	ra,8(sp)
31	        sd      s0, 0(sp)
1: x/i $pc
=> 0x10120 <sum+4>:	sd	s0,0(sp)
33	        li      s0, 0
1: x/i $pc
=> 0x10122 <sum+6>:	li	s0,0
=> 0x10122 <sum+6>:	li	s0,0
   0x10124 <sum+8>:	beqz	a1,0x10132 <sum+22>
   0x10126 <sum+10>:	ld	t1,0(a0)
   0x1012a <sum+14>:	add	s0,s0,t1
   0x1012c <sum+16>:	addi	a0,a0,8
   0x1012e <sum+18>:	addi	a1,a1,-1
pc             0x10122	0x10122 <sum+6>
sp             0x2aaaabaaa600	0x2aaaabaaa600
ra             0x100fe	0x100fe <_start+22>
a0             0x11000	69632
a1             0x4	4
s0             0x0                 0x0
0x2aaaabaaa600:	0x0000000000000000	0x00000000000100fe
#0  sum () at demo.s:33
#1  0x00000000000100fe in _start () at demo.s:12
_start () at demo.s:13
13	        la      t0, result
1: x/i $pc
=> 0x100fe <_start+22>:	addi	t0,gp,-2016
```

Reading it: QEMU stops at the first instruction, not at `main` [E]. `display/i` prints after each stop [S4]. `x/2gx $sp` shows `[sp]=old s0`, `[sp+8]=ra` exactly as the CFI says [E]. `finish` returned to `0x100fe` (the instruction after the call) using CFI [S3][E].

## 1a. gdb on dynamically linked programs (sysroot)

A dynamically linked guest names its interpreter (`/lib/ld-linux-riscv64-lp64d.so.1`). Two sides need the target's libraries, and they are configured separately:

| Side | Setting | What happens without it |
|---|---|---|
| QEMU-user | `-L SYSROOT` or `QEMU_LD_PREFIX=SYSROOT` ("set the elf interpreter prefix to 'path'") [S40][E: `-h`] | `qemu-riscv64-static: Could not open '/lib/ld-linux-riscv64-lp64d.so.1': No such file or directory`, exit 255 [E] |
| gdb | `set sysroot SYSROOT` [S39] (before `target remote`; that order was tested) | no library symbols: breakpoint on `puts` stays on `puts@plt`, `bt` shows no libc frames, see transcript [E] |

The sysroot is laid out like the target (`SYSROOT/lib`, `SYSROOT/usr/lib`) [S39]. When this was written no riscv libc was installed here (now `libc6-riscv64-cross` and `libc6-dev-riscv64-cross` 2.39-0ubuntu8cross1 are installed under `/usr/riscv64-linux-gnu`, `dpkg -l` [E]); the download below needs no sudo [E] (noble package names; elsewhere `apt-cache search riscv64-cross`, `unverified`):

```console
$ cd ${S} && apt-get download libc6-riscv64-cross && dpkg -x libc6-riscv64-cross_*.deb ${S}/sysroot2     # S = any scratch dir
$ SR=${S}/sysroot2/usr/riscv64-linux-gnu       # holds lib/ld-linux-riscv64-lp64d.so.1 and lib/libc.so.6 (glibc 2.39)
```

The package has no `libc.so` linker script (it is in `libc6-dev-riscv64-cross`: `dpkg -c` lists `usr/riscv64-linux-gnu/lib/libc.so`), so link against the soname file and give ld the interpreter's directory (otherwise, when the interpreter is not on ld's default search path, ld prints `warning: ld-linux-riscv64-lp64d.so.1, needed by .../libc.so.6, not found`, then a long list of `undefined reference to ..@GLIBC_PRIVATE` errors, and writes no output; reproduced with `ld -nostdlib` and a copied `lib/`. With the cross libc installed in `/usr/riscv64-linux-gnu`, ld 2.42 searches that directory by default and links without `-rpath-link`) [E]. Program `dyn.s` (this block minus its first comment line; no crt1: `_start` calls `puts`, then `exit`):

```asm
# check: assemble
        .text
        .globl  _start
_start:
        .cfi_startproc
        .cfi_undefined ra
        .option push
        .option norelax
        la      gp, __global_pointer$
        .option pop
        la      a0, msg
        call    puts
        li      a0, 7
        call    exit
        .cfi_endproc
        .section .rodata
msg:    .asciz  "hello from libc"
```

```console
$ riscv64-linux-gnu-as -g -o dyn.o dyn.s
$ riscv64-linux-gnu-ld -o dyn --dynamic-linker /lib/ld-linux-riscv64-lp64d.so.1 -rpath-link $SR/lib -L$SR/lib -l:libc.so.6 dyn.o
$ qemu-riscv64-static -L $SR ./dyn; echo $?
hello from libc
7
$ (qemu-riscv64-static -L $SR -g 12351 ./dyn & sleep 1; gdb-multiarch -q -batch -x sys.gdb; wait)     # sys.gdb below
```

`sys.gdb` = `set pagination off`, `set sysroot $SR`, `file dyn`, `target remote :12351`, `break puts`, `continue`, `info sharedlibrary`, `bt`, `info symbol $pc`. Output verbatim apart from the QEMU `Terminated via GDBstub` line and with `SR/` standing for the sysroot path [E]:

```console
0x00002aaaababcf58 in ?? () from SR/lib/ld-linux-riscv64-lp64d.so.1
Breakpoint 1 at 0x10368

Breakpoint 1, 0x00002aaaabb4f88c in puts () from SR/lib/libc.so.6
From                To                  Syms Read   Shared Object Library
0x00002aaaabaaccd8  0x00002aaaabac343e  Yes (*)     SR/lib/ld-linux-riscv64-lp64d.so.1
0x00002aaaabb142c0  0x00002aaaabbf6b10  Yes (*)     SR/lib/libc.so.6
(*): Shared library is missing debugging information.
#0  0x00002aaaabb4f88c in puts () from SR/lib/libc.so.6
#1  0x0000000000010394 in _start () at dyn.s:11
puts + 28 in section .text of SR/lib/libc.so.6
```

With `set sysroot /nonexistent` instead, the failure signature is (excerpt; other lines omitted) [E]:

```console
warning: Unable to find dynamic linker breakpoint function.
warning: Could not load shared library symbols for 2 libraries, e.g. /lib/libc.so.6.
Do you need "set solib-search-path" or "set sysroot"?
Breakpoint 1, 0x0000000000010368 in puts@plt ()
        No          /lib/libc.so.6
#0  0x0000000000010368 in puts@plt ()
```

- The first stop is inside ld.so, not at the program's `_start`. `break puts` before libc is loaded resolves to the PLT stub (`Breakpoint 1 at 0x10368`) and moves to libc's `puts` once libc loads (the stop was at `puts+28`) [E].
- `(*)` = no debug info: the sysroot libc is stripped, yet names resolve from `.dynsym`, so `bt` and `info symbol` work but there are no lines or locals [E]. With `set debug separate-debug-file on` gdb is seen probing `SR/usr/lib/debug/.build-id/d6/3cdcf7....debug` (the libc build-id) and the host's `/usr/lib/debug/.build-id/...`, and a file with the libc's build-id at `SR/usr/lib/debug/.build-id/d6/3cdcf7....debug` (a copy of libc itself as a stand-in) was reported `yes!`; that a real `-dbg` package unpacked there supplies line info is `unverified` (none fetched) [E].
- `set solib-search-path DIRS` (colon-separated [S39]) is consulted "after 'sysroot' fails to locate the library, or if the path to the library is relative"; to use it alone, point `sysroot` at a nonexistent directory [S39]. Tested: `set sysroot /nonexistent` + `set solib-search-path $SR/lib` gave the same libc backtrace [E]. The manual warns a nonexistent sysroot "may interfere with automatic loading of shared library symbols" [S39]; prefer `set sysroot`.
- Default sysroot `target:` makes gdb fetch libraries through the remote connection: here it worked (`Reading /lib/libc.so.6 from remote target...`) but gdb warns `File transfers from remote targets can be slow. Use "set sysroot" to access files locally instead.` [E][S39: "target:" needs a target that supports `remote get`].

## 2. Stepping and examining

| Want | gdb command | Notes |
|---|---|---|
| one instruction / step over `jal ra` | `stepi` (`si`) / `nexti` (`ni`) [S3] | `step` skips functions with no line info; use `stepi` there [S3] |
| run to return | `finish` [S3] | needs a correct unwind (section 5) |
| next instruction at every stop | `display/i $pc` [S4] | `display/FMT addr` re-runs `x/FMT addr` at each stop [S4]; `set disassemble-next-line on` also shows the next instruction [S8] |
| disassemble at pc | `x/5i $pc` [S5] | `=>` marks pc [S5]; count `N` still applies to `i` [S5] |
| disassemble a function | `disassemble sum`, `/r` raw bytes in instruction order, `/b` in memory order, `/s` source+asm [S8] | the manual prefers `/s` [S8]; gdb 15.1 `help disassemble` says `/m` "is deprecated in favor of /s" [E] |
| raw instruction bytes | `x/8hx $pc`, `x/4wx $pc` (`b h w g` units) [S5] | instructions are stored as 16-bit little-endian parcels [S30], so `h` units show them |
| memory | `x/4gx $sp`, `x/s ptr`, `x/-3i $pc` (negative count goes backwards; needs line info for `i`) [S5] | `x/i $pc-4` may land mid-instruction in RVC code and decode garbage [E]; use `disassemble /r` around pc |
| pc to source | `info line *0x1012a` | `Line 36 of "demo.s" starts at address 0x1012a <sum+14> ...` [E] |
| TUI | `layout asm` (asm+cmd), `layout split` (src+asm), `layout regs`, `tui reg float\|vector\|system\|general\|all` [S7] | needs a terminal: under `-batch` `layout asm` printed `Cannot enable the TUI when output is not a terminal` [E] |

- `set disassembler-options numeric|no-aliases` (and `priv-spec=`) works for RISC-V in gdb 15.1: `x/2i` printed `addi x2,x2,-16` / `sd x1,8(x2)`, and `no-aliases` printed `c.addi sp,-16` [E]. The manual still says only ARC, ARM, MIPS, PowerPC and S/390 [S8]; trust the binary (`show disassembler-options`) [E]. An empty `set disassembler-options` does not undo them (`x/i` kept printing `x2`), so restart gdb [E].
- gdb disassembles with the full binutils decoder regardless of the emulated CPU: a vector instruction on a `-cpu rv64` guest still prints correctly at the faulting pc [E].
- `set riscv use-compressed-breakpoints auto|on|off` controls `c.ebreak` vs `ebreak` insertion in compressed code [E: `help set riscv use-compressed-breakpoints`]; set it explicitly if breakpoints land wrongly in RVC code.

## 3. Registers

gdb prints ABI names; `s0` is shown as `fp`; `info registers` omits `zero`; `$pc`, `$sp`, `$fp` are standard aliases; registers are `$name` in expressions (`p/x $pc`, `set $sp += 4`) [S6][E]. DWARF register numbers (for `.cfi_offset`, `readelf -wf`): `abi-calling-convention.md`, "DWARF registers and CFI for hand-written functions".

| Command | Shows |
|---|---|
| `info registers` | integer registers and pc; no float, no vector [S6] |
| `info registers float` / `vector` / `system` / `csr` | a reggroup [S6]; `maint print reggroups` lists them (general float system vector all save restore csr) [E] |
| `info registers ft0 fa0 fcsr` | named registers; `ft0` prints `{float = ..., double = ...}` and `(raw 0x...)`; `fcsr` decodes `FRM`/flags [E] |
| `info registers v1 vl vtype vlenb` | `v1` prints union views `{q, l, w, s, b}`; `vl`/`vtype`/`vlenb` are plain registers [E] |

Under QEMU user mode with `-cpu max` (`info all-registers` printed 112 register lines; per-group counts from `info registers <group>`, [E]): `float` 35 (f0-f31, fflags, frm, fcsr), `vector` 32, `csr` and `system` 15 (fflags frm fcsr vstart vxsat vxrm vcsr seed cycle time instret vl vtype vlenb priv). `priv` is the virtual register (`prv:0 [User/Application]`); M/S-mode CSRs are not exposed by this user-mode stub [E]. The target description defines which registers exist: cpu (x0-x31, pc) is mandatory; fpu, csr, virtual (`priv`) and vector (one size) are optional (`unverified`: the S13 quotes cover only "cpu required" and "one size"; vector is absent on `-cpu rv64`, below) [S13]. On `-cpu rv64` (no V) `info registers vector` prints nothing and `info registers vl` says ``Invalid register `vl'`` [E].

After the `vmv.v.x` (pc `0x10112`) [E]: `info registers vl vtype vlenb` printed `vl 0x2 2`, `vtype 0xd8 216`, `vlenb 0x10 16`; `ft0` printed `{float = 1.40129846e-43, double = 4.9406564584124654e-322} (raw 0x0000000000000064)`; `fcsr` printed `0x0 NV:0 DZ:0 OF:0 UF:0 NX:0 FRM:0 [RNE (round to nearest; ties to even)]`.

`vtype` 0xd8: bit 7 `vma` and bit 6 `vta` set (`ma`, `ta`), bits 5:3 `vsew` = 0b011 (e64), bits 2:0 `vlmul` = m1 [S32]; `vlenb` = VLEN/8, so 16 = VLEN 128 for this QEMU CPU [S32]. Register values are for the selected frame; select frame 0 for true hardware values [S6]; gdb finds where an inner frame saved callee-saved registers from debug info, unwind info, or the machine code [S6].

## 4. Breakpoints and watchpoints

- `break *0x1011c`: `*address` sets a breakpoint where there is no debug info or source [S10][E].
- Hardware watchpoints cannot be inserted by the QEMU-user stub: `watch -l *(long *)0x11020` printed `Hardware watchpoint 1`, then at `continue` `Could not insert hardware watchpoint 1.` [E]. Force software: `set can-use-hw-watchpoints 0` [S9]. Software watchpoints single-step and report at the next statement, not the faulting instruction [S9]; here the stop pc was the instruction after the `sd` (`0x10106`) [E].
- `watch -l EXPR` (`-location`) watches the address, not the scoped expression [S9]. `rwatch` (read) and `awatch` (read or write) [S9] need hardware watchpoints: on this stub they end in `Could not insert hardware watchpoint`, and with `can-use-hw-watchpoints 0` gdb refuses them (`Can't set read/access watchpoint when hardware watchpoints are disabled.`) [E]. Register watch works (software): `watch $s0` reports `Old value = (void *) 0x0` / `New value = (void *) 0xa` [E].
- Find who clobbers a function's saved `ra`: break at its entry, watch `entry_sp - 8`. Real run on `clobber.s` (= `demo.s` plus a stray `sd s0, 8(sp)` in the loop) [E]:

```console
(gdb) break sum
(gdb) continue
(gdb) set can-use-hw-watchpoints 0
(gdb) watch -l *(long *)($sp-8)
(gdb) continue                      # first hit = the legitimate sd ra,8(sp)
Old value = 0
New value = 65790                   # 0x100fe, the return address
(gdb) continue                      # second hit = the bug
Old value = 65790
New value = 10
sum () at clobber.s:38
(gdb) bt
#0  sum () at clobber.s:38
#1  0x000000000000000a in ?? ()     # CFI reads the corrupted slot: frame 1 pc is garbage
```

Without the watch, the same program dies with `Program received signal SIGSEGV` at `0x0000000000000064 in ?? ()` (`ra` = 0x64 was returned to), `x/i $pc` says `Cannot access memory at address 0x64` and `bt` has only `#0` [E].

## 5. Stack, frames, CFI

Stack rules (16-byte `sp` alignment at entry and throughout, nothing preserved below `sp`, callee-saved set, frame pointer `s0` with `ra` at `fp-8`) are in `abi-calling-convention.md`; the debugging check at the entry of a suspect function is `p (long)$sp & 15` = 0 [S23][E] (plain `p $sp & 15` is an error in gdb 15.1: `Argument to arithmetic operation not a number or boolean.`). Inspecting: `bt` [S11], `frame N` / `up` / `down`, `info frame` (lists "Saved registers" and the caller's frame address) [S12], `x/4gx $sp`. `info frame` in `sum` after the prologue (excerpt; the full output also has `called by`, `source language`, `Arglist` and `Locals`) [E]:

```console
(gdb) info frame
Stack level 0, frame at 0x2aaaabaaa610:
 pc = 0x1012a in sum (demo.s:36); saved pc = 0x100fe
 Saved registers:
  ra at 0x2aaaabaaa608, fp at 0x2aaaabaaa600, pc at 0x2aaaabaaa608
```

Why CFI matters on hand-written code: `bt`, `up`, `finish` and register recovery in outer frames rely on unwind rules; gdb takes them from debug/unwind info and otherwise analyses the machine code [S6], which only copes with recognisable prologues [E]. Experiment [E]: `outer` allocates its frame unusually (`li t0,4096; sub sp,sp,t0; add t1,sp,t0; sd ra,-8(t1)`).

```console
with .cfi_* directives                     without .cfi_* (same code)
#0  inner () at cfi_t.s:30                 #0  inner () at cfi_n.s:21
#1  0x00000000000100d0 in outer ()...      #1  0x00000000000100d0 in outer () at cfi_n.s:14
#2  0x00000000000100b4 in _start ()...     Backtrace stopped: frame did not save the PC
```

For the plain `sum` prologue the no-CFI build still unwound (gdb recognised `addi sp,sp,-16; sd ra,8(sp)`) at every `stepi` stop, so missing CFI shows only on unusual prologues (alloca not tested) [E]. Without `.cfi_undefined ra` in `_start`, `bt` ends with the extra line `Backtrace stopped: frame did not save the PC`; with it `info frame` reports `Outermost frame: outermost` [E] (directive meaning: abi file; the `.cfi_*` in the demo program above are a working template).

Verify the emitted rules with `riscv64-linux-gnu-readelf -wf demo` (`-wf` = `--debug-dump=frames`; `--unwind` covers only IA64 and ARM tables) [S16][E]: CFA changes appear after the instruction that changes `sp` (`DW_CFA_advance_loc: 2 to 000000000001011e`, then `DW_CFA_def_cfa_offset: 16`, then `DW_CFA_offset: r1 (ra) at cfa-8`); the assembler's default CIE sets `DW_CFA_def_cfa_register: r2 (sp)`, return column r1 [E].

Tail calls: `tail f` is `auipc x6,..; jalr x0,..(x6)` (no link, `ra` untouched) [S26], so the tail-caller is absent from `bt`: in the `outer`/`inner` program in section 8, built `as -march=rv64gc_zba`, `bt` at `inner` showed `#1 0x00000000000100dc in _start ()` with `ra` = `0x100dc` (the instruction after `call outer`), and no `outer` frame [E].

## 6. QEMU as a poor-man's tracer

| Option | Effect |
|---|---|
| `-strace` (= `-d strace` = `QEMU_STRACE=1`) | every guest syscall, input and result, on stderr [S21][E: `-d help`] |
| `-d in_asm` | target code of each translated block [E: `-d help`] |
| `-d cpu` (+`fpu`, `vpu`) | register dump before each translation block (`vpu` adds vector regs) [E: `-d help`] |
| `-one-insn-per-tb` | one guest instruction per block; meant for analysing `-d` logs [S21] |
| `-d int,guest_errors,unimp` | exceptions, guest misbehaviour, unimplemented features [E: `-d help`] |
| `-D file` / `-dfilter A..B` or `A+size` | log to a file / only blocks in an address range [S22] |

Whole-run single-step trace: `qemu-riscv64-static -cpu max -d in_asm,cpu,nochain -one-insn-per-tb ./prog 2>trace.log` (`nochain` = do not chain TBs, for complete traces; `-d help` lists all items [S21]; register state is printed on entry to each block, so with one instruction per block it is the state before that instruction) [S21][E]. Narrow with `-dfilter 0x100b6+2`; the filter selects by block start, so it needs `-one-insn-per-tb` to isolate one instruction (without it `-dfilter 0x100b6..0x100b8` printed nothing because the block started at 0x100b0) [S22][E].

```console
$ qemu-riscv64-static -strace ./hello
148635 write(1,0x11106,3)hi
 = 3
148635 exit(0)
```

- `-strace` args are raw numbers (`0x11106`), guest stdout is interleaved; an unknown syscall number prints `Unknown syscall 9999` and the guest continues [E]; QEMU documents it as incomplete [S21]. The real `strace` does not work on qemu-user (ptrace not implemented) [S21][S41].
- QEMU prints with its own disassembler: `mv s0,zero`, `addi a1,zero,4`, relative branch offsets (`beqz a1,14 # 0x10132`) and `IN: sum` names; objdump/gdb print `li s0,0`, `li a1,4`, absolute targets [E]. Do not diff the two textually.
- On a fatal guest signal QEMU-user printed no message; it died with the signal, so the shell sees `128+N` (4 -> 132, 5 -> 133, 7 -> 135, 11 -> 139) [S36][S34][E]. For register state at the fault rerun with `-d in_asm,cpu -one-insn-per-tb` and read the last block, or use gdb (section 9) [E]. QEMU synthesises signals from virtual CPU exceptions [S21].

## 7. objdump and readelf

| Goal | Command |
|---|---|
| disassemble code sections | `riscv64-linux-gnu-objdump -d prog` [S15] |
| one function | `-d --disassemble=sum` (stops at end of function symbol) [S15] |
| include relocations (needed on `.o`) | `-dr prog.o` [S15] |
| source interleaved (needs `-g` or source on disk) | `-dS`; add `-l` for file:line labels [S15] |
| canonical instructions, numeric registers | `-d -M no-aliases,numeric` [S15] |
| draw intra-function jumps | `--visualize-jumps` (or `=color`, `=off`) [S15] |
| data in `.text` (jump tables, literals) | `-d` honours the `$d` mapping symbol and prints `.word 0x0000000c`; `-D` decodes the same bytes as instructions (`.insn 2, 0x000c` / `unimp`) [E][S24]; `-d` also assumes symbols sit on instruction boundaries, `-D` does not [S15] |
| range / diffable output | `--start-address=A --stop-address=B`; `--no-addresses --no-show-raw-insn`; `-z` shows zero blocks [S15] |
| ELF header, sections, relocs, attributes, CFI | `readelf -h`, `-SW`, `-rW`, `-A`, `-wf` [S16] |

- RISC-V `-M` options in the 2.42 binary: `numeric`, `no-aliases`, `priv-spec=1.9.1|1.10|1.11|1.12` (from `objdump -H`) [E]. The online manual also lists `max` [S15], but on 2.42 `objdump -d -M max` prints `unrecognized disassembler option: max` and disassembles normally (exit 0) [E]. Stripping `.riscv.attributes` from a V binary did not stop 2.42 decoding `vsetivli` [E].
- Mapping symbols `$x` (instructions) and `$d` (data) tell the disassembler where code ends [S24]; that is why `.word` tables in `.text` print as `.word 0x...` [E: jump table in section 8].
- Output columns: `addr:  rawbytes  mnemonic operands # comment`. 4 hex digits of raw bytes = 16-bit (compressed) instruction, 8 = 32-bit [S30][E]. Aliases are applied by default: `-M no-aliases` turns `sext.w a0,a0` into `c.addiw a0,0`, `ret` into `c.jr ra` (`c.jr x1` with `numeric`), `zext.w` into `add.uw a1,a0,zero` [E].
- On an unlinked `.o`, `addi a0,a0,0` placeholders for `%pcrel_lo` print as `mv a0,a0` and `jalr ra` as `jalr ra # 12 <_start+0x12>`; read the relocation line under it [E]. `readelf -r` truncates names without `-W` (`R_RISCV_PCREL_HI2`) [E].
- `readelf -A` on a `-march=rv64gcv` binary [E]: `Tag_RISCV_arch: "rv64i2p0_m2p0_a2p0_f2p0_d2p0_c2p0_v1p0_zmmul1p0_zve32f1p0..."`, the ISA string [S24]. Compare it to the CPU that ran it (`qemu-riscv64-static -cpu help` lists the models) [E]. `readelf -h`: `Flags: 0x5, RVC, double-float ABI`, `Machine: RISC-V` [E].
- Relocations seen in disassembly [S24]: `R_RISCV_CALL_PLT` on the `auipc` of a `call`/`tail` pair (+ `R_RISCV_RELAX`); `R_RISCV_PCREL_HI20` on `auipc`, with `PCREL_LO12_I`/`_S` on the following instruction pointing at the auipc's label, not the symbol; `R_RISCV_JAL` +-1 MiB; `R_RISCV_BRANCH` +-4 KiB (even signed 13-bit) [S24]. Real `readelf -rW demo.o` lines [E]: `R_RISCV_PCREL_HI20 array` and `R_RISCV_RELAX` at the same offset, `R_RISCV_PCREL_LO12_I .L0` 4 bytes later, `R_RISCV_CALL_PLT sum` + `R_RISCV_RELAX` on a `call`. Formulas: `abi-calling-convention.md`.

## 8. Recognising compiler idioms

`objdump` of a linked binary shows the final, relaxed code; compiler `-S` output (and `as` input) shows pseudo-instructions (`call`, `tail`, `lla`, `sw a5,sym,a4`) [CE][S26]; expansions are in `assembler-gas-llvm.md`. Use the right view for the question.

| Idiom | What it looks like | Source/proof |
|---|---|---|
| Prologue / epilogue | `addi sp,sp,-N; sd ra,N-8(sp); sd s0,N-16(sp)` ... `ld ra,..; ld s0,..; addi sp,sp,N; ret` (`jr ra` in gcc `-S`) | [CE]; `ret` = `jalr x0,0(x1)` [S26] |
| Frame-pointer prologue (`-O0`, `-fno-omit-frame-pointer`) | after the stores `addi s0,sp,N` so `s0` = CFA; locals addressed `-20(s0)` | [CE]; [S23] |
| `auipc`+`jalr` pair | `call f` = `auipc ra,hi; jalr ra,lo(ra)`; relaxed to a single `jal ra,f` within +-1 MiB | [S24][S26][E] |
| tail call | `tail f` = `auipc t1,hi; jalr x0,lo(t1)`; relaxed to `j f`. No link: `ra` untouched, caller frame already popped | [S26][E][CE] |
| `la sym` (default non-PIC) | `auipc rd,%pcrel_hi(sym); addi rd,rd,%pcrel_lo(L)` (two relocs, the `lo` points at the `auipc`) | [S26][S24] |
| `lui`+`addi`/load (`%hi/%lo`) | absolute-address pair, what the default code model produced in the capture (`-mcmodel=medany` gave PC-relative `lla`); non-PIE: Ubuntu's `riscv64-linux-gnu-gcc` 13.3.0 is built `--enable-default-pie` and at `-O2 -march=rv64gc` emitted `lla a5,.LANCHOR0` where `-fno-pie` emitted `lui a5,%hi(.LANCHOR0)` [E] | [CE][E] |
| `sext.w rd,rs` | `addiw rd,rs,0`: C `int` to `long`, `int` arithmetic results | [S28][S26][CE] |
| zero-extend `unsigned` to 64 | `slli rd,rs,32; srli rd,rd,32`; with Zba one `zext.w` = `add.uw rd,rs,zero` | [S26][S29][CE] |
| word ops | `addw`, `subw`, `slliw`, `addiw`: 32-bit operation, result sign-extended to 64; `add`, `ld`, `sd` are 64-bit | [S28] |
| switch jump table | bounds check `li t,N; bgtu a0,t,default`, `slli a0,a0,2`, table base via `lui/addi` or `auipc/addi`, `lw`, then (PIC/medany) `add` base, `jr` | [CE][E] |
| compressed | `c.` forms: 16-bit, low two bits not `11`; `-M no-aliases` shows `c.*` names | [S30][E] |
| `gp`-relative | `addi t0,gp,-2016`, `ld a5,-2040(gp)` (from `lui a5,%hi(counter)` + `ld a5,%lo(counter)(a5)`, `counter` 2040 bytes below `__global_pointer$`; ld 2.42, objdump [E]): linker relaxed `auipc+addi`/`lui+ld` for a symbol within +-2 KiB of `__global_pointer$` (details: abi file, "Linker relaxation and gp") | [S24][E][CE] |
| halfword zero | `c.unimp` / `unimp`: all-zero 16 bits is illegal; `unimp` assembles to `0000` with C but to `c0001073` (`csrrw x0,cycle,x0`) with `-march=rv64g` | [S31][S26][E] |

Compiler Explorer captures [CE] (`-O2 -march=rv64gc -mabi=lp64d`, compiler asm output; source in section 10):

```text
wrapper: addiw a0,a0,1 / tail bar               # return bar(x+1);
caller: addi sp,sp,-16 / sd s0,0(sp) / sd ra,8(sp) / mv s0,a0 / call bar / slliw a0,a0,1
        ld ra,8(sp) / addw a0,a0,s0 / ld s0,0(sp) / addi sp,sp,16 / jr ra
sw:     li a5,6 / bgtu a0,a5,.L8 / lui a5,%hi(.L10) / addi a5,a5,%lo(.L10) / slli a0,a0,2
        add a0,a0,a5 / lw a5,0(a0) / jr a5      # .L10: .word .L16 ... (absolute targets)
```

Same functions with `-O2 -march=rv64gc -mcmodel=medany -fno-inline`, "compile to binary" (linked, relaxed objdump) [CE]: `call bar` became `jal 104e8 <bar>`, tail calls became `j 104e8 <bar>`, `bgtu a0,a5` printed as `bltu a5,a0,1054a <sw+0x3e>` (swapped operands), the jump table became `auipc a4,0x0; addi a4,a4,66; slli a0,a0,0x2; add a0,a0,a4; lw a5,0(a0); add a5,a5,a4; jr a5` (relative entries), and `bump` was gp-relative: `addi a4,gp,-2032 # 12018 <counter>; ld a5,0(a4); addi a5,a5,1; sd a5,0(a4)`.

With `-march=rv64gc_zba` `zx` (`unsigned` to `unsigned long`) became `zext.w a0,a0`, and plain `widen` (`long f(int x){return x+1;}`) is `addiw a0,a0,1; ret`; `-O0`/`-fno-omit-frame-pointer` prologue: `addi sp,sp,-32; sd ra,24(sp); sd s0,16(sp); addi s0,sp,32` [CE].

Runnable: jump table with PC-relative offsets (the `-fPIC`/medany shape), exits 42. objdump prints the table as `.word 0x0000000c`, `.word 0x00000010`, `.word 0x00000014` instead of garbage instructions, because of the `$d` mapping symbol [E]:

```asm
# check: run exit=42
        .globl  _start
_start:
        li      a0, 2
        call    dispatch
        li      a7, 93
        ecall
dispatch:
        li      t0, 2
        bgtu    a0, t0, .Ldefault
        la      t1, .Ltable
        slli    t2, a0, 2
        add     t2, t1, t2
        lw      t2, 0(t2)
        add     t1, t1, t2
        jr      t1
.Ldefault:
        li      a0, 99
        ret
        .balign 4
.Ltable:
        .word   .Lc0 - .Ltable
        .word   .Lc1 - .Ltable
        .word   .Lc2 - .Ltable
.Lc0:   li      a0, 10
        ret
.Lc1:   li      a0, 20
        ret
.Lc2:   li      a0, 42
        ret
```

Runnable: `sext.w`, `zext.w` vs `slli/srli` on a value with bit 31 set, and a tail call (exit 41; mutations give 42 when `sext.w` is dropped, `zext.w` becomes `mv`, or the `srli` is dropped, and a `call` in place of `tail` never returns). Assembled `-march=rv64gc_zba` per the checker header; in the `.o`, objdump shows `tail inner` as `auipc t1,0x0` + `jr t1` with `R_RISCV_CALL_PLT inner` + `R_RISCV_RELAX`; linked it is `j 100ec <inner>`; `-M no-aliases` shows `zext.w` as `add.uw a1,a0,zero` and `sext.w` as `c.addiw a0,0` [E]:

```asm
# check: run exit=41 march=rv64gc_zba
        .globl  _start
_start:
        li      a0, 0x80000000
        sext.w  a0, a0
        zext.w  a1, a0
        slli    a2, a0, 32
        srli    a2, a2, 32
        sub     a3, a1, a2
        snez    a3, a3
        srai    a4, a0, 31
        addi    a4, a4, 1
        snez    a4, a4
        add     a3, a3, a4
        li      a0, -1
        call    outer
        add     a0, a0, a3
        li      a7, 93
        ecall
outer:
        addi    a0, a0, 41
        tail    inner
inner:
        addi    a0, a0, 1
        ret
```

gp relaxation seen on `demo.o` [E]: unlinked `la t0,result` = `auipc t0,0x0` + `mv t0,t0` with `PCREL_HI20 result`, `PCREL_LO12_I`, `R_RISCV_RELAX`; linked default = `addi t0,gp,-2016 # 11020 <result>`; linked with `ld --no-relax` = `auipc t0,0x1; addi t0,t0,-226` [S20]. Relaxation deletes bytes, so addresses in the `.o` are not final [S24]. Rules, conditions, and the crash when `gp` is not loaded: `abi-calling-convention.md`, "Linker relaxation and gp".

## 9. Mapping a crash back to its cause

Linux RISC-V user-mode trap mapping [S37]: illegal-instruction -> `SIGILL`/`ILL_ILLOPC`; instruction-address-misaligned -> `SIGBUS`/`BUS_ADRALN`; load/store/instruction access fault -> `SIGSEGV`/`SEGV_ACCERR`; misaligned load/store -> the kernel calls its `handle_misaligned_load/store` and raises `SIGBUS`/`BUS_ADRALN` if that fails. POSIX does not fix the exception-to-signal mapping [S34]. `si_code` refines the cause (`SEGV_MAPERR` unmapped vs `SEGV_ACCERR` permissions; `BUS_ADRALN`) [S35]; a native process can read it in a handler or via `$_siginfo`, but the QEMU stub cannot supply it (`Unable to read siginfo`) [E]. Under `qemu-riscv64-static` the same signals reach the guest, but QEMU-user differs in some cases (table).

| Observation | Cause | Confirm |
|---|---|---|
| `SIGILL`, gdb `x/i $pc` decodes a sane instruction (exit 132) | extension not implemented by the emulated CPU: V on `-cpu rv64`, `clz` on `-cpu rv64,zbb=false` (both exit 132; `-cpu max`, `-cpu rv64` or no `-cpu` (default `max` [S42]) for Zbb: exit 0) [E] | `readelf -A` `Tag_RISCV_arch` vs the CPU; rerun with `-cpu max` [E]. On Linux the illegal-instruction handler first calls `riscv_v_first_use_handler` and signals only if it did not handle the trap [S37] |
| `SIGILL` at pc in data / `.word 0` | executing zeroed or non-code memory: all-zero 16 bits is a defined illegal instruction [S31][S26] | `x/4hx $pc`; `unimp` ran as exit 132 [E] |
| `SIGILL` on `csrr a0,mstatus` | CSR access without privilege raises illegal-instruction [S33] | exit 132 in user mode [E] |
| `SIGSEGV`, `$pc` garbage / unmapped, `x/i $pc`: `Cannot access memory` | `ret` through a clobbered `ra`, or call through a bad pointer | `info registers ra`; `bt` frame 1 pc via CFI; software `watch -l` on the saved-`ra` slot (section 4) [E] |
| `SIGSEGV`, faulting address `0xffffffff........` | a pointer passed through a word op (`addw`, `addiw`, `sext.w`, `lw` of a pointer): result is the low 32 bits sign-extended [S28]; the prefix appears only when bit 31 is set | repro below [E] |
| `SIGSEGV` on a load/store with tiny negative offset from `gp`, `gp` = 0 | linker relaxed an access to `gp`-relative but `_start` never loaded `gp` (`gp` was 0 at `_start` under qemu-user [E]); mechanism and fix: abi file, "Linker relaxation and gp" | `info registers gp t0`: `gp` 0 and the address register a tiny negative number (`t0` = -2040 in the repro below; `x/i $pc` shows the access, `objdump -d` the `addi t0,gp,-2040`) [E] |
| `SIGBUS` at an `amo*` or `lr` | atomic on a not naturally aligned address (QEMU-user: exit 135 for `amoadd.w`, `amoadd.d` and `lr.w`; a misaligned `sc.w` with no reservation did not trap, exit 0) | `info registers` of the address register [E] |
| `qemu: unhandled CPU exception 0 - aborting`, no signal, exit 1 | instruction-address-misaligned: jump target not IALIGN-aligned, reproduced with `-cpu rv64,c=false` and a target +2 [S27]; reported on the jump, not the target [S27] | printed `pc` is the `jr` [E]. Assembling without C is not enough: on the default CPU (C enabled) the same jump to +2 decoded mid-instruction and died with `SIGILL` (exit 132) [E] |
| `SIGTRAP` (133) | `ebreak` [S27] | [E] |
| no fault, wrong result | misaligned `sp` (4 mod 8: `sd ra,8(sp)`, `ld a1,8(sp)`, `lw a2,2(sp)` ran silently under QEMU-user, exit 0 [E]; the ABI demands 16-byte alignment [S23], misaligned accesses are EEI-dependent [S27], so damage shows up later), clobbered callee-saved register | `p (long)$sp & 15` at function entry; see below |
| plain misaligned `ld/sd/lw` | EEI-dependent: may succeed or trap [S27]; QEMU-user executed them silently (exit 0) [E]; Linux emulates or `SIGBUS` [S37] | do not rely on it |

Repros. The checker asserts only normal exits, so the gp repro below is checked for assembly only; the crashing runs were measured [E] (each program ends in `li a0,0; li a7,93; ecall`; shell status = `128+signal` [S36]): gp repro 139, word-op pointer 139, `vsetivli` on `-cpu rv64` 132 (exit 0 on `-cpu max`), misaligned AMO 135, misaligned `sp` 0.

Missing `gp` init: the linker turns `la t0,result` into `addi t0,gp,-2040`, `gp` is 0, the store faults. Fix and the documented `gp` idiom: `abi-calling-convention.md`, "Linker relaxation and gp" (the demo program in section 1 shows it):

```asm
# check: assemble   (killed by SIGSEGV when run, shell status 139)
        .globl  _start
_start:
        la      t0, result
        li      a0, 1
        sd      a0, 0(t0)
        li      a0, 0
        li      a7, 93
        ecall
        .data
        .balign 8
pad:    .dword  0
result: .dword  0
```

gdb at the fault (verbatim) [E]; the faulting instruction is the `sd`, and `objdump -d` shows `addi t0,gp,-2040 # 11108 <result>` where the source said `la t0,result`:

```console
Program received signal SIGSEGV, Segmentation fault.
0x00000000000100ee in _start ()
=> 0x100ee <_start+6>:	sd	a0,0(t0)
t0             0xfffffffffffff808	-2040
gp             0x0	0x0
```

Missing extension: `vsetivli t0,4,e32,m1,ta,ma` as the first instruction (then `li a0,0; li a7,93; ecall`) assembled and run under `-cpu rv64`: gdb shows `Program received signal SIGILL, Illegal instruction.` and `x/i $pc` prints the instruction; `qemu -d in_asm` lists it at the pc but nothing after it; exit 132 [E].

Word op on a pointer: `mv a0,sp; addw a0,a0,zero` (the `sext.w` idiom) then `ld a1,0(a0)` ends in `SIGSEGV` (exit 139); gdb shows `a0 0xffffffffabaaa670` while `sp` is `0x2aaaabaaa670` (values vary with the environment; the pattern is `sp` with bit 31 sign-extended), and `-d in_asm,cpu -one-insn-per-tb` shows the same `a0` in the block before the `ld` [E].

Misaligned AMO: `addi sp,sp,-16; addi t0,sp,2; li t1,1; amoadd.w t2,t1,(t0)` ends in `SIGBUS` (exit 135; gdb: `Program received signal SIGBUS, Bus error.`, pc at the `amoadd.w`) [E].

Clobbered `ra`: section 4. Clobbered callee-saved register: no fault, the caller's value changes; find the writer with the software `watch $s0`, or compare `info registers s0` at the call site and after the call [E: `watch $s0` fired in `sum` at each `add s0,s0,t1`]. A `sum` that omits its `ld s0,0(sp)` restore is the standard instance; `s0`-`s11` must be preserved [S23].

Branch / jump out of range is an assembler or linker message, not a crash [E]: an out-of-range `beq` assembles as `bne` over a `j` [S26] (branch range +-4 KiB, `jal` +-1 MiB [S24]); `jal ra,far` 64 MiB away fails at link time with ``relocation truncated to fit: R_RISCV_JAL against `far'`` (for a global `far`: ``against symbol `far' defined in .text section in FILE.o``) [E: ld 2.42]. Fix: `call far` / `tail far` (`auipc`+`jalr`) [S24][S26], or `jump far, t0` [S26].

## 10. Compiler Explorer (godbolt.org) as an oracle

Usage (compiler ids, REST API, filters, binary mode, privacy: send reduced examples only): `tools-and-resources.md`, "Compiler Explorer". What the [CE] captures here used: compiler `rv64-cgcc1420` (RISC-V (64-bits) gcc 14.2.0) with `-O2 -march=rv64gc -mabi=lp64d` (`-mcmodel=medany -fno-inline` and "compile to binary" for the linked captures, with the two `extern` declarations replaced by definitions `int bar(int x) { return x * 3; } long counter;` so that it links; the `bar` body moves the printed addresses, not the shapes); the `-O0` capture shows a frame-pointer prologue and a redundant `sext.w` after `addiw` [CE]. Binary mode fails to link when the source references undefined symbols (`undefined reference to bar`, empty asm) [CE]. Source of every capture in section 8:

```c
// check: compile cflags="-march=rv64gc -mabi=lp64d"
extern int bar(int); extern long counter; int lastval;
long widen(int x) { return x + 1; }
unsigned long zx(unsigned x) { return x; }
int wrapper(int x) { return bar(x + 1); }
int caller(int x) { int r = bar(x); return r * 2 + x; }
int sw(int x) { switch (x) { case 0: return bar(10); case 1: return bar(21); case 2: return bar(32);
  case 3: return bar(43); case 4: return bar(54); case 5: return bar(65); case 6: return bar(76);
  default: return -1; } }
void bump(void) { counter++; lastval = (int)counter; }
```

## 11. Pitfalls

1. Docs vs tools: `set riscv numeric-register-names` is in the current gdb manual [S14] but `help set riscv` in gdb 15.1 only lists `use-compressed-breakpoints`; use `set disassembler-options numeric` [E]. `objdump -M max` [S15] is only a warning on 2.42 [E]. QEMU `-g PORT,suspend=n` [S21] does not work on 8.2.2 [E]. Check `-h`/`--help`/`help` on the installed binary.
2. `gp` is 0 at `_start` and relaxed code is `gp`-relative, so the first access to a relaxed data symbol segfaults (section 9; abi file, "Linker relaxation and gp"). Relaxation is per site: in `demo.s` `la a0,array` (exactly `gp-0x800`) stayed `auipc`+`addi` while `la t0,result` (`gp-2016`) was relaxed [E]; initialise `gp`, do not guess which sites relax.
3. QEMU-user stub: no hardware watchpoints (`set can-use-hw-watchpoints 0`; stop pc is after the write; `rwatch`/`awatch` unavailable) [S9][E]; `$_siginfo` unreadable [E]; QEMU stops at the entry point and `run` is not applicable [S2][E]; dynamically linked guests need `-L` and `set sysroot` (section 1a).
4. Reserved/illegal-encoding behaviour is platform-defined [S27]; a missing SIGILL does not prove an encoding is valid.

## 12. Further reading (opened, live 2026-12-02)

gdb manual "Files" (sysroot, solib-search-path): https://sourceware.org/gdb/current/onlinedocs/gdb/Files.html; GNU as RISC-V dependent features: https://sourceware.org/binutils/docs/as/RISC_002dV_002dDependent.html
