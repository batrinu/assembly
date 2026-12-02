# uint64_t checksum(const uint32_t *v, size_t n, uint64_t (*mix)(uint64_t));
# returns mix(v[0] + ... + v[n-1]) + n
        .text
        .globl  checksum
        .type   checksum, @function
checksum:
        addi    sp, sp, -24
        sd      ra, 16(sp)
        sd      a1, -8(sp)              # remember n for later
        mv      s1, a2                  # mix
        li      t0, 0
1:      beqz    a1, 2f
        lw      t1, 0(a0)
        add     t0, t0, t1
        addi    a0, a0, 4
        addi    a1, a1, -1
        j       1b
2:      mv      a0, t0
        jalr    s1
        ld      t0, -8(sp)
        add     a0, a0, t0
        ld      ra, 16(sp)
        addi    sp, sp, 24
        ret
        .size   checksum, .-checksum
