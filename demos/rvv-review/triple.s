# void triple_positive(int32_t *dst, const int32_t *src, size_t n);
# dst[i] = src[i] > 0 ? 3 * src[i] : src[i]; prints one '.' per chunk as progress
        .text
        .globl  triple_positive
        .type   triple_positive, @function
triple_positive:
        li      t3, 3
        vsetvli t0, a2, e32, m1, ta, ma
        vmv.v.x v8, t3                  # v8 = {3, 3, 3, ...}
1:      vsetvli t0, a2, e32, m1, ta, ma
        vle32.v v1, (a1)
        vmsgt.vx v0, v1, zero           # mask: src[i] > 0
        vmul.vv v1, v1, v8, v0.t        # only the positive ones
        vse32.v v1, (a0)
        mv      t4, a0
        mv      t5, a1
        mv      t6, a2
        li      a0, 1
        lla     a1, dot
        li      a2, 1
        li      a7, 64                  # write(1, ".", 1)
        ecall
        mv      a0, t4
        mv      a1, t5
        mv      a2, t6
        addi    a0, a0, 16
        addi    a1, a1, 16
        addi    a2, a2, -4
        bnez    a2, 1b
        ret
        .size   triple_positive, .-triple_positive
        .section .rodata
dot:    .ascii  "."
