# Tiny "JIT": patch the immediate of one instruction, then run it.
# Build: riscv64-linux-gnu-as -march=rv64g -o patch.o patch.s && riscv64-linux-gnu-ld -N -o patch patch.o
        .option norelax
        .globl  _start
_start: lla     t0, slot
        lw      t1, 0(t0)               # the instruction "li a0, 1" (addi a0, zero, 1)
        li      t2, 0xfff00000
        not     t2, t2
        and     t1, t1, t2              # clear imm[11:0]
        li      t2, 42 << 20
        or      t1, t1, t2              # new immediate: 42
        sw      t1, 0(t0)
slot:   li      a0, 1
        li      a7, 93
        ecall
