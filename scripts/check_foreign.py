#!/usr/bin/env python3
"""Run every ```x86asm and ```z80 block in the given markdown files on this machine.

First line of each block is a directive comment:
  # check: run exit=N        x86asm: GNU as + ld (x86-64 Linux host), own _start, raw syscalls;
                             a process killed by signal S counts as exit=128+S (SIGFPE = 136)
  ; check: run a=N           z80: z80asm to a binary at address 0, loaded into the ucsim simulator
                             sz80 as Intel hex, run until HALT; N = decimal value of register A
  # check: none <reason>     (or `; check: none ...`) skipped, reason required
A block with no directive is a failure. A missing tool, or a host that is not x86-64 for the x86asm blocks,
gives SKIP with the reason.
Exit status = number of failing blocks (at most 125).
"""
import pathlib, platform, re, shutil, subprocess, sys, tempfile

BLOCK = re.compile(r"^```(x86asm|z80)(?![A-Za-z0-9_+])[^\n]*\n(.*?)^```", re.S | re.M)
SZ80 = shutil.which("sz80")      # uCsim 0.6.x (Ubuntu 24.04 sdcc-ucsim). uCsim 0.8 (`ucsim_z80`, Ubuntu 26.04)
                                 # does not finish this batch script, so with only that one the blocks are skipped.
TOOLS = {"x86asm": ("as", "ld"), "z80": ("z80asm",)}


def run(cmd, **kw):
    return subprocess.run([str(c) for c in cmd], capture_output=True, text=True, **kw)


def ihex(data):
    """Intel hex for `data` loaded at address 0 (what sz80 reads)."""
    def rec(addr, kind, chunk):
        r = [len(chunk), addr >> 8, addr & 255, kind, *chunk]
        return ":" + "".join(f"{x:02X}" for x in r) + f"{-sum(r) & 255:02X}"
    lines = [rec(i, 0, data[i:i + 16]) for i in range(0, len(data), 16)]
    return "\n".join(lines + [rec(0, 1, b"")]) + "\n"


def x86(rest, code, tmp):
    want = int((re.search(r"exit=(\d+)", rest) or [None, "0"])[1])
    src, obj, exe = tmp / "x.s", tmp / "x.o", tmp / "x"
    src.write_text(code + "\n")
    for cmd, tool in ((["as", "--64", "-o", obj, src], "as"), (["ld", "-o", exe, obj], "ld")):
        r = run(cmd)
        if r.returncode:
            return "FAIL", f"{tool}: " + r.stderr.strip()[:300]
    try:
        r = run([exe], timeout=10)
    except subprocess.TimeoutExpired:
        return "FAIL", "timeout after 10s"
    got = 128 - r.returncode if r.returncode < 0 else r.returncode   # -S from subprocess = signal S
    return ("PASS", f"exit={got}") if got == want else ("FAIL", f"exit {got}, want {want}")


def z80(rest, code, tmp):
    m = re.search(r"a=(\d+)", rest)
    if not m:
        return "FAIL", "z80 run needs a=N"
    src, binf, hexf, cmdf = tmp / "x.asm", tmp / "x.bin", tmp / "x.ihx", tmp / "cmd"
    src.write_text(code + "\n")
    r = run(["z80asm", "-o", binf, src])
    if r.returncode or not binf.exists():
        return "FAIL", "z80asm: " + (r.stderr or r.stdout).strip()[:300]
    hexf.write_text(ihex(binf.read_bytes()))
    # sz80 reads commands from cmd; the file name must be quoted for `load`.
    cmdf.write_text(f'load "{hexf}"\nrun\ninfo registers\nquit\n')
    try:
        r = run([SZ80, "-b", "-C", cmdf], stdin=subprocess.DEVNULL, timeout=10)
    except subprocess.TimeoutExpired:
        return "FAIL", "timeout after 10s (no HALT?)"
    out = r.stdout + r.stderr
    if "Halted" not in out:
        stop = re.search(r"Stop at .*", out)
        return "FAIL", "did not stop at HALT: " + (stop[0] if stop else out[-200:])
    a = re.search(r"\bA= 0x([0-9a-fA-F]{2})", out)
    if not a:
        return "FAIL", "no register A in sz80 output"
    got = int(a[1], 16)
    return ("PASS", f"a={got}") if got == int(m[1]) else ("FAIL", f"a={got}, want {m[1]}")


def check(lang, code, tmp):
    m = re.match(r"\s*[#;]\s*check:\s*(\w+)(.*)", code.split("\n", 1)[0])
    if not m:
        return "FAIL", "no 'check:' directive on first line"
    mode, rest = m.group(1), m.group(2)
    if mode == "none":
        return ("SKIP", rest.strip()) if rest.strip() else ("FAIL", "check: none needs a reason")
    if mode != "run":
        return "FAIL", f"unknown mode {mode}"
    missing = [t for t in TOOLS[lang] if not shutil.which(t)]
    if lang == "z80" and not SZ80:
        if shutil.which("ucsim_z80"):
            return "SKIP", "only ucsim_z80 (uCsim 0.8) found; the Z80 runner is proven with sz80 (uCsim 0.6.x) only"
        missing.append("sz80")
    if missing:
        return "SKIP", "not on PATH: " + " ".join(missing)
    if lang == "x86asm" and platform.machine() not in ("x86_64", "AMD64"):
        return "SKIP", f"x86asm blocks run natively and this host is {platform.machine()}"
    return (x86 if lang == "x86asm" else z80)(rest, code, tmp)


def main(paths):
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
    sys.exit(min(main(sys.argv[1:]), 125))
