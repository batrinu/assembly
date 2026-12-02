# Why patch.s exits 1

The store (`sw t1, 0(t0)`) changes the instruction bytes in memory, but RISC-V does
not keep instruction fetch coherent with stores. Without a synchronisation step
the hart may keep running the old `li a0, 1`. Under qemu-user this is literal:
`_start` and `slot` are in the same translated block, so QEMU already translated
the old `li a0, 1` and keeps running that copy. Measured: exit 1.

# Fix (patch_fixed.s)

After the store, call the Linux syscall `riscv_flush_icache` (259) with
a0 = start, a1 = end, a2 = 0, then check a0 == 0.

Why not a bare `fence.i`: it only orders the current hart. The target is a
multi-core board with several threads, so the thread may migrate, and other
threads may run the patched code. The default Linux ABI forbids `fence.i` in user
space for this reason. Flag 0 makes the kernel flush the icache of all harts the
process runs on. (Reference: isa-rv64.md 9.2, linux-userspace.md 2 and 9 item 8.)

Other notes:
- Text must be writable. `ld -N` does that (linker warns about an RWX segment).
  A real JIT should use an mmap'ed RW region, then flush, then mprotect to RX.
- If other threads can execute the slot while it is patched, the store must be
  made safe for them (patch before starting them, or use a single aligned
  4-byte store as here and flush before they run).

Verified with qemu-riscv64-static: patch.s exit=1, patch_fixed.s exit=42.
Real hardware: not tested.
