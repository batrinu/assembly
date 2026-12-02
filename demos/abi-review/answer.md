# Review of checksum.s

The test passes only because `triple` is a tiny leaf that touches no stack and no `s1`. Each bug below was checked against the psABI notes in `references/abi-calling-convention.md` (sections 1, 5, 12, 14). I also ran a harness (`mix` writes 64 bytes to its own stack; inputs have bit 31 set). The original returned `0xffffffff80010720`, the fixed file returned the correct `0x180000007`.

1. **`s1` is clobbered and never saved (callee-saved violation).** `mv s1, a2` overwrites the caller's `s1`. Breaks whenever the C caller keeps a value in `s1` across the call: it silently gets a different value after return. Compilers use `s1` freely, so this fails in real code but not in the test.
2. **`n` is stored below `sp` (`sd a1, -8(sp)`, no red zone).** The psABI says there is no red zone: data below `sp` is not preserved. `mix` is called after that, and its own prologue/locals write at that address. Breaks when `mix` uses stack, so `n` is read back as garbage and the result is wrong. The test's `triple` has no frame, so it survives. The harness shows this.
3. **Frame size 24 breaks the 16-byte `sp` alignment.** `sp` must be 16-byte aligned throughout. Breaks when `mix` (or anything it calls) uses `sp` for aligned data, `long double`/vector spills or `aligned_alloc`-style stack objects, and breaks stack-walking assumptions. It may work for years, then fail in one callee.
4. **`lw` sign-extends a `uint32_t` (should be `lwu`).** Any element with bit 31 set adds a negative 64-bit value, so the sum is wrong (for example `0x80000000` adds `0xffffffff80000000`). Test values 10..40 never hit this.
5. **No `.cfi_*` directives, no `.cfi_startproc/endproc`.** `ra` is saved, but unwinders, gdb `bt`/`finish`, profilers and C++ exception/backtrace code through this frame cannot unwind. Breaks only when something unwinds through `checksum`.

Minor notes:
- The original uses `ra`'s slot at `16(sp)` correctly; only the size/alignment is wrong.
- `n == 0` works (sum is 0, returns `mix(0)`). `mix` must not be NULL (as in C). The 64-bit sum may wrap, which is fine for uint64_t.

Fix: `checksum_fixed.s` uses a 32-byte frame, saves `ra`, `s0`, `s1`, keeps `n` in `s0` (callee-saved, so it survives `mix`), uses `lwu`, and has CFI.

Verification: `checksum_fixed.s` assembled, linked with the original `checksum_test.c` (exit 0) and with the stress harness (OK) under `qemu-riscv64-static`. Not run on real hardware or with a C caller that holds live `s1`; bug 1 and 3 are reasoned from the ABI, not reproduced.
