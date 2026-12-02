# Patch the immediate of one instruction, then run it (Linux, multi-threaded safe).
# Build: riscv64-linux-gnu-as -march=rv64g -o patch_fixed.o patch_fixed.s && riscv64-linux-gnu-ld -N -o patch_fixed patch_fixed.o
        .option norelax
        .globl  _start
_start: lla     t0, slot
        lw      t1, 0(t0)
        li      t2, 0xfff00000
        not     t2, t2
        and     t1, t1, t2              # clear imm[11:0]
        li      t2, 42 << 20
        or      t1, t1, t2              # new immediate: 42
        sw      t1, 0(t0)
        # make the store visible to instruction fetch on ALL harts of the process
        mv      a0, t0                  # start
        addi    a1, t0, 4               # end (exclusive)
        li      a2, 0                   # flags 0 = every thread of the process (SYS_RISCV_FLUSH_ICACHE_ALL)
        li      a7, 259                 # riscv_flush_icache
        ecall
        bnez    a0, fail
slot:   li      a0, 1
        li      a7, 93
        ecall
fail:   li      a0, 2
        li      a7, 93
        ecall
