#!/usr/bin/env python3
"""Assemble or compile (and optionally run) every ```asm and ```c block in the given markdown files.

First line of each block is a directive comment (`#` in asm blocks, `//` in c blocks):
  # check: assemble [march=rv64gc]          asm: must assemble with GNU as
  // check: compile [march=...] [cflags="..."]
                                             c: must compile with riscv64-linux-gnu-gcc -c
  # check: run exit=N [stdout="text\\n"] [march=...] [cpu=max]
                                             asm: assemble, link (_start, no libc), run under qemu-user
                                             c:   compile and link with -static (cflags="..." adds options), run
                                             a guest killed by signal S counts as exit=128+S (SIGSEGV = 139)
  # check: system exit=N [stdout="..."] [march=...]
                                             asm, bare metal: assemble, link at 0x80000000 (entry _start), run as
                                             `qemu-system-riscv64 -machine virt -bios none -kernel`; the program ends
                                             by writing to the sifive_test device at 0x100000 (0x5555 = exit 0,
                                             (N << 16) | 0x3333 = exit N); stdout is the UART at 0x10000000.
                                             Reported as SKIP when qemu-system-riscv64 is not installed.
  # check: none <reason>                     skipped, reason required
A block with no directive is a failure: unverified code does not belong in the skill.
Needs riscv64-linux-gnu-as/ld and qemu-riscv64-static (or qemu-riscv64) on PATH. c blocks also need
riscv64-linux-gnu-gcc; without it they are reported as SKIP, not as failures.
Default -march: rv64gcv_zba_zbb_zbs for asm blocks, the compiler's own default (rv64gc) for c blocks.
Exit status = number of failing blocks (at most 125); 127 = a tool is missing.
"""
import json, re, shlex, shutil, subprocess, sys, tempfile, pathlib

DEFAULT_MARCH = "rv64gcv_zba_zbb_zbs"
QEMU = shutil.which("qemu-riscv64-static") or shutil.which("qemu-riscv64")
GCC = shutil.which("riscv64-linux-gnu-gcc")
QSYS = shutil.which("qemu-system-riscv64")
BLOCK = re.compile(r"^```(asm|c)(?![A-Za-z0-9_+])[^\n]*\n(.*?)^```", re.S | re.M)
STR = r'"(?:[^"\\]|\\.)*"'


def run(cmd, **kw):
    return subprocess.run([str(c) for c in cmd], capture_output=True, text=True, **kw)


def build_asm(mode, rest, code, tmp):
    march = (re.search(r"march=(\S+)", rest) or [None, DEFAULT_MARCH])[1]
    src, obj, exe = tmp / "x.s", tmp / "x.o", tmp / "x"
    src.write_text(code + "\n")
    r = run(["riscv64-linux-gnu-as", f"-march={march}", "-o", obj, src])
    if r.returncode:
        return None, ("FAIL", "as: " + r.stderr.strip())
    if mode == "assemble":
        return None, ("PASS", "assembles")
    if mode not in ("run", "system"):
        return None, ("FAIL", f"unknown mode {mode} for an asm block")
    if mode == "system" and not QSYS:
        return None, ("SKIP", "qemu-system-riscv64 not on PATH (block assembles)")
    link = ["-Ttext=0x80000000", "-e", "_start"] if mode == "system" else []
    r = run(["riscv64-linux-gnu-ld", *link, "-o", exe, obj])
    if r.returncode:
        return None, ("FAIL", "ld: " + r.stderr.strip())
    return exe, None


def build_c(mode, rest, code, tmp):
    if not GCC:
        return None, ("SKIP", "riscv64-linux-gnu-gcc not on PATH")
    flags = []
    m = re.search(r"march=(\S+)", re.sub(r"cflags=" + STR, "", rest))
    if m:
        flags.append(f"-march={m.group(1)}")
    m = re.search(r"cflags=(" + STR + ")", rest)
    if m:
        flags += shlex.split(json.loads(m.group(1)))
    src, exe = tmp / "x.c", tmp / "x"
    src.write_text(code + "\n")
    if mode == "compile":
        r = run([GCC, "-O2", *flags, "-c", "-o", tmp / "x.o", src])
        return None, (("FAIL", "gcc: " + r.stderr.strip()[:400]) if r.returncode else ("PASS", "compiles"))
    if mode != "run":
        return None, ("FAIL", f"unknown mode {mode} for a c block")
    r = run([GCC, "-O2", *flags, "-static", "-o", exe, src])
    if r.returncode:
        return None, ("FAIL", "gcc: " + r.stderr.strip()[:400])
    return exe, None


def check(lang, code, tmp):
    first = code.split("\n", 1)[0]
    lead = r"\s*#" if lang == "asm" else r"\s*//"
    m = re.match(lead + r"\s*check:\s*(\w+)(.*)", first)
    if not m:
        want = "# check:" if lang == "asm" else "// check:"
        return "FAIL", f"no '{want}' directive on first line"
    mode, rest = m.group(1), m.group(2)
    if mode == "none":
        return ("SKIP", rest.strip()) if rest.strip() else ("FAIL", "check: none needs a reason")
    exe, verdict = (build_asm if lang == "asm" else build_c)(mode, rest, code, tmp)
    if verdict:
        return verdict
    plain = re.sub(r"\w+=" + STR, "", rest)          # options outside quoted values
    cpu = (re.search(r"cpu=(\S+)", plain) or [None, "max"])[1]
    if mode == "system":
        cmd = [QSYS, "-machine", "virt", "-bios", "none", "-display", "none", "-monitor", "none",
               "-serial", "stdio", "-kernel", exe]
    else:
        cmd = [QEMU, "-cpu", cpu, exe]
    try:
        r = run(cmd, timeout=10, stdin=subprocess.DEVNULL)
    except subprocess.TimeoutExpired:
        return "FAIL", "timeout after 10s"
    want_exit = int((re.search(r"exit=(\d+)", plain) or [None, "0"])[1])
    # qemu-user re-raises a fatal guest signal on itself, which subprocess reports as -signal;
    # normalise to the shell convention (128+signal) so a crash example can be written as exit=139.
    got_exit = 128 - r.returncode if r.returncode < 0 else r.returncode
    if got_exit != want_exit:
        return "FAIL", f"exit {got_exit}, want {want_exit}; stderr: {r.stderr.strip()[:200]}"
    so = re.search(r"stdout=(" + STR + ")", rest)
    if so and r.stdout != json.loads(so.group(1)):
        return "FAIL", f"stdout {r.stdout!r}, want {json.loads(so.group(1))!r}"
    return "PASS", f"exit={got_exit}"


def main(paths):
    missing = [t for t in ("riscv64-linux-gnu-as", "riscv64-linux-gnu-ld") if not shutil.which(t)]
    if not QEMU:
        missing.append("qemu-riscv64-static|qemu-riscv64")
    if missing:
        print("check_examples: not on PATH: " + " ".join(missing), file=sys.stderr)
        print("check_examples: install: sudo apt install binutils-riscv64-linux-gnu qemu-user-static"
              " (no sudo, or not on Linux: see SKILL.md section 2)", file=sys.stderr)
        return 127
    fails = 0
    for p in paths:
        text = pathlib.Path(p).read_text()
        for m in BLOCK.finditer(text):
            line = text.count("\n", 0, m.start()) + 1
            with tempfile.TemporaryDirectory() as d:
                status, msg = check(m.group(1), m.group(2).rstrip("\n"), pathlib.Path(d))
            fails += status == "FAIL"
            print(f"{status} {p}:{line} {msg}")
    print(f"{fails} failing")
    return fails


if __name__ == "__main__":
    rc = main(sys.argv[1:])
    sys.exit(rc if rc == 127 else min(rc, 125))
