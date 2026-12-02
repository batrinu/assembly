<div align="center">

# 🧩 assembly-riscv

**An agent skill that refuses to guess.**<br>
RISC-V assembly help where every line is assembled, run and debugged before your agent shows it to you.

[![License: MIT](https://img.shields.io/badge/license-MIT-2ea44f)](LICENSE)
[![Agent Skills](https://img.shields.io/badge/format-Agent%20Skills-8a2be2)](https://agentskills.io)
![RISC-V RV64](https://img.shields.io/badge/RISC--V-RV64%20%C2%B7%20Linux-f4a100)
![Examples](https://img.shields.io/badge/checked%20examples-70%20%2F%2070-2ea44f)
![Tested on](https://img.shields.io/badge/tested%20on-Ubuntu%2024.04%20%C2%B7%2026.04-e95420)

[Install](#-install) · [Toolchain](#-toolchain) · [What is inside](#-what-is-inside) · [Check it yourself](#-check-it-yourself) · [Limits](#-known-limits)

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

The skill carries 24 facts like this one in its main table, each with its source or its proof.

</details>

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
2. That is all. The agent calls `scripts/rv-docker.sh`, which builds the bundled `Dockerfile` on first use (about 1 GB) and runs every tool inside it.

Try it yourself from the skill folder:

```sh
scripts/rv-docker.sh build
scripts/rv-docker.sh check_examples.py SKILL.md references/*.md     # last line: 0 failing
```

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
├── references/           9 lookup files (the facts)
├── sources/              the URL and quote behind every [Sn] marker
├── scripts/
│   ├── rv-run.sh         assemble + link + run one .s or .S file, optional gdb
│   ├── check_examples.py assemble/compile and run every asm and c block
│   └── rv-docker.sh      the same toolchain in a container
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
| 🧰 `tools-and-resources.md` | Which tool answers what, Compiler Explorer, where the specs live |

## ✅ Check it yourself

Do not trust this README. Run the checker:

```sh
python3 scripts/check_examples.py SKILL.md references/*.md
```

The last line should read `0 failing`. Without the RISC-V gcc the `c` blocks show `SKIP`.

| | Ubuntu 24.04 (reference) | Ubuntu 26.04 |
|---|:---:|:---:|
| binutils | 2.42 | 2.46 |
| QEMU user mode | 8.2.2 | 10.2.1 |
| gdb-multiarch | 15.1 | 17.1 |
| riscv64-linux-gnu-gcc | 13.3.0 | 15.2.0 |
| **Checker result** | ✅ 70 blocks, 0 failing | ✅ 70 blocks, 0 failing |

> [!NOTE]
> The measured `[E]` facts come from the 24.04 column. On 26.04 only the examples were re-run, not every measured claim in the text.

## 🚧 Known limits

- [x] RISC-V RV64 on Linux
- [x] Examples checked on two Ubuntu releases
- [ ] Other CPUs. It has no facts for x86 or ARM.
- [ ] A run on real RISC-V hardware. Everything was measured under QEMU.
- [ ] A run on macOS. See the warning above.
- [ ] Executed privileged code. The bare-metal examples are assembled but were never run (no `qemu-system` when the skill was built).

Two more honest notes:

- 📅 Quotes were taken from the specifications' main branches in December 2026. They can drift.
- 🧪 In a small test of three tasks, a current model with a shell and the toolchain solved all three with and without this skill. The skill is built for the cases where a test run does not reveal the mistake. That benefit is not measured yet.

## 🤝 Contributing

Found a wrong fact or a failing example? [Open an issue](https://github.com/batrinu/assembly-riscv/issues). New facts need a source quote or a runnable proof, and new code blocks need a `# check:` line. That is the whole rule.

## 📄 License

[MIT](LICENSE). The short quotes in `sources/` come from the linked specifications, manuals and source files, and stay under the terms of their own projects.
