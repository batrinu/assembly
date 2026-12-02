# assembly-riscv

An agent skill for RISC-V assembly (RV64, Linux): writing it, reading disassembly and compiler output, debugging at instruction level, the C side (inline asm, intrinsics), vectorising with RVV, and bare-metal code. It follows the open [Agent Skills](https://agentskills.io) format (a folder with a `SKILL.md`), so it is not tied to one product.

Its rule: nothing is stated from memory. Every fact in `references/` carries a marker that resolves to a URL and a verbatim quote in `sources/`, or was proven by running the toolchain, or is labelled `unverified`. Every `asm` and `c` block is assembled or compiled, and run where it can be, by `scripts/check_examples.py`. `console` and `text` blocks are captured transcripts: the checker does not re-run them.

## Install

With the [skills CLI](https://github.com/vercel-labs/skills) (asks which agents to install for):

```sh
npx skills add batrinu/assembly-riscv
```

Or by hand. The folder must be named `assembly-riscv`, matching the `name` in `SKILL.md`:

| Agent | Clone into |
|---|---|
| Claude Code | `~/.claude/skills/assembly-riscv` (or a project's `.claude/skills/assembly-riscv`) |
| OpenAI Codex, ChatGPT desktop app | `~/.agents/skills/assembly-riscv` (or a repository's `.agents/skills/assembly-riscv`) |
| Any other agent | Wherever it loads Agent Skills from. If it has no skills support, tell it to read `SKILL.md` first and to open the files under `references/` as that file directs. |

```sh
git clone https://github.com/batrinu/assembly-riscv ~/.claude/skills/assembly-riscv
```

The agent needs a shell: the skill works by assembling and running code, not by reading alone.

## Toolchain

The skill expects GNU binutils for RISC-V, QEMU user mode and gdb-multiarch, and optionally the RISC-V gcc.

**Ubuntu 24.04 (noble) or Linux Mint 22:**

```sh
sudo apt install binutils-riscv64-linux-gnu qemu-user-static gdb-multiarch gcc-riscv64-linux-gnu
```

`SKILL.md` describes a route without sudo. Package names on other releases differ (on Ubuntu 26.04 the emulator is in `qemu-user`); find them with `apt-cache search riscv64-linux-gnu`.

**macOS, Windows, other Linux distributions:** QEMU user mode only runs on Linux and BSD hosts, so the toolchain runs in a container. Install and start a container runtime (Docker Desktop, OrbStack or colima on macOS; Docker or Podman elsewhere). Nothing else is needed: the agent calls `scripts/rv-docker.sh`, which builds the bundled `Dockerfile` on first use (about 1 GB) and runs every tool inside it. To try it yourself, from the skill folder:

```sh
scripts/rv-docker.sh build
scripts/rv-docker.sh check_examples.py SKILL.md references/*.md     # last line: 0 failing
```

The container route was tested on an x86-64 Linux host only. It has not been run on a Mac yet; if it fails there, please open an issue with the output. Notes for macOS, from documentation and not from a run:

- Keep the skill folder and your project under your home folder. Docker Desktop shares `/Users` (and `/Volumes`, `/private`, `/tmp`, `/var/folders`) by default; other paths give `Mounts denied`.
- Apple Silicon: the image is built for arm64. Ubuntu publishes arm64 builds of the RISC-V cross packages, so nothing is emulated except the RISC-V program itself.
- colima: older releases mount the home folder read-only. If you see `Read-only file system`, make it writable in colima's mount settings.
- The wrapper needs the `docker` or `podman` command. Apple's own `container` tool is not supported.

## Layout

| Path | What it is |
|---|---|
| `SKILL.md` | The workflow the agent follows, task playbooks, and which reference to read when |
| `references/` | Nine lookup files: ISA, ABI, assembler, Linux userspace, debugging, RVV and performance, privileged and bare-metal, C and inline asm, tools |
| `sources/` | For each reference, the URL and verbatim quote behind every `[Sn]` marker |
| `scripts/rv-run.sh` | Assemble, link and run one `.s` or `.S` file under QEMU, optionally waiting for gdb |
| `scripts/check_examples.py` | Assemble or compile, and run, every `asm` and `c` block in the markdown files |
| `scripts/rv-docker.sh`, `Dockerfile` | The same toolchain in a container, for hosts without the apt packages |

## Check the examples

```sh
python3 scripts/check_examples.py SKILL.md references/*.md
```

The last line should read `0 failing`. Without the RISC-V gcc the `c` blocks are reported as `SKIP`.

## Tested with

| | Ubuntu 24.04 (reference) | Ubuntu 26.04 |
|---|---|---|
| binutils | 2.42 | 2.46 |
| QEMU user mode | 8.2.2 | 10.2.1 |
| gdb-multiarch | 15.1 | 17.1 |
| riscv64-linux-gnu-gcc | 13.3.0 | 15.2.0 |
| Checker result | 70 blocks, 0 failing | 70 blocks, 0 failing |

The `[E]` (measured) facts in the references come from the 24.04 column. On 26.04 only the examples were re-run, not every measured claim in the prose.

## Known limits

- RISC-V RV64 only. It has no facts for x86, ARM or other architectures.
- Privileged and bare-metal examples are assembled but were never executed (no `qemu-system` was available when the skill was built).
- No run on real RISC-V hardware and none on macOS.
- Quotes were taken from the specifications' main branches in December 2026 and can drift.

## License

MIT, see `LICENSE`. The short quotes in `sources/` come from the linked specifications, manuals and source files, and stay under the terms of their own projects.
