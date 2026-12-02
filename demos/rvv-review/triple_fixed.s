# void triple_positive(int32_t *dst, const int32_t *src, size_t n);
# dst[i] = src[i] > 0 ? 3 * src[i] : src[i]; prints one '.' per chunk as progress
# Works for any VLEN and any n (including 0). Needs V (or Zve32x).
        .text
        .globl  triple_positive
        .type   triple_positive, @function
triple_positive:
        beqz    a2, 2f                  # n == 0: nothing to do
        li      t3, 3
1:      vsetvli t0, a2, e32, m1, ta, mu # mu: masked-off lanes keep src value
        vle32.v v1, (a1)
        vmsgt.vx v0, v1, zero           # mask: src[i] > 0
        vmul.vx v1, v1, t3, v0.t        # scalar 3: no vector constant to lose over ecall
        vse32.v v1, (a0)
        slli    t1, t0, 2               # bytes consumed = vl * 4
        add     t4, a0, t1              # keep next dst/src/remaining in temps:
        add     t5, a1, t1              # the kernel preserves GPRs but not v-regs
        sub     t6, a2, t0
        li      a0, 1
        lla     a1, dot
        li      a2, 1
        li      a7, 64                  # write(1, ".", 1); result ignored
        ecall                           # v0-v31, vl, vtype are discarded here
        mv      a0, t4
        mv      a1, t5
        mv      a2, t6
        bnez    a2, 1b                  # vsetvli at loop top rebuilds vtype
2:      ret
        .size   triple_positive, .-triple_positive
        .section .rodata
dot:    .ascii  "."
