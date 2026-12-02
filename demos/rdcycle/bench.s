# bench.s: rdcycle around a hot loop. RV64, Linux, no libc.
# Build: riscv64-linux-gnu-as -march=rv64g_zicsr -o bench.o bench.s
#        riscv64-linux-gnu-ld -o bench bench.o
        .option norelax
        .equ    ITERS, 1000000
        .equ    MSGLEN, 72
        .text
        .globl  _start
_start:
        # SIGILL handler: stock Linux traps rdcycle in user mode
        li      a0, 4                    # SIGILL
        la      a1, sa
        li      a2, 0
        li      a3, 8                    # sigsetsize
        li      a7, 134                  # rt_sigaction
        ecall

        fence                            # keep earlier work out of the window
        rdcycle s0
        li      t0, ITERS
1:      addi    t0, t0, -1               # example hot loop: 2 insns/iter
        bnez    t0, 1b
        rdcycle s1
        sub     s1, s1, s0               # delta, includes rdcycle overhead

        # print delta in decimal + newline
        la      t2, buf+31
        li      t1, 10
        sb      t1, 0(t2)
        mv      t3, s1
2:      remu    t4, t3, t1
        divu    t3, t3, t1
        addi    t4, t4, '0'
        addi    t2, t2, -1
        sb      t4, 0(t2)
        bnez    t3, 2b
        la      a2, buf+32
        sub     a2, a2, t2               # length
        mv      a1, t2
        li      a0, 1
        li      a7, 64                   # write
        ecall
        li      a0, 0
        li      a7, 94                   # exit_group(0)
        ecall

sigill:                                  # handler: report and exit 3
        li      a0, 2
        la      a1, msg
        li      a2, MSGLEN
        li      a7, 64
        ecall
        li      a0, 3
        li      a7, 94
        ecall

        .data
        .balign 8
sa:     .dword  sigill                   # sa_handler
        .dword  0                        # sa_flags
        .dword  0                        # sa_mask
        .section .rodata
msg:    .ascii  "SIGILL: rdcycle not allowed here (perf_user_access); use rdtime or perf\n"
        .bss
buf:    .zero   32
