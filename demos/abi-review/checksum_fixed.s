# uint64_t checksum(const uint32_t *v, size_t n, uint64_t (*mix)(uint64_t));
# returns mix(v[0] + ... + v[n-1]) + n
        .text
        .globl  checksum
        .type   checksum, @function
checksum:
        .cfi_startproc
        addi    sp, sp, -32             # 16-byte multiple
        .cfi_def_cfa_offset 32
        sd      ra, 24(sp)
        .cfi_offset ra, -8
        sd      s0, 16(sp)              # callee-saved: n
        .cfi_offset s0, -16
        sd      s1, 8(sp)               # callee-saved: mix
        .cfi_offset s1, -24
        mv      s0, a1                  # keep n across the call
        mv      s1, a2                  # mix
        li      t0, 0
1:      beqz    a1, 2f
        lwu     t1, 0(a0)               # uint32_t: zero-extend
        add     t0, t0, t1
        addi    a0, a0, 4
        addi    a1, a1, -1
        j       1b
2:      mv      a0, t0
        jalr    s1
        add     a0, a0, s0
        ld      ra, 24(sp)
        .cfi_restore ra
        ld      s0, 16(sp)
        .cfi_restore s0
        ld      s1, 8(sp)
        .cfi_restore s1
        addi    sp, sp, 32
        .cfi_def_cfa_offset 0
        ret
        .cfi_endproc
        .size   checksum, .-checksum
