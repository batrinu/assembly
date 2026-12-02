# rdcycle benchmark: what to expect

Short answer: the plan works only as a smoke test on qemu. It does not give a cycle count in either place, and it will most likely not run at all on the board.

## Files
`bench.s` (RV64, own `_start`, no libc, exits 0). Build and run:

    riscv64-linux-gnu-as -march=rv64g_zicsr -o bench.o bench.s
    riscv64-linux-gnu-ld -o bench bench.o
    qemu-riscv64-static ./bench      # or qemu-riscv64

The loop is `addi`+`bnez`, 1,000,000 iterations. The program prints the delta and exits 0. If `rdcycle` traps, a SIGILL handler prints a message and exits 3.

## 1. qemu-riscv64 on the laptop
- It runs and exits 0. Measured here (QEMU 8.2.2): 1,245,230 / 1,306,388 / 1,241,608 on three runs. The number differs on every run.
- The number is NOT cycles and NOT instructions. In qemu-user, `cycle` is read from the host tick counter, so it measures host time. A real core would give about 2,000,000 instructions for this loop; qemu gives something unrelated (vector-and-performance.md section 15).
- Use it only to check that the code assembles, links and runs. Do not quote the value. For instruction counts under qemu use `-one-insn-per-tb -d exec,nochain` and count the lines.

## 2. RISC-V board, stock Linux, normal user program
- Expect SIGILL (illegal instruction) at the first `rdcycle`. Linux defaults to `/proc/sys/kernel/perf_user_access=1`, which means direct user reads of `cycle`/`instret` trap. A stock kernel also needs `scounteren`/`mcounteren` set, and firmware may forbid counters entirely (isa-rv64.md 9.1, vector-and-performance.md 14).
- Without the handler the shell shows exit 132 (128+SIGILL), "Illegal instruction". With `bench.s` you get the message and exit 3 instead.
- Not tested: I have no board, and qemu-user does not trap `rdcycle`. I tested the handler path only by replacing `rdcycle` with an illegal word, which gave the message and exit 3. The kernel behaviour above is from the skill's references (unverified on hardware here).

## What to do instead on the board
1. `perf stat -e cycles,instructions ./bench` (needs a kernel with the SBI PMU and a board that supports it; unverified on your board). Wrap the program, or loop long enough that startup cost is small.
2. `rdtime` works in user mode on Linux. It counts wall-clock ticks at a fixed frequency (not core cycles). Get the frequency from hwprobe key `TIME_CSR_FREQ`, then convert to cycles with the known core clock. That is only an estimate, and DVFS makes it worse.
3. Root option: `echo 2 > /proc/sys/kernel/perf_user_access` enables legacy direct `cycle`/`instret` reads. It is deprecated and you said normal user, so this is a last resort.

## Method notes (when rdcycle does work)
- Subtract and then divide by iterations. `rdcycle` itself costs some cycles, and the counter is per core: a migration between cores during the loop gives a wrong delta (pin with `taskset`).
- Interrupts and context switches add to the delta. Repeat the run and take the minimum.
- The `fence` before the first read is a weak guard only. RISC-V does not guarantee that `rdcycle` is ordered against nearby instructions, so keep the loop long.
