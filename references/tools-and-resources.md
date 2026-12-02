# Tools, simulators, test suites, resources, pitfalls (RV64 / Linux)

Checked live on 2026-12-02. Tags: `[Sn]` = verbatim quote in `sources/tools.sources.md`; `[E]` = reproduced on this host (GNU binutils 2.42, QEMU 8.2.2 user mode, GDB 15.1, LLVM 18.1.3, riscv64-linux-gnu-gcc 13.3.0, qemu-system-riscv64 8.2.2); `unverified` = neither sourced nor runnable here.
Not installed here, so documented from their own READMEs and never run: Spike, pk, Sail, RARS, Ripes, Venus. Do not claim their output. qemu-system-riscv64 8.2.2 is installed; one bare-metal test ran (section 2), no other example in this file was run with it.

## Contents
1. Which tool answers which question
2. QEMU user mode (the runner the checker uses)
3. Spike/pk, Sail, riscv-opcodes, riscv-tests/arch-test
4. Compiler Explorer (owner of all godbolt usage details)
5. Teaching simulators (syscall conventions differ)
6. Encoders/decoders and a second opinion (GNU vs LLVM)
7. Specs: where they live, how to find the ratified one
8. Extension naming and versioning
9. Reading list
10. Pitfalls checklist for hand-written RV64 asm

## 1. Which tool answers which question

| Question | Reach for | Note |
|---|---|---|
| Does my `_start` + raw-syscall program run? | `qemu-riscv64-static -cpu max` | the runner `scripts/rv-run.sh` and the checker's `run` blocks use [E] |
| What did the hart do instruction by instruction? | QEMU `-d in_asm,cpu`, `-strace`, `-g` + gdb-multiarch | section 2 |
| What must this instruction do, executably? | Sail `sail_riscv_sim` | section 3 |
| M/S-mode, CSR, trap-handler code | Spike, or `qemu-system-riscv64 -M virt` | Spike not installed; qemu-system 8.2.2 ran a bare-metal test (section 2); the checker runs such blocks with `# check: system` |
| Bits of instruction X / is this bit pattern valid? | `as -al`, `llvm-mc --show-encoding` / `--disassemble`, `riscv-opcodes` | sections 3, 6 |
| Is the assembler or my reading wrong? | assemble with GNU as and llvm-mc, compare | section 6 |
| Compiler's idiom for X | Compiler Explorer | section 4 |
| Is extension X ratified? | Confluence "Ratified ISA Extensions" + docs.riscv.org | section 7 |
| GUI stepping for a course | RARS, Ripes, Venus (non-Linux ecalls) | section 5 |

## 2. QEMU user mode

The tools must be on PATH (or use `scripts/rv-run.sh p.s`, which assembles, links and runs under qemu-user); `p.s` is the `stdout="hi\n"` block below:

```console
$ riscv64-linux-gnu-as -march=rv64gc -o p.o p.s && riscv64-linux-gnu-ld -o p p.o && qemu-riscv64-static -cpu max ./p; echo $?
```

| Option | Effect | Src |
|---|---|---|
| `-cpu model` | select CPU; `-cpu help` lists models and feature switches | [S43] |
| `-g port` | wait for a gdb connection on port | [S43] |
| `-d in_asm`, `-d cpu`, `-D file` | log translated guest instructions / registers before each TB | [E] (`-d help` lists items) |
| `-strace` or `QEMU_STRACE=1` | print each syscall and result | [S43][E] |
| `-one-insn-per-tb` | one guest instruction per translation block, for `-d` logs | [S43] |

- linux-user default CPU is `max` [S44]. `-cpu rv64` has no V: a `vsetvli` program died with SIGILL (shell status 132); `-cpu rv64,v=true` ran it [E]. CPU models in 8.2.2: `any max rv64 shakti-c sifive-e51 sifive-u54 thead-c906 veyron-v1 x-rv128` [E].
- User mode emulates a Linux kernel, not a platform: it translates syscalls for a Linux program [S43]; no M-mode, no trap handler of yours. For that use `qemu-system-riscv64 -M virt` ("a platform which does not correspond to any real hardware" [S45]). qemu-system-riscv64 8.2.2 ran the block below, linked with `ld -Ttext=0x80000000`, as `qemu-system-riscv64 -M virt -bios none -nographic -kernel bm`: `csrr a0,mhartid` executed without a trap, `k` came out of the UART at `0x10000000`, and the store of `0x5555` to `0x100000` ended QEMU with status 0 [E].

```asm
# check: system exit=0 stdout="k\n"
.text
.globl _start
_start:
  li t0, 0x10000000  # virt UART data register
  li t1, 'k'
  sb t1, 0(t0)
  li t1, '\n'
  sb t1, 0(t0)
  csrr a0, mhartid   # machine-level CSR; no trap here, else no exit 0
  li t0, 0x100000    # virt sifive_test device
  li t1, 0x5555      # 0x5555 = exit 0
  sw t1, 0(t0)
1: j 1b
```

- QEMU hides hardware limits: a misaligned `lw` returned the right data although the spec allows trapping [E]. Its memory-ordering behaviour was not checked: `unverified`.

```asm
# check: run exit=0 stdout="hi\n"
.text
.globl _start
_start:
  li a7, 64          # write(fd=a0, buf=a1, len=a2)
  li a0, 1
  la a1, msg
  li a2, 3
  ecall              # a0 = bytes written, or -errno
  addi a0, a0, -3    # exit status 0 only if write returned 3
  li a7, 93          # exit(status=a0)
  ecall
.data
msg: .ascii "hi\n"
```

gdb session against qemu-user [E]:

```console
$ qemu-riscv64-static -g 12345 ./p &
$ gdb-multiarch -q -batch -ex "set architecture riscv:rv64" -ex "target remote :12345" -ex "break *0x100f8" -ex "continue" -ex "info registers a7 a0 pc" -ex "x/2i \$pc" -ex "stepi" ./p
Breakpoint 1, 0x00000000000100f8 in _start ()
a7             0x40	64
a0             0x1	1
pc             0x100f8	0x100f8 <_start+16>
=> 0x100f8 <_start+16>:	ecall
   0x100fc <_start+20>:	addi	a0,a0,-3
hi
0x00000000000100fc in _start ()
```
A harmless `warning: BFD: ... system-supplied DSO ... corrupt string table index` appears; ignore it. Break addresses come from `objdump -d`.

## 3. Spike/pk, Sail, riscv-opcodes, riscv-tests/arch-test

None is installed here; none of their output may be claimed.

| Tool (URL) | What it is | Reach for it when |
|---|---|---|
| Spike + pk, https://github.com/riscv-software-src/riscv-isa-sim | "implements a functional model of one or more RISC-V harts" [S1]; run `spike pk hello`; `--isa=<name>`, `-m<n>` MiB, `-l`, `--log-commits`, `-d` [S1][S2]. pk "can host statically-linked RISC-V ELF binaries" and proxies I/O syscalls to the host [S3]. Spike is sequentially consistent (pitfall 25); gdb needs OpenOCD [S1] | M/S-mode and CSR experiments, custom `--isa`, commit logs to diff against another model. For Linux syscall behaviour use qemu-user |
| Sail, https://github.com/riscv/sail-riscv | formal ISA model "adopted by RISC-V International"; builds a C++ `sail_riscv_sim <elf-file>`; unratified extensions need `--enable-experimental-extensions` [S4]. It is the oracle riscv-arch-test computes expected results from [S7] | settle "what must this instruction do" when Spike, QEMU and prose disagree; sources under `model/extensions/` [S4] |
| riscv-opcodes, https://github.com/riscv/riscv-opcodes | "enumerates standard RISC-V instruction opcodes and control and status registers" [S5]; `extensions/` ratified, `extensions/unratified/`; lines like `lui rd imm20 6..2=0x0D 1..0=3`; `make` writes `instr_dict.json` with `mask`, `match`, `variable_fields` [S5] | exact encoding of an instruction: `grep "^\s*<name>" extensions/rv* extensions/unratified/rv*` [S5] |
| riscv-tests, https://github.com/riscv-software-src/riscv-tests; riscv-arch-test (ACT4), https://github.com/riscv/riscv-arch-test | riscv-tests: "unit tests for RISC-V processors", per-TVM asm (`rv64ui` = user integer), `RVTEST_PASS`/`RVTEST_FAIL` [S6]. arch-test: self-checking ELFs "intended to help test that a design faithfully implements the RISC-V specification", "not verification tests"; GCC 15/Binutils 2.44 or LLVM 22 "officially supported" (host binutils is 2.42) [S7] | read `rv64ui-*` sources for corner-case tests and the self-check idiom; run them to validate a simulator or core, not your program. riscv-tests caveat: "self-checks rely on correct functioning of the processor instructions used to implement the self check" [S6] |

## 4. Compiler Explorer (godbolt.org)

Owner of all godbolt usage details; other files point here.

- Targets: C/C++ gcc and clang, rv32 and rv64: `rv64-cgcctrunk` ("RISC-V (64-bits) gcc (trunk)"), `rv64-cgcc1420` ("RISC-V (64-bits) gcc 14.2.0"), `rv64-cclang` ("RISC-V rv64gc clang (trunk)") [S8]. Hand-written asm: language `assembly`, e.g. `gnuasriscv64g1420` = "RISC-V binutils 2.42.0" (same version as this host) [S57]. List with `GET /api/compilers/<language-id>?fields=id,name,instructionSet` [S58][E].
- Compile: `POST /api/compiler/<compiler-id>/compile` [S58]. Send `Accept: application/json` (default reply is plain text) [S58]. Put the JSON in a file and use `curl --data-binary @file`: inline JSON has shell-escaping problems [S58]. Result: `.code` (0 = ok), `.asm[].text` lines [S58]. Filters are true/false: `binary`, `binaryObject`, `labels`, `intel`, `directives`, `demangle`, `commentOnly`, `execute`, `libraryCode`, `trim`, `debugCalls` [S58].

```console
$ python3 -I -c 'import json;print(json.dumps({"source":"int f(int x){return x+1;}\n","options":{"userArguments":"-O2 -march=rv64gc -mabi=lp64d","filters":{"binary":False,"commentOnly":True,"directives":True,"labels":True}},"lang":"c"}))' > req.json
$ curl -s -H 'Content-Type: application/json' -H 'Accept: application/json' --data-binary @req.json https://godbolt.org/api/compiler/rv64-cgcc1420/compile | python3 -I -c 'import sys,json; print("\n".join(l["text"] for l in json.load(sys.stdin)["asm"]))'
f:
        addiw   a0,a0,1
        ret
```
- Same call with id `gnuasriscv64g1420`, `"lang":"assembly"`, source `.text\nf:\n  addiw a0, a0, 1\n  ret\n`, `userArguments` `-march=rv64gc`, `"binary":true` returned code 0 and `f:` / `addiw a0,a0,1` / `ret` [E].
- `binary:false` (compiler asm) keeps pseudos and `%hi`/`%lo` (`lui a4,%hi(g)`, `sw a5,%lo(g)(a4)`); `binary:true` links and disassembles with real addresses (`lui a4,0x12`, `sw a5,16(a4) # 12010 <g>`) and adds linker-made text (`_PROCEDURE_LINKAGE_TABLE_`, a `main` stub, `load_gp`). This output was seen once on godbolt gcc 14.2.0 on 2026-12-02 and could not be re-run (godbolt.org not reachable from this host): `unverified`. Output differs between gcc versions: local riscv64-linux-gnu-gcc 13.3.0 with the same source and flags inlines `bar` and emits `sw a0,.LANCHOR0,a4` [E: `riscv64-linux-gnu-gcc -O2 -march=rv64gc -mabi=lp64d -S -o - g.c`]. Original request: `rv64-cgcc1420`, `-O2 -march=rv64gc -mabi=lp64d`, source `int g; extern int bar(int); int f(int x){ g=x; return bar(x)+g; } int bar(int y){return y;}`, same request as above with `binary` toggled. Compiler idioms to expect: `debugging-and-reading.md` "Recognising compiler idioms".
- It compiles; it does not run your syscall program: `supportsExecute` is false for all 96 riscv C compilers on 2026-12-02 (343 non-RISC-V C compilers report true, so the field is real; the C++ list has the same 96, none executable) [E: `https://godbolt.org/api/compilers/c?fields=id,instructionSet,supportsExecute`]. Pass `-march` explicitly (pitfall 1).
- Source sent to godbolt.org leaves the machine: send minimal reduced examples, never project code.

## 5. Teaching simulators: RARS, Venus, Ripes

Their console-I/O `ecall` numbers are SPIM/MARS-style, not Linux: RARS takes the number in `a7` with print_int = 1 and print_string = 4, next to a few Linux-numbered calls (Read 63, Write 64, Exit2 93) [S10]; so does the Ripes 2.0.0 table, which also has exit 93 (2.1.0+ is documented only in the app) [S14]; Venus takes it in `a0` [S12]; Linux numbers are in `a7` with write 64, exit 93 [S31][S33]. The concrete collision: RARS `a7=4` is Linux `io_getevents` and `a7=1` is `io_destroy` [S33], so a RARS-style program under QEMU prints nothing and exits 38 (-ENOSYS) [E: `li a7,4; ecall; neg a0,a0; li a7,93; ecall` under `qemu-riscv64-static -strace` printed `io_getevents(0,0,0,0,0,0) = -1 errno=38`; real Linux would return its own errno for those arguments, `unverified`]. RARS's "all registers besides the output are guaranteed not to change" [S10] is its documented rule; on Linux the result is in `a0` only, while syscall(2) lists `a0` and `a1` as return registers [S31], so keep no live data in `a1` (pitfall 6). Use them to single-step in a GUI, never as an oracle for Linux behaviour.

## 6. Encoders/decoders and a second opinion

| Tool | Does | Limits |
|---|---|---|
| `riscv64-linux-gnu-as -march=X -aln=/dev/stdout` | listing with encodings | with C enabled, compresses silently (pitfall 3) [E] |
| `objdump -d` / `-dr` / `-M no-aliases` / `-M numeric` | disassemble ELF | default mnemonics hide 16-bit vs 32-bit forms [S26]; the hex column shows 4 vs 8 digits and `-M no-aliases` prints `c.lwsp` [E: `objdump -d -M no-aliases` on `lw a2,8(sp)` built with `-march=rv64gc`]; only `numeric`, `no-aliases`, `priv-spec=` exist [E] |
| `objdump -D -b binary -m riscv:rv64` | decode raw words | "any instruction whose encoding matches one of the standard RV32/RV64GC extensions" [S26]; `vadd.vv` printed as `.insn` [E] |
| `readelf -A x.o` | arch string the assembler recorded (`Tag_RISCV_arch`) | [E] |
| `llvm-mc -triple=riscv64 -mattr=+v -show-encoding x.s` | assemble and print bytes | `--mattr=<a1,+a2,-a3,...>` [E: `llvm-mc --help`, 18.1.3] |
| `echo "0x.. 0x.." \| llvm-mc --disassemble -triple=riscv64 -mattr=+v` | decode hex bytes | "Parse a series of hex bytes, and print the result out as assembly syntax." [S48] |
| `llvm-objdump -d --mattr=+v x.o` | disassemble | "On the others, --mcpu or --mattr is needed to enable some instruction sets. Disabled instructions are displayed as <unknown>." [S49]; 18.1.3 printed `vadd.vv` without `--mattr` when `.riscv.attributes` was present, `<unknown>` after `objcopy --remove-section .riscv.attributes` [E] |
| rvcodec.js https://luplab.gitlab.io/rvcodecjs/ | web encode/decode; accepts asm or `0x38150113` | no Zb*/V; "semi-maintenance mode" [S15] |
| msyksphinz `riscv-isadoc` | instruction reference | sections end at RV32C/RV64C, no B or V; page © 2019 [S17]; check against the spec |
| `.insn r 0x33, 0, 0, a0, a1, a2` | emit arbitrary encodings; same as `add a0,a1,a2` | [S29][E] |

```console
$ llvm-mc -triple=riscv64 -mattr=+m,+a,+f,+d,+c,+v -show-encoding t1.s      # t1.s: li a0,0x80000000 / vadd.vv v1,v2,v3
	li	a0, 1                           # encoding: [0x05,0x45]
	slli	a0, a0, 31                      # encoding: [0x7e,0x05]
	vadd.vv	v1, v2, v3                      # encoding: [0xd7,0x80,0x21,0x02]
$ riscv64-linux-gnu-as -march=rv64gcv -o t1.o t1.s && riscv64-linux-gnu-objdump -d t1.o
   0:	0010051b          	addiw	a0,zero,1
   4:	057e                	slli	a0,a0,0x1f
   6:	022180d7          	vadd.vv	v1,v2,v3
```
Same semantics, different `li` expansion (GNU `addiw`+`slli`, LLVM `li`+`slli`) [E]: compare semantics, not text. GNU vs LLVM differences seen here [E]:

| Input | GNU as 2.42 | llvm-mc 18.1.3 |
|---|---|---|
| `sh1add a0,a1,a2`, no Zba | `unrecognized opcode ... extension `zba' required` | `instruction requires the following: 'Zba' (Address Generation Instructions)` |
| `csrr`/`fence.i` with `rv64i` | assembles | assembles; LLVM documents "Unconditionally allowing instructions from zifencei, zicsr, zicntr, and zihpm without gating them" [S47] |
| `addi a0,a0,2048` | `illegal operands` | `operand must be a symbol with %lo/%pcrel_lo/%tprel_lo modifier or an integer in the range [-2048, 2047]` |
| no `-march` / `-mattr` | `rv64i2p0_m2p0_a2p0_f2p0_d2p0_zmmul1p0` (no C, no Zba); configure-time default [S28] | base `I` only: `mul` and `c.nop` rejected |

LLVM targets the ratified spec ("LLVM aims to implement the most recent ratified version") but carries `experimental-` extensions with "no compatibility promised between versions" [S47].

## 7. Specs: where they live, how to find the ratified one

| Need | Location | Src |
|---|---|---|
| Ratified library (HTML+PDF, all specs) | https://docs.riscv.org/reference/home/index.html: "This site provides access to all ratified RISC-V specifications." | [S19] |
| Unprivileged / privileged ISA, current | `.../reference/isa/` redirects to latest, `v20260120` | [S20][S46] |
| PDFs (HTTP 200, application/pdf) | `https://docs.riscv.org/reference/isa/_attachments/riscv-unprivileged.pdf`, `.../riscv-privileged.pdf`, `.../reference/abi/_attachments/riscv-abi.pdf`, `.../reference/sbi/_attachments/riscv-sbi.pdf`, `.../reference/rva23/_attachments/rva23-profile.pdf` | [S19][E] |
| Landing page + stage definitions | https://riscv.org/specifications/ratified/ | [S18] |
| Ratified extension list, incl. ones not yet merged into volumes | https://riscv.atlassian.net/wiki/spaces/HOME/pages/16154732/Ratified+Extensions ("Ratified ISA Extensions") | [S21] |
| Draft builds | GitHub releases of `riscv/riscv-isa-manual`; HTML snapshot https://riscv.github.io/riscv-isa-manual/snapshot/spec/ | [S22] |
| Normative rules index | "Normative Rules" entry in the docs.riscv.org ISA nav | [S46] |
| Profiles, psABI, SBI | RVA23/RVB23 v1.0, psABI v1.0 (living source `riscv-non-isa/riscv-elf-psabi-doc`), SBI v3.0 | [S19][S25] |
| Asm syntax | `riscv-non-isa/riscv-asm-manual` | [S27] |
| `-march`/`-mabi` conventions | `riscv-non-isa/riscv-toolchain-conventions` | [S26] |

Is extension X ratified, and at what version?
1. Look X up in the Confluence table. Row present = ratified; "Extensions with hyperlinks reflect specifications that are completely ratified by RISC-V but have not yet been merged into the final specifications." No link = in the published volumes [S21].
2. For merged ones, the volume preface has a module list introduced by "all of which have been ratified:" [S24] (that the list carries versions is `unverified`: not in the quote).
3. Stage words: Draft/Stable/Frozen/Ratified (names `unverified`: not in the quotes); "Ratified extensions are never revised." [S18]
4. Cross-check what your tool implements: Spike/Sail READMEs list versions [S1][S4]; unratified ones sit behind flags (Sail `--enable-experimental-extensions` [S4]) or `experimental-` prefixes in LLVM [S47].
5. A GitHub-release PDF of the manual is a draft; "Official versions ... are available at the RISC-V International website" [S22].

## 8. Extension naming and versioning

Rules from the unprivileged manual's naming chapter [S23] and toolchain conventions [S26].

| Prefix | Meaning | Examples |
|---|---|---|
| single letter | standard one-letter ext | `m a f d q c b v` |
| `Z` + name | standard unprivileged; the letter after `Z` conventionally names the nearest one-letter category [S23] | `Zba Zbb Zbs Zicsr Zifencei Zicond Zfa` |
| `Su` | user-level (draft manual only [S62]) | |
| `Ss`, `Sv` | supervisor-level; `Sv` is virtual-memory | `Svnapot Svpbmt Sv39` (as listed in [S4]) |
| `Sh` | hypervisor-level | `Shcounterenw` (as listed in [S4]) |
| `Sm` | machine-level | `Smepmp` (draft manual [S68]) |
| `X` | non-standard (vendor) | `Xhwacha` (draft manual [S62]) |

- Ratified text (v20260120) vs draft (`main`): the ratified chapter orders extensions by its Table 1 ("RV32IMACV is legal, whereas RV32IMAVC is not") and defaults the version to "the version present at that time" numbering started, e.g. `RV32I` = `RV32I2` [S23]. The draft adds a canonical list (base, one-letter `MAFDQCBVPH`, Z, Su, Ss, Sv, Sh, Sm, X) and default versions (2 for `i e m a f d q c zicntr zicsr zifencei zihintpause zihpm`, else 1) [S62].
- Case and order: the manual says names are case insensitive [S23]; toolchain conventions say tools are case sensitive, accept non-canonical order, first letter `i`, `e` or `g`; multi-letter names are `_`-separated [S26][S23]. GNU as 2.42 [E]: accepted `rv64gvc`, `rv64gc_zbb_zba`; rejected `RV64GC` (`ISA string cannot contain uppercase letters`) and `rv64vcg` (`first ISA extension must be `e', `i' or `g'`).
- Version suffix `<major>p<minor>`; `p0` may be omitted; `rv32i2p2` is I version 2.2; `rv32i2_p2` is I 2.0 plus P 2.0 [S23].
- `G` = `IMAFDZicsr_Zifencei` [S23]; toolchains: `IMAFD_Zicsr_Zifencei` for spec 20190608 or later, `IMAFD` for 2.2 or earlier [S26]. GNU as 2.42: `-march=rv64g` and `-march=rv64g_zicsr_zifencei` both record `rv64i2p0_m2p0_a2p0_f2p0_d2p0_zmmul1p0` (no `zicsr`/`zifencei`); `-march=rv64gcv_zba` records `v1p0` plus implied `zve*`/`zvl*` [E]. Spell `_zicsr_zifencei` out anyway (pitfall 2).
- `rv32i_zicsrzifence` is read as one extension named `zicsrzifence` [S26]; GNU as 2.42 agrees: `rv64gc_zicsrzifencei: unknown prefixed ISA extension `zicsrzifencei'` [E].
- Profile names in `-march`: current GNU docs accept profile names in `-march` (`-march=ISA|Profiles|Profiles_ISA`) [S28]; toolchain conventions define `-march=rva22u64` = `rv64gcb_zic64b_zicbom_...` [S26]. GNU as 2.42 rejects both (`rva22u64: ISA string must begin with rv32 or rv64`, `RVA22U64: ISA string cannot contain uppercase letters`) [E]. Web docs describe the newest binutils, not the installed one: spell out the ISA string.
- Ratified vs draft vs vendor: ratified = Confluence list and volume prefaces (section 7); draft = GitHub drafts, LLVM `experimental-*`, Sail's experimental flag; vendor = `X`. What an object was built for: `readelf -A x.o` [S27][S28].

## 9. Reading list

| Resource | Use |
|---|---|
| RISC-V ISA manual, docs.riscv.org | normative; section 7 |
| RISC-V Assembly Programmer's Manual, https://github.com/riscv-non-isa/riscv-asm-manual | pseudo-instruction expansions, directives, relocation functions [S27] |
| GNU as RISC-V chapter, https://sourceware.org/binutils/docs/as/RISC_002dV_002dDependent.html (sub-pages Options/Directives) | `-march`, `.option`, `.insn`, `.attribute` [S28][S29] |
| psABI `riscv-cc.adoc` | calling convention, register roles [S25] |
| "The RISC-V Reader" (Patterson, Waterman), http://www.riscvbook.com/ (`https://` fails to connect) | book with a reference card and instruction glossary; the page also hosts the "RISC-V Green Card" (2018 file: predates the V and B ratification [S21]) [S50] |
| "RISC-V Assembly Language Programming" (J. Winans), https://github.com/johnwinans/rvalp | free book; RV32-first, no `rv64` directory [S51][S59][S60] |
| RISC-V Reference Card (J. Zhu), https://github.com/jameslzhu/riscv-card | "An unofficial reference sheet"; RV32I-based, not actively developed [S52]; no RISC-V International card found (`org:riscv card` search: zero repos) [E] |
| Daniel Mangum, "RISC-V Bytes", https://danielmangum.com/categories/risc-v-bytes/ | tutorial blog [S54]; not normative |
| riscv-gnu-toolchain, https://github.com/riscv-collab/riscv-gnu-toolchain | build gcc/binutils/newlib [S55] |
| riscv-unified-db, https://riscv.github.io/riscv-unified-db/ | structured spec data (ACT4 consumes it) [S7][S56] |

## 10. Pitfalls checklist for hand-written RV64 asm

One row per pitfall; the owner file holds the detail and proof. Keys: isa = `isa-rv64.md`, abi = `abi-calling-convention.md`, asm = `assembler-gas-llvm.md`, linux = `linux-userspace.md`, vec = `vector-and-performance.md`.

| # | Pitfall | Fix | Evidence | Detail |
|---|---|---|---|---|
| 1 | `as` default arch is `rv64imafd`+`zmmul`: no C, no Zba, no V; configure-time (`--with-arch`), differs between builds | always pass `-march=...` (underscore-separated) | [E] readelf -A; [S28][S26] | asm "`-march`, `-mabi`, CLI" |
| 2 | Zicsr/Zifencei are not gated by GNU as 2.42 (default ISA spec) or LLVM: `csrr`, `fence.i` assemble under `rv64i`; `-march=rv64g` does not record them | still list `_zicsr_zifencei` (`G` includes them [S23]; LLVM documents that it does not gate them [S47]) | [E][S47][S23][S26] | asm "GNU as vs LLVM integrated assembler" |
| 3 | With C enabled GNU as silently compresses (`lw a2,8(sp)` became 2 bytes); default `objdump` mnemonics have no `c.` (`-M no-aliases` shows it) | `.option push` / `norvc` / `pop` for size-sensitive regions | [E][S29][S26] | isa "C extension" |
| 4 | `objdump -D -b binary` cannot decode V/Zb* (`.insn`) | `llvm-mc --disassemble -mattr=+v` or an ELF built with the right `-march` | [E][S26][S48] | section 6 |
| 5 | `.align n` is log2 bytes on RISC-V (`.align 3` = 8) | `.p2align` / `.balign 8` | [S27][S29][E] | asm "Directives" |
| 6 | Linux syscall: number `a7`, args `a0..a5`, result in `a0` only; the kernel restores `a1-a7`, but syscall(2) also lists `a1` as a second return register, so keep no live data in `a1` across a call you have not checked; x86-64 and teaching-sim numbers are wrong (write 64, exit 93, exit_group 94, openat 56, no `open`) | follow the table; RARS's "registers do not change" rule does not carry over | [S31][S33][S10]; kernel restore of `a1-a7`: linux file, "Syscall ABI" | linux "Syscall ABI", "Syscall numbers" |
| 7 | Errors are negative errno in `a0` (no flag register): glibc "Linux indicates errors by setting a0 to a value between -1 and -4095" [S63]; `write(99,..)` gave -9, unknown number -38 | test `a0` in -4095..-1 right after `ecall` | [S63][S31][E] | linux "Syscall ABI" |
| 8 | Exit status is `status & 0xFF`: `exit(300)` is 44 | keep codes below 256 | [S32][E] | linux "Runnable programs" |
| 9 | `_start` is not a function: `ret` from it segfaulted (status 139) | end with `exit`/`exit_group`; argc is at `0(sp)` | [E] | linux "Process entry state and initial stack" |
| 10 | `sp` must be 16-byte aligned at procedure entry and stay so; it was 16-aligned at `_start` | adjust `sp` in multiples of 16 | [S25][E] | abi "Stack, frames, frame pointer, red zone" |
| 11 | Register contracts: procedures "should not modify" `gp`, `tp`; `ra a0-a7 t0-t6` are not preserved across calls; glibc's inline syscall wrapper (`scall`, the old name of `ecall` [S63]; GNU as 2.42 encodes both as `00000073` [E]) declares only `a0` as output and `memory` (plus vector state) as clobbered, i.e. assumes other GPRs survive [S63] | across a procedure call keep live values in `s0-s11`; across a bare `ecall` the result is `a0` only (pitfall 6) | [S25][S31][S63] | abi "Registers and who saves what" |
| 12 | `gp` setup is destroyed by linker relaxation (`la gp,__global_pointer$` becomes `mv gp,gp`) | wrap it in `.option push` / `norelax` / `pop` | [S29][E] | abi "Linker relaxation and gp" |
| 13 | `lui` sign-extends: `lui a0,0x80000` is `0xFFFFFFFF80000000`; `li a0,0x80000000` needs `addiw`/`li`+`slli` | use `li`; check sign with `bgez` | [S36][E] | isa "RV64I" |
| 14 | `*W` ops and `lw` sign-extend; `lwu` zero-extends; `addw` ignores upper input bits | `sext.w`/`addiw rd,rs,0` to normalise; psABI keeps 32-bit values sign-extended | [S36][S25][E] | isa "RV64I"; abi "Integer calling convention" |
| 15 | I/S immediates are -2048..2047; `addi a0,a0,2048` is `illegal operands` | `li`, or `lui`+`addi` with `%hi/%lo` | [S27][E] | isa "Formats and immediates" |
| 16 | `sll`/`slli` use 6 shift bits; `sllw` uses `rs2[4:0]` (`sllw` by 32 = shift 0) | W form only for 32-bit math | [S36][E] | isa "RV64I" |
| 17 | Divide by zero does not trap: quotient all ones, remainder = dividend; signed overflow (most-negative / -1): quotient = dividend, remainder 0 | branch on zero divisor yourself | [S38][E] | isa "M extension (and Zmmul)" |
| 18 | Writes to `x0` are discarded, reads give 0 | do not use `x0` as scratch | [S37][E] | isa "Programmer's model" |
| 19 | `li` of a 64-bit constant takes up to 8 instructions (`0x123456789abcdef0`: lui, addiw, 3x slli, 3x addi); 8 is the worst case for GNU as 2.42's `load_const` (max 8 over 60000 constants: powers of two +-0x801, 12-bit-boundary patterns, random) | `ld` from a `.dword` pool if size matters | [E] | asm "`li` expansions" |
| 20 | Pseudos use hidden scratch: `call` uses `ra`, `tail` uses `t1` (`t2` with Zicfilp), `lw rd,sym` uses `rd`, `sw rs,sym,rt` clobbers `rt`; `call t0,sym` still uses `t1` as the `auipc` temp; the manual's `tail sym, rt` is rejected by GNU as 2.42 (`illegal operands`) and llvm-mc 18 | `jump sym, t0` to choose the scratch; no live `t1` across `tail`/`call` | [S27][E] | asm "Pseudo-instruction table" |
| 21 | Conditional branch ±4 KiB, `jal` ±1 MiB; GNU as inverts an unreachable conditional branch + `jal`, but beyond 1 MiB `ld` fails: `relocation truncated to fit: R_RISCV_JAL` (`--section-start=.far=0x200000` fails, `0x100000` links [E]) | `jump sym, rt` or `call sym` (auipc+jalr) | [S37][S27][E] | asm "Addresses, PIC, calls" |
| 22 | Misaligned loads/stores "may either complete execution successfully or raise an exception"; Linux supports scalar ones but "they may perform poorly"; QEMU-user returned right data | align naturally; do not trust the simulator | [S37][S35][E] | isa "RV64I" |
| 23 | LR/SC loops must be "constrained": at most 16 sequential instructions, only base-I between LR and SC (no loads, stores, backward jumps, taken backward branches, JALR, FENCE, SYSTEM; so no M or F/D); retry code after a failed SC may branch back; unconstrained loops may never succeed. "base" and the retry rule are quoted from the draft [S69]; the ratified quote is cut before them [S39] | keep the loop tight or use AMOs | [S39][S69] | isa "A extension (Zaamo + Zalrsc)" |
| 24 | Writing code then executing it needs `fence.i` (Zifencei is "the only standard mechanism" [S40]). Linux userspace must not emit `fence.i` by default ("the default Linux ABI prohibits the use of fence.i in userspace applications" [S66]) | Linux: `__riscv_flush_icache(3)` / `riscv_flush_icache` (syscall 259 [S67]), flushes "on all threads in the current process" by default [S65]; `fence.i` only after the `PR_RISCV_SET_ICACHE_FLUSH_CTX` prctl [S66]. Bare metal: `fence.i` after the stores | [S40][S65][S66][S67] | isa "Zicsr and Zifencei" |
| 25 | A sequentially consistent simulator hides RVWMO bugs ("Spike is sequentially consistent") | use `fence`/`aq`/`rl` per the memory model; sim passes are not proof | [S1] | isa "A extension (Zaamo + Zalrsc)" |
| 26 | QEMU `-cpu rv64` lacks V (SIGILL); linux-user default is `max`; qemu-user emulates Linux syscalls, not a platform | run with `-cpu max` (the checker does) | [S44][S43][E] | linux "qemu-user" |
| 27 | Vector state is unspecified across syscalls: "vector registers are clobbered by system calls" [S34]; V spec appendix ("Not authoritative - Placeholder Only"): "Executing a system call causes all caller-saved vector registers (v0-v31, vl, vtype) and vstart to become unspecified" [S42]; glibc's wrapper clobbers v0-v31, vl, vtype, vxrm, vxsat [S63] | re-run `vsetvli` and reload vectors after any `ecall` | [S34][S42][S63] | vec "Calls and state across calls" |
| 28 | `vtype.vill` reset is only a recommendation; QEMU-user ran `vadd.vv` before any `vsetvli` without trapping | always `vsetvli` first; with `vill` set a vector op "will raise an illegal-instruction exception" | [S41][E] | vec "qemu-user is not hardware" |
| 29 | Teaching-sim ecall numbers (RARS/Ripes `a7=4`, Venus `a0=4`) are wrong on Linux and fail silently | section 5 | [S33][S10][S12][E] | section 5 |
| 30 | A passing ACT or riscv-tests run is not a certificate for your asm | treat as simulator/core validation only | [S7][S6] | section 3 |
| 31 | Draft manual != ratified manual (the naming chapter differs between `main` and v20260120); LLVM and Sail implement draft items | use the section 7 procedure before relying on an extension | [S22][S62][S23][S47][S4] | section 7 |
| 32 | Online tool docs track the newest release; installed binutils 2.42 rejects profile names in `-march` that GNU docs allow | test the flag on the installed tool; spell out the ISA string | [S28][E] | section 8 |

Self-check of the register-level pitfalls above; exits 0 only if every claim holds (exit code = index of the first failed check):

```asm
# check: run exit=0
.text
.globl _start
_start:
  lui t0, 0x80000              # 13: lui sign-extends
  li a0, 13
  bgez t0, done
  li t0, 0x80000000            # 13: li gives +2^31
  bltz t0, done
  li t0, 0x7fffffff            # 14: addiw wraps, addi does not
  addiw t1, t0, 1
  li a0, 14
  bgez t1, done
  addi t1, t0, 1
  bltz t1, done
  la t2, word                  # 14: lw sign-extends, lwu zero-extends
  lw t0, 0(t2)
  bgez t0, done
  lwu t0, 0(t2)
  bltz t0, done
  li t0, 1                     # 16: sll 6 bits, sllw 5 bits
  li t1, 32
  sll t2, t0, t1
  srli t2, t2, 32
  li a0, 16
  bne t2, t0, done
  sllw t2, t0, t1
  bne t2, t0, done
  li t0, 5                     # 17: divide by zero
  li t1, 0
  div t2, t0, t1
  li a0, 17
  li t3, -1
  bne t2, t3, done
  rem t2, t0, t1
  bne t2, t0, done
  li t0, -1                    # 17: signed overflow, -2^63 / -1: quotient = dividend, remainder 0
  slli t0, t0, 63
  li t1, -1
  div t2, t0, t1
  bne t2, t0, done
  rem t2, t0, t1
  bnez t2, done
  addi zero, zero, 5           # 18: x0 stays 0
  li a0, 18
  bnez zero, done
  la t0, aligned               # 5: .align 3 gives 8-byte alignment
  andi t0, t0, 7
  li a0, 5
  bnez t0, done
  li t0, 0x1ffffffff           # 14: sext.w keeps the low 32 bits sign-extended
  sext.w t1, t0
  li a0, 14
  li t3, -1
  bne t1, t3, done
  li a0, 0
done:
  li a7, 93
  ecall
.data
word: .word 0xffffffff
.byte 1
.align 3
aligned: .dword 0
```
