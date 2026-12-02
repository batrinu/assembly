#!/usr/bin/env python3
"""Assemble (and optionally run) every ```asm block in the given markdown files.

First line of each block is a directive comment:
  # check: assemble [march=rv64gc]          must assemble with GNU as
  # check: run exit=N [stdout="text\\n"] [march=...] [cpu=max]
                                             assemble, link (_start, no libc), run under qemu-user
  # check: none <reason>                     skipped, reason required
A block with no directive is a failure: unverified code does not belong in the skill.
Needs riscv64-linux-gnu-as/ld and qemu-riscv64-static (or qemu-riscv64) on PATH.
Exit status = number of failing blocks.
"""
import json, re, shutil, subprocess, sys, tempfile, pathlib

DEFAULT_MARCH = "rv64gcv_zba_zbb_zbs"
QEMU = shutil.which("qemu-riscv64-static") or shutil.which("qemu-riscv64")
BLOCK = re.compile(r"^```asm[^\n]*\n(.*?)^```", re.S | re.M)


def check(code, tmp):
    first = code.split("\n", 1)[0]
    m = re.match(r"\s*#\s*check:\s*(\w+)(.*)", first)
    if not m:
        return "FAIL", "no '# check:' directive on first line"
    mode, rest = m.group(1), m.group(2)
    if mode == "none":
        return ("SKIP", rest.strip()) if rest.strip() else ("FAIL", "check: none needs a reason")
    march = (re.search(r"march=(\S+)", rest) or [None, DEFAULT_MARCH])[1]
    src, obj, exe = tmp / "x.s", tmp / "x.o", tmp / "x"
    src.write_text(code + "\n")
    r = subprocess.run(["riscv64-linux-gnu-as", f"-march={march}", "-o", obj, src], capture_output=True, text=True)
    if r.returncode:
        return "FAIL", "as: " + r.stderr.strip()
    if mode == "assemble":
        return "PASS", "assembles"
    if mode != "run":
        return "FAIL", f"unknown mode {mode}"
    r = subprocess.run(["riscv64-linux-gnu-ld", "-o", exe, obj], capture_output=True, text=True)
    if r.returncode:
        return "FAIL", "ld: " + r.stderr.strip()
    cpu = (re.search(r"cpu=(\S+)", rest) or [None, "max"])[1]
    try:
        r = subprocess.run([QEMU, "-cpu", cpu, exe], capture_output=True, text=True, timeout=10)
    except subprocess.TimeoutExpired:
        return "FAIL", "timeout after 10s"
    want_exit = int((re.search(r"exit=(\d+)", rest) or [None, "0"])[1])
    if r.returncode != want_exit:
        return "FAIL", f"exit {r.returncode}, want {want_exit}; stderr: {r.stderr.strip()[:200]}"
    so = re.search(r'stdout=("(?:[^"\\]|\\.)*")', rest)
    if so and r.stdout != json.loads(so.group(1)):
        return "FAIL", f"stdout {r.stdout!r}, want {json.loads(so.group(1))!r}"
    return "PASS", f"exit={r.returncode}"


def main(paths):
    fails = 0
    for p in paths:
        text = pathlib.Path(p).read_text()
        for m in BLOCK.finditer(text):
            line = text.count("\n", 0, m.start()) + 1
            with tempfile.TemporaryDirectory() as d:
                status, msg = check(m.group(1).rstrip("\n"), pathlib.Path(d))
            fails += status == "FAIL"
            print(f"{status} {p}:{line} {msg}")
    print(f"{fails} failing")
    return fails


if __name__ == "__main__":
    sys.exit(min(main(sys.argv[1:]), 255))
