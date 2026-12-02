# Review of triple.s

Tested with `qemu-riscv64-static -cpu max,vlen=N,rvv_ta_all_1s=on,rvv_ma_all_1s=on`. I used a harness that checks n=0..69 with guard words. The original crashes (SIGSEGV, exit 139) at VLEN 128/256/512/1024. triple_fixed.s passes at all four.

1. **Step is hard-coded to 4 elements (16 bytes, `a2 -= 4`), but the real chunk is `vl` (t0).**
   - VLEN=128: vl=4, so it works by accident.
   - VLEN>=256 and n>=8: each iteration stores vl>4 elements but advances only 4. Chunks overlap, and the stores run past `dst` when n is not a multiple of the step.
   - VLEN>=256 and n=5..7: the first chunk handles n elements, then the code advances 4 and runs again past the end.
   - Fix: advance by `vl*4` bytes and subtract `vl` from n.
2. **n not a multiple of 4, or n=0: the loop never ends.**
   - `a2` goes 3, -1, -5, ... and never hits 0 (`bnez`). It reads and writes memory without bound until it crashes.
   - n=0 does the same, and it writes a '.' first.
   - Fix: `beqz a2` early return, and `a2 -= vl`.
3. **Vector state is lost across `ecall`.**
   - Linux discards v0-v31, vl and vtype at every syscall. The `write` in the loop therefore destroys the `v8 = {3,...}` constant. It is set only once, before the loop.
   - Result: on a real kernel, the second and later chunks multiply by garbage (or trap with vill vtype). qemu-user does not model the discard, so the test passes.
   - Fix: use `vmul.vx` with the scalar in `t3`. GPRs survive the syscall. `vsetvli` at the loop top rebuilds vtype each chunk.
4. **Masked `vmul` with `ma` (mask-agnostic).**
   - The lanes where src<=0 are masked off. With `ma` the hardware may write all ones into them, and `vse32` then stores that. The expected result was the unchanged src value.
   - QEMU's default is undisturbed, so the test hides it. With `rvv_ma_all_1s=on` it fails.
   - Fix: use `mu` (`ta, mu`). Alternatively use `vmerge`.
5. **Redundant first `vsetvli` (harmless).**
   - It is only there to build `v8`. It also reads n=0 as vl=0, which is not the cause of any bug here. It is gone now.
6. **Portability notes (no code change).**
   - `vle32/vse32` need 4-byte-aligned pointers. Boards may trap or run very slowly on misaligned access, and QEMU allows it. This is a caller contract.
   - Under the psABI the function is a leaf for the vector registers, and the clobbers (t0-t6, a0-a2, a7, v-regs) are all caller-saved. This is fine.
   - The progress `write` costs one syscall per chunk. The result is ignored (fine if stdout is closed). It is slow, and it prints a different number of dots on different VLENs. This is by design.
   - The file needs V (`-march=rv64gcv`). `Zve32x` is enough for these instructions.
   - Overlap of dst and src is fine only if dst==src exactly or they are disjoint.

Corrected file: triple_fixed.s
