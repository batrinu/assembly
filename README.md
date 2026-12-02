# assembly

An agent skill for working with assembly language: writing it, reading disassembly, debugging at instruction level, vectorising, and bare-metal code. RISC-V RV64 on Linux is the architecture with bundled references. It follows the open [Agent Skills](https://agentskills.io) format (a folder with a `SKILL.md`), so it is not tied to one product.

Its rule: nothing is stated from memory. Every fact in `references/` carries a marker that resolves to a URL and a verbatim quote in `sources/`, or was proven by running the toolchain, or is labelled `unverified`. Every `asm` block is assembled, and run where it can be, by `scripts/check_examples.py`. `console` and `text` blocks are captured transcripts: the checker does not re-run them.

## Install

The folder must be named `assembly`, matching the `name` in `SKILL.md`.

| Agent | Clone into |
|---|---|
| Claude Code | `~/.claude/skills/assembly` (or a project's `.claude/skills/assembly`) |
| OpenAI Codex, ChatGPT desktop app | `~/.agents/skills/assembly` (or a repository's `.agents/skills/assembly`) |
| Any other agent | Wherever it loads Agent Skills from. If it has no skills support, tell it to read `SKILL.md` first and to open the files under `references/` as that file directs. |

```sh
git clone https://github.com/batrinu/assembly ~/.claude/skills/assembly
```

The agent needs a shell: the skill works by assembling and running code, not by reading alone.

## Toolchain

The skill expects GNU binutils for RISC-V, QEMU user mode and gdb-multiarch. On Ubuntu 24.04 (noble) or Linux Mint 22:

```sh
sudo apt install binutils-riscv64-linux-gnu qemu-user-static gdb-multiarch
```

`SKILL.md` describes a route without sudo. Package names on other releases are unverified; find them with `apt-cache search riscv64-linux-gnu`.

## Layout

| Path | What it is |
|---|---|
| `SKILL.md` | The workflow the agent follows, task playbooks, and which reference to read when |
| `references/` | Eight lookup files: ISA, ABI, assembler, Linux userspace, debugging, RVV and performance, privileged and bare-metal, tools |
| `sources/` | For each reference, the URL and verbatim quote behind every `[Sn]` marker |
| `scripts/rv-run.sh` | Assemble, link and run one `.s` or `.S` file under QEMU, optionally waiting for gdb |
| `scripts/check_examples.py` | Assemble and run every `asm` block in the markdown files |

## Check the examples

```sh
python3 scripts/check_examples.py SKILL.md references/*.md
```

The last line should read `0 failing`.

## Known limits

- RISC-V RV64 only. For other architectures the skill tells the agent to apply the same verify-with-the-toolchain workflow using that architecture's own manuals.
- Privileged and bare-metal examples are assembled but were never executed (no `qemu-system` was available when the skill was built).
- Verified against Binutils 2.42, QEMU 8.2.2 and GDB 15.1. Quotes were taken from the specifications' main branches in December 2026 and can drift.

## License

MIT, see `LICENSE`. The short quotes in `sources/` come from the linked specifications, manuals and source files, and stay under the terms of their own projects.
