<div align="center">

# 🧩 assembly-riscv

**An agent skill that refuses to guess.**<br>
RISC-V assembly help where every line is assembled, run and debugged before your agent shows it to you.

[![License: MIT](https://img.shields.io/badge/license-MIT-2ea44f)](LICENSE)
[![Agent Skills](https://img.shields.io/badge/format-Agent%20Skills-8a2be2)](https://agentskills.io)
![RISC-V RV64](https://img.shields.io/badge/RISC--V-RV64%20%C2%B7%20Linux-f4a100)
![Examples](https://img.shields.io/badge/checked%20examples-104%20%2F%20104-2ea44f)
![Audited](https://img.shields.io/badge/independent%20audit-24%20errors%20fixed-1f6feb)
![Tested on](https://img.shields.io/badge/tested%20on-Ubuntu%2024.04%20%C2%B7%2026.04-e95420)

[Install](#-install) · [Toolchain](#-toolchain) · [What is inside](#-what-is-inside) · [Coming from Z80 or x86?](#-coming-from-z80-or-x86) · [Demos](#-demos) · [Check it yourself](#-check-it-yourself) · [Limits](#-known-limits)

</div>

---

## 🤔 Why this exists

Assembly fails quietly. A wrong guess still assembles, still links, still runs, and then returns the wrong number.

So this skill has one rule: **nothing is stated from memory.**

```mermaid
flowchart LR
    A([Your question]) --> B[Look it up<br>in the references]
    B --> C[Write a small<br>self-checking program]
    C --> D[Assemble]
    D --> E[Disassemble<br>and read it]
    E --> F[Run under QEMU]
    F -->|wrong result| G[Debug with gdb]
    G --> C
    F -->|correct| H([Answer<br>with evidence])
```

Every fact in `references/` carries one of three markers:

| Marker | Meaning |
|:---:|---|
| `[Sn]` | 📖 Sourced. A URL and a word-for-word quote sit in `sources/`. |
| `[E]` | 🔬 Measured. The command or the example next to it is the proof. |
| `unverified` | ⚠️ Neither. The agent must check it or keep the label. |

## ✨ What your agent can do with it

- ✍️ **Write** RV64 assembly: functions, whole programs, raw Linux syscalls
- 🔍 **Read** `objdump`, `gdb` and compiler output, and spot compiler idioms
- 🐛 **Debug** a crash at one instruction (`SIGILL`, `SIGSEGV`, `SIGBUS`)
- 🤝 **Mix with C**: inline asm, `naked` functions, RVV intrinsics
- 🚀 **Vectorise** a loop with RVV 1.0 and test it at several vector lengths
- 🔗 **Explain** linker errors such as `relocation truncated to fit`
- 🧱 **Review** bare-metal code: CSRs, traps, paging, SBI, booting QEMU `virt`

<details>
<summary><b>👀 Show me one trap it knows about</b></summary>

<br>

This program reads one byte and exits with it. It looks correct.

```asm
        .globl _start
_start: lbu  a0, var          # load the byte
        li   a7, 93           # exit(a0)
        ecall
        .data
pad:    .skip 16
var:    .byte 21
```

It crashes with `SIGSEGV`. The linker quietly rewrites the load to use the `gp` register, and nothing ever set `gp` in a program without libc.

```diff
+        .option norelax       # nothing loaded gp: keep data accesses off it
         .globl _start
 _start: lbu  a0, var
```

The skill carries 25 facts like this one in its main table, each with its source or its proof.

</details>

## 🧓 Coming from Z80 or x86?

`references/from-other-isas.md` maps the habits you already have to RISC-V. Every claim is run on **all three sides**: the Z80 version in a simulator, the x86-64 version natively, the RISC-V version under QEMU.

| Habit you have | RISC-V |
|---|---|
| `ADD`/`ADC` chain | `add`, then `sltu` for the carry |
| `CP` + `JR cc`, `cmp` + `jcc` | one fused `beq` / `blt` / `bltu` |
| `DJNZ`, `loop` | `addi` + `bnez`, with a zero guard |
| `LDIR`, `rep movsb` | an explicit loop, or RVV |
| `CALL` / `PUSH` / `POP` | link register `ra`, no push or pop |
| `div` faults on zero | no trap, quotient is all ones |
| `RLA`, `rcl` | no carry bit: Zbb rotates or shift pairs |
| patching code in place | `riscv_flush_icache` on Linux |

One result from that file: the `LDIR` and `rep movsb` fill trick (destination = source + 1) gives 9 on Z80 and x86. The same overlap with an RVV copy gives 0.

## 🎬 Demos

`demos/` holds four prompts with the unedited answers of an agent (Claude Sonnet) using this skill, run on 2026-12-02. The corrected files were then tested again with stress tests the agent never saw.

| Demo | The prompt, in short | What the agent found |
|---|---|---|
| `abi-review` | "Our test passes. Review before we ship." | 4 ABI bugs the test cannot see |
| `rvv-review` | "Passes in QEMU. Will run on real boards." | vector state lost at a syscall, wrong mask policy, fixed vector length |
| `rdcycle` | "I will time my loop with `rdcycle`." | traps on stock Linux, and QEMU's number is host time |
| `selfmod` | "My self-patching code exits 1." | needs an instruction-cache flush, and `fence.i` is not the Linux way |

## 📦 Install

With the [skills CLI](https://github.com/vercel-labs/skills):

```sh
npx skills add batrinu/assembly-riscv
```

Or clone it by hand. The folder must be named `assembly-riscv`.

| Agent | Clone into |
|---|---|
| 🟠 Claude Code | `~/.claude/skills/assembly-riscv` |
| 🟢 OpenAI Codex, ChatGPT desktop | `~/.agents/skills/assembly-riscv` |
| ⚪ Any other agent | Its skills folder. No skills support? Tell it to read `SKILL.md` first. |

```sh
git clone https://github.com/batrinu/assembly-riscv ~/.claude/skills/assembly-riscv
```

> [!IMPORTANT]
> The agent needs a shell. This skill works by assembling and running code, not by reading alone.

## 🛠 Toolchain

The skill needs GNU binutils for RISC-V, QEMU user mode and `gdb-multiarch`. The RISC-V gcc is optional.

<details open>
<summary><b>🐧 Ubuntu 24.04 or Linux Mint 22</b></summary>

<br>

```sh
sudo apt install binutils-riscv64-linux-gnu qemu-user-static gdb-multiarch gcc-riscv64-linux-gnu
```

No sudo? `SKILL.md` describes a route with `apt-get download` and `dpkg -x`.

On other releases the package names differ. On Ubuntu 26.04 the emulator is in `qemu-user`. Find the names with `apt-cache search riscv64-linux-gnu`.

</details>

<details>
<summary><b>🍏 macOS, 🪟 Windows, other Linux</b></summary>

<br>

QEMU user mode only runs on Linux and BSD hosts, so the toolchain runs in a container.

1. Install and start a container runtime: Docker Desktop, OrbStack or colima on macOS; Docker or Podman elsewhere.
2. That is all. The agent calls `scripts/rv-docker.sh`, which builds the bundled `Dockerfile` on first use (about 1.3 GB) and runs every tool inside it.

Try it yourself from the skill folder:

```sh
scripts/rv-docker.sh build
scripts/rv-docker.sh check_examples.py SKILL.md references/*.md     # last line: 0 failing
```

The default image is about 1.3 GB. `RV_EXTRAS=1 scripts/rv-docker.sh build` also installs the full-system emulator and the Z80 tools (about 2 GB). Without them the bare-metal and Z80 blocks show `SKIP`.

> [!WARNING]
> The container route was tested on an x86-64 Linux host only. **It has not been run on a Mac yet.** If it fails for you, please [open an issue](https://github.com/batrinu/assembly-riscv/issues) with the output.

Notes for macOS, from documentation and not from a run:

- Keep the skill folder and your project under your home folder. Docker Desktop shares `/Users` (and `/Volumes`, `/private`, `/tmp`, `/var/folders`) by default. Other paths give `Mounts denied`.
- Apple Silicon: the image is built for arm64. Ubuntu publishes arm64 builds of the RISC-V cross packages, so nothing is emulated except the RISC-V program itself.
- colima: older releases mount the home folder read-only. If you see `Read-only file system`, make it writable in colima's mount settings.
- The wrapper needs the `docker` or `podman` command. Apple's own `container` tool is not supported.

</details>

## 🗂 What is inside

```text
assembly-riscv/
├── SKILL.md              the workflow, the playbooks, which reference to read when
├── references/           10 lookup files (the facts)
├── sources/              the URL and quote behind every [Sn] marker
├── scripts/
│   ├── rv-run.sh         assemble + link + run one .s or .S file, optional gdb
│   ├── check_examples.py assemble/compile and run every asm and c block
│   ├── check_foreign.py  run the Z80 and x86-64 blocks of the veteran guide
│   └── rv-docker.sh      the same toolchain in a container
├── demos/                four real runs: prompt, answer, files
└── Dockerfile
```

| Reference | Covers |
|---|---|
| 🧮 `isa-rv64.md` | Instructions, immediates, `*w` ops, M/A/F/D/C, Zicond, Zba/Zbb/Zbs, atomics |
| 📞 `abi-calling-convention.md` | Argument passing, stack frames, relocations, `gp`, TLS, CFI |
| ⚙️ `assembler-gas-llvm.md` | Syntax, pseudo-instructions, `li`, `.option`, error messages |
| 🐧 `linux-userspace.md` | Syscalls, process start, `hwprobe`, glibc, toolchain packages |
| 🐛 `debugging-and-reading.md` | gdb with QEMU, tracing, compiler idioms, crash triage |
| 🚀 `vector-and-performance.md` | RVV 1.0, policies, reductions, profiles, what QEMU cannot tell you |
| 🧱 `privileged-and-bare-metal.md` | M/S/U modes, traps, PLIC, PMP, Sv39, SBI, booting |
| 🤝 `c-and-inline-asm.md` | Cross gcc, inline asm, `naked`, RVV intrinsics |
| 🧓 `from-other-isas.md` | Z80 and x86-64 habits mapped to RISC-V, all sides run |
| 🧰 `tools-and-resources.md` | Which tool answers what, Compiler Explorer, where the specs live |

## ✅ Check it yourself

Do not trust this README. Run the checkers:

```sh
python3 scripts/check_examples.py SKILL.md references/*.md
python3 scripts/check_foreign.py references/*.md
```

Each should end with `0 failing`. A block whose tool is missing shows `SKIP` with the reason.

| | Ubuntu 24.04 (reference) | Ubuntu 26.04 |
|---|:---:|:---:|
| binutils | 2.42 | 2.46 |
| QEMU user / system | 8.2.2 | 10.2.1 |
| gdb-multiarch | 15.1 | 17.1 |
| riscv64-linux-gnu-gcc | 13.3.0 | 15.2.0 |
| RISC-V blocks (`asm`, `c`) | ✅ 82 of 82 | ✅ 82 of 82 |
| of these, bare metal on `virt` | ✅ 8 of 8 | ✅ 8 of 8 |
| x86-64 blocks | ✅ 12 of 12 | ✅ 12 of 12 |
| Z80 blocks | ✅ 10 of 10 | ⏭ skipped (the newer uCsim does not finish the batch script) |

> [!NOTE]
> The measured `[E]` facts come from the 24.04 column. On 26.04 only the examples were re-run, not every measured claim in the text.

<details>
<summary><b>🕵️ How it was audited</b></summary>

<br>

On 2026-12-02 nine independent reviewers (AI agents that had not written the text) each took one reference file. Their brief: find what is wrong or stronger than its evidence, and prove every finding with a command or a source.

- More than 550 claims tested.
- **24 confirmed errors**, all fixed. Each fix was proven again before it went in.
- About 95 claims that said more than their evidence: proven now, narrowed, or labelled `unverified`.
- The privileged examples had only been assembled. All of them now run on `qemu-system-riscv64`.

Examples of what the audit caught: a linker error text that `ld` never prints in that form, a wrong statement about how `uint8_t` arguments are widened, and an inline-asm example that claimed a `&` modifier was needed when it was not.

Two tests on newer tools also found version differences: QEMU 10 reports more `hwprobe` bits and a different `stval` for a breakpoint than QEMU 8.

</details>

## 🚧 Known limits

- [x] RISC-V RV64 on Linux
- [x] Examples checked on two Ubuntu releases
- [x] Privileged code executed on QEMU `virt` (M, S and U mode, PLIC, Sv39)
- [ ] Other CPUs. Z80 and x86-64 appear only as the starting point of the veteran guide.
- [ ] A run on real RISC-V hardware. Everything was measured under QEMU.
- [ ] A run on macOS. See the warning above.

Three more honest notes:

- 📅 Quotes were taken from the specifications' main branches in December 2026. They can drift.
- 🌐 Some sources could not be fetched again during the audit (the reviewers' network was restricted). For those, only the stored quote was checked against the claim.
- 🧪 **Does it make an agent smarter? Not measurably, so far.** In 7 test tasks, including 4 where a test run does not show the bug, a current model (Claude Sonnet) solved all of them with this skill, with a competing skill, and with no skill. The measured difference was behaviour: with this skill the agent ran its code in every task and labelled what it could not verify. Without a skill it ran the code in 5 of the 7 tasks, and with the competing skill in 4 of 7.

## 🤝 Contributing

Found a wrong fact or a failing example? [Open an issue](https://github.com/batrinu/assembly-riscv/issues). New facts need a source quote or a runnable proof, and new code blocks need a `# check:` line. That is the whole rule.

## 📄 License

[MIT](LICENSE). The short quotes in `sources/` come from the linked specifications, manuals and source files, and stay under the terms of their own projects.
