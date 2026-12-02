# RISC-V for assembly veterans (Z80, x86-64): what transfers, what bites

Markers: every RISC-V claim points to a sourced section of another reference (written `isa-rv64.md` section 4) or is proven by the `asm` block next to it (`scripts/check_examples.py`: binutils 2.42, `qemu-riscv64-static -cpu max` 8.2.2, `-march=rv64gcv_zba_zbb_zbs`). Every Z80 and x86-64 claim is proven by a block that `check_foreign.py` runs: `x86asm` = GNU as/ld 2.42 on x86-64 Linux, result in the exit status (killed by signal S = 128+S); `z80` = `z80asm` 1.8 into the ucsim simulator `sz80` 0.6.4, result = A at HALT. Z80 results are the simulator's, not silicon's. `unverified` = not proven here.

Contents: 0 Mapping table | 1 No flags: carry and overflow | 2 Compare and branch | 3 Counted loops | 4 Block operations | 5 Calls and the stack | 6 Addressing modes | 7 Constants | 8 Sub-registers and widths | 9 Division | 10 Rotates and shifts through carry | 11 Self-modifying code | 12 I/O ports and interrupts | 13 Checklist

## 0. Mapping table

| habit you have | RISC-V equivalent | section |
|---|---|---|
| `ADD`/`ADC` chain; `add`/`adc` | `add`, `sltu` for the carry, `add` the carry | 1 |
| `JP PE` / `jo` on overflow | a compare sequence on operands and result | 1 |
| `CP` + `JR cc`; `cmp` + `jcc` | one `beq bne blt bge bltu bgeu` on two registers | 2 |
| `DJNZ`; `loop`; `dec` + `jnz` | `addi t0, t0, -1` + `bnez`, with a zero guard | 3 |
| `LDIR`; `rep movsb` | explicit loop; RVV `vle8.v`/`vse8.v` strip-mined | 4 |
| `CALL`/`RET`, `PUSH`/`POP` | `call` writes `ra`; `addi sp` + `sd`/`ld` | 5 |
| `(IX+d)`; `[base+index*scale+disp]` | `off(reg)`, 12-bit signed `off`; Zba `sh1add`/`sh2add`/`sh3add` | 6 |
| `LD HL,nn`; `mov r64, imm64` | `li` (1 to 8 instructions), `lui`+`addi[w]`, literal pool | 7 |
| writing `C`, `AL`, `AX`, `EAX` | no partial registers; `*w` results are sign-extended | 8 |
| `div` faults on zero | no trap; quotient all ones | 9 |
| `RLA`, `rcl`, `rcr` | no carry bit; Zbb `rol`/`ror`/`rori`, or shift pairs | 10 |
| patching code in place | `riscv_flush_icache` on Linux | 11 |
| `IN`/`OUT`, `IM 2`, `int` | privileged architecture, not user mode | 12 |

## 1. No flags: carry and overflow

Each block adds the 2-word numbers (5 : all ones) + (7 : 1), giving a high word of 13, then tests a signed overflow (largest positive + 1) and adds 1 if it was detected. Result 14 in each.

```z80
; check: run a=14
        ld a,0xff
        add a,0x01      ; low bytes; carry out = 1
        ld a,5          ; LD leaves the carry alone
        adc a,7         ; high bytes: 5 + 7 + carry = 13
        ld b,a
        ld a,127
        add a,1         ; signed overflow sets P/V
        ld a,b
        jp po,done      ; P/V clear: no overflow
        inc a
done:   halt
```

```x86asm
# check: run exit=14
        .intel_syntax noprefix; .globl _start
_start: mov rax, -1; add rax, 1         # low words; CF = 1
        mov rdx, 5                      # mov leaves CF alone
        adc rdx, 7                      # high words: 13
        mov rcx, 0x7fffffffffffffff; add rcx, 1   # OF = 1
        seto cl; movzx ecx, cl
        lea edi, [rdx+rcx]              # 13 + 1
        mov eax, 60; syscall            # exit(edi)
```

```asm
# check: run exit=14
        .globl _start
_start: li a0, -1; li a2, 1             # low words a0 + a2
        li a1, 5; li a3, 7              # high words a1 + a3
        add t0, a0, a2
        sltu t1, t0, a0                 # carry = (sum < one addend), unsigned
        add t2, a1, a3; add t2, t2, t1  # 13
        li t3, 0x7fffffffffffffff; li t4, 1
        add t5, t3, t4                  # wraps; no trap, no flag
        slti a4, t4, 0                  # overflow iff (b < 0) != (sum < a)
        slt a5, t5, t3; xor a4, a4, a5  # 1
        add a0, t2, a4                  # 13 + 1
        li a7, 93; ecall                # exit(a0)
```

Trap: there is no flag to keep alive; the carry is a value you compute with `sltu` before an input register is overwritten. Sequences per case (u64, i64, i32 on RV64, borrow, multiply): `isa-rv64.md` section 4.

## 2. Compare and branch

Same question in each: is -1 less than 1, signed and unsigned?

```z80
; check: run a=10
        ld a,0xff       ; -1 signed, 255 unsigned
        cp 1            ; flags only
        ld a,10         ; LD does not touch flags
        jr nc,done      ; unsigned: 255 >= 1, taken
        ld a,20
done:   halt
```

```x86asm
# check: run exit=1
        .intel_syntax noprefix; .globl _start
_start: xor ecx, ecx; xor edx, edx      # xor writes flags: before the cmp
        mov eax, -1; cmp eax, 1
        setl cl                         # signed less: 1
        setb dl                         # unsigned below: 0
        lea edi, [rcx+rdx*2]            # 1
        mov eax, 60; syscall            # exit(edi)
```

```asm
# check: run exit=1
        .globl _start
_start: li a0, 0; li t0, -1; li t1, 1
        bge t0, t1, 1f                  # signed: -1 < 1, not taken
        addi a0, a0, 1
1:      bgeu t0, t1, 2f                 # unsigned: 2^64-1 >= 1, taken
        addi a0, a0, 2
2:      li a7, 93; ecall                # exit(a0)
```

Trap: the compare is inside the branch, so nothing can clobber it and nothing can reuse it. A result needed twice goes into a register with `slt`/`sltu` (`isa-rv64.md` section 4). `bgt`/`ble`/`bgtu`/`bleu` are operand swaps (`isa-rv64.md` section 3.1). A conditional branch reaches +-4 KiB; a longer one is rewritten as inverted branch + `jal` without a message (`isa-rv64.md` section 3.4).

## 3. Counted loops

```z80
; check: run a=56
        ld b,10
        xor a
sum:    add a,b
        djnz sum        ; a = 10+9+...+1 = 55
        ld c,a
        ld b,0          ; B = 0: DJNZ decrements first, so 256 passes
        ld hl,0
cnt:    inc hl
        djnz cnt        ; hl = 0x0100
        ld a,c
        add a,h         ; 55 + 1
        halt
```

```x86asm
# check: run exit=110
        .intel_syntax noprefix; .globl _start
_start: xor edi, edi; mov ecx, 10
1:      add edi, ecx; loop 1b           # dec rcx, jump if not zero: 55
        mov ecx, 10
2:      add edi, ecx; dec ecx; jnz 2b   # 55 more
        mov eax, 60; syscall            # exit(edi)
```

```asm
# check: run exit=55
        .globl _start
_start: li a0, 0; li t0, 10
        beqz t0, 2f                     # guard: a count of 0 must not enter
1:      add a0, a0, t0
        addi t0, t0, -1
        bnez t0, 1b
2:      li a7, 93; ecall                # exit(a0)
```

Trap: no counter register, no wrap-to-256 rule. Without the `beqz` guard a count of 0 becomes -1 after the first `addi` and the loop runs 2^64 times, because integer arithmetic wraps without a trap (`isa-rv64.md` section 3.1). The loop branch has the +-4 KiB reach of any branch (`isa-rv64.md` section 3.4).

## 4. Block operations

The overlap habit: copy with destination = source + 1 to fill a buffer with its first byte.

```z80
; check: run a=9
        ld hl,buf
        ld de,buf+1
        ld bc,4
        ldir            ; byte by byte, so buf[0] propagates
        ld a,(buf+4)
        halt
buf:    defb 9,0,0,0,0
```

```x86asm
# check: run exit=9
        .intel_syntax noprefix; .globl _start
_start: lea rsi, [rip+buf]; lea rdi, [rip+buf+1]
        mov ecx, 4; cld
        rep movsb                       # byte by byte here too
        movzx edi, byte ptr [rip+buf+4]
        mov eax, 60; syscall            # exit(edi)
        .data
buf:    .byte 9, 0, 0, 0, 0
```

The RV64I base has no block-move instruction (`isa-rv64.md` section 3.1). The usual copy is the strip-mined vector loop. Each pass loads `vl` bytes before it stores any, and a count of at most VLMAX is one pass (`vl` = AVL, `vector-and-performance.md` section 3), so the fill trick fails: the 1000-byte copy below is correct, and the overlapping 4-byte copy leaves `buf[4]` at 0.

```asm
# check: run exit=42
        .option norelax; .globl _start
_start: la a0, dst; la a1, src; li a2, 1000
        call copy                       # dst[999] = 42
        la a0, buf+1; la a1, buf; li a2, 4
        call copy                       # overlapping: buf[4] stays 0
        la t0, dst+999; lbu a0, 0(t0)
        la t0, buf+4; lbu t1, 0(t0)
        add a0, a0, t1                  # 42 + 0
        li a7, 93; ecall                # exit(a0)
copy:                                   # a0 = dst, a1 = src, a2 = n > 0
1:      vsetvli t0, a2, e8, m8, ta, ma  # t0 = bytes this pass
        vle8.v v8, (a1)
        vse8.v v8, (a0)
        add a1, a1, t0; add a0, a0, t0
        sub a2, a2, t0
        bnez a2, 1b
        ret
        .data
src:    .fill 999, 1, 7
        .byte 42
buf:    .byte 9, 0, 0, 0, 0
        .bss
dst:    .space 1000
```

Trap: write a fill as a fill (`vmv.v.x` + store, used in `vector-and-performance.md` section 4, or an `sb` loop), never as an overlapping copy. Loop shape, `vl` rules and the `n = 0` case: `vector-and-performance.md` sections 3 and 6; fault-only-first loads for `strlen`-type scans: `vector-and-performance.md` section 5.

## 5. Calls and the stack

```z80
; check: run a=254
        ld sp,0         ; first push goes to 0xffff and 0xfffe
        call f          ; pushes the return address: SP = 0xfffe in f
        halt
f:      ld hl,0
        add hl,sp
        ld a,l          ; 0xfe
        ret
```

```x86asm
# check: run exit=16
        .intel_syntax noprefix; .globl _start
_start: mov rbx, rsp
        mov edi, ebx; and edi, 15       # rsp % 16 at _start: 0
        call f
        mov eax, 60; syscall            # exit(edi)
f:      mov rax, rbx; sub rax, rsp      # call pushed 8 bytes
        add edi, eax
        mov rax, rsp; and eax, 15       # rsp % 16 inside f: 8
        add edi, eax                    # 0 + 8 + 8
        ret
```

```asm
# check: run exit=0
        .option norelax; .globl _start
_start: mv s1, sp
        la s2, back
        call f                          # writes ra, touches no memory
back:   li a7, 93; ecall                # exit(a0)
f:      sub a0, s1, sp                  # sp unchanged: 0
        andi t0, sp, 15; or a0, a0, t0  # still 16-byte aligned: 0
        sub t1, ra, s2; or a0, a0, t1   # ra = address after the call: 0
        ret
```

Trap: `call` puts the return address in `ra`, not on the stack, so a function that calls another must save `ra` first, or its own `ret` goes to the wrong place. There are no push and pop instructions (`isa-rv64.md` section 3.1): allocate with `addi sp, sp, -16*k`, then `sd`/`ld`. `sp` stays 16-byte aligned at all times and there is no red zone (`abi-calling-convention.md` section 5); which registers survive a call: `abi-calling-convention.md` section 1. A leaf function needs no frame; the non-leaf shape with CFI is in `SKILL.md` section 3 and `abi-calling-convention.md` section 12.

## 6. Addressing modes

Element 3 of the table {10, 20, 30, 40}; on the Z80 also element 1 through `(HL)`.

```z80
; check: run a=60
        ld ix,tbl
        ld a,(ix+3)     ; 40
        ld hl,tbl+1
        add a,(hl)      ; + 20
        halt
tbl:    defb 10,20,30,40
```

```x86asm
# check: run exit=40
        .intel_syntax noprefix; .globl _start
_start: lea rbx, [rip+tbl]; mov ecx, 2
        mov edi, [rbx+rcx*4+4]          # base + index*4 + 4 = tbl[3]
        mov eax, 60; syscall            # exit(edi)
        .data
tbl:    .long 10, 20, 30, 40
```

```asm
# check: run exit=40
        .option norelax; .globl _start
_start: la a0, tbl; li a1, 2
        sh2add t0, a1, a0               # Zba: a0 + (a1 << 2)
        lw a0, 4(t0)                    # base + 12-bit offset is the only mode
        li a7, 93; ecall                # exit(a0)
        .data
        .balign 4
tbl:    .word 10, 20, 30, 40
```

Trap: the only data address is register + sign-extended 12-bit offset (`isa-rv64.md` section 3.6), range -2048..2047 (`isa-rv64.md` section 2). Index scaling costs an instruction: `sh1add`/`sh2add`/`sh3add` need Zba in `-march` and on the target (`isa-rv64.md` section 11); without Zba, `slli` + `add`. ALU instructions take registers and immediates, never memory operands (`isa-rv64.md` section 3.1).

## 7. Constants

```z80
; check: run a=18
        ld hl,0x1234    ; one instruction, 16-bit immediate
        ld a,h
        halt
```

```x86asm
# check: run exit=10
        .intel_syntax noprefix; .globl _start
_start:
1:      movabs rax, 0x123456789abcdef0  # one instruction
2:      mov edi, offset 2b - 1b         # its length: 10 bytes
        mov eax, 60; syscall            # exit(edi)
```

```asm
# check: run exit=32
        .option norvc; .option norelax; .globl _start
_start:
1:      li t0, 0x123456789abcdef0       # expands
2:      lla t1, 2b; lla t2, 1b
        sub a0, t1, t2                  # its length: 32 bytes = 8 instructions
        li a7, 93; ecall                # exit(a0)
```

Trap: there is no 64-bit immediate. `li` expands to 1 to 8 instructions, and GNU and LLVM pick different sequences (`assembler-gas-llvm.md` section 3). I- and S-type immediates are 12-bit signed, so `addi a0, a0, 2048` and `andi a0, a0, 0xfff` are rejected (`isa-rv64.md` section 2). `lui` sign-extends: `0x7fffffff` is `lui 0x80000` + `addiw -1`; for many wide constants a literal pool (`ld rd, sym`) is shorter (`isa-rv64.md` section 3.5).

## 8. Sub-registers and widths

Z80 and x86 have partial registers, and a write to one keeps or clears the rest by fixed rules:

```z80
; check: run a=18
        ld bc,0x1234
        ld c,0xff       ; writing C keeps B
        ld a,b          ; 0x12
        halt
```

The same 32-bit operation, 0x7fffffff + 1, on both. The x86 block also checks a 16-bit write.

```x86asm
# check: run exit=1
        .intel_syntax noprefix; .globl _start
_start: mov rax, -1
        mov eax, 0x7fffffff             # 32-bit write: bits 63..32 become 0
        add eax, 1                      # 0x80000000, upper half still 0
        mov rdi, rax; shr rdi, 32       # 0
        mov rdx, -1
        mov dx, 0                       # 16-bit write: bits 63..16 kept
        not rdx                         # so only the low 16 bits are set now
        cmp rdx, 0xffff; sete al; movzx eax, al
        add edi, eax                    # 0 + 1
        mov eax, 60; syscall            # exit(edi)
```

```asm
# check: run exit=255
        .globl _start
_start: li t0, 0x7fffffff
        addiw a0, t0, 1                 # 32-bit add: 0xffffffff80000000
        srli a0, a0, 32                 # upper half: 0xffffffff, status 255
        li a7, 93; ecall                # exit(a0)
```

Trap: x86 zero-extends a 32-bit result; RISC-V sign-extends it. RISC-V has no 8-, 16- or 32-bit register parts: the only narrow ALU operations are the `*w` forms (`isa-rv64.md` section 3.1), and their results, `lw` and `lui` are sign-extended to 64 bits (`isa-rv64.md` section 3.2). The ABI keeps 32-bit values sign-extended, `unsigned int` included (`abi-calling-convention.md` section 2); zero-extend with `zext.w` (Zba) or `slli`+`srli` 32 before use as an address or a u64 (`isa-rv64.md` section 3.5). Bytes and halfwords exist only in memory (`lb lbu lh lhu`, `sb sh`) or after `andi`/`zext.h`/`sext.b` (`assembler-gas-llvm.md` section 2).

## 9. Division

x86-64 faults on divide by zero and on the signed overflow case; Linux delivers SIGFPE (status 128+8 = 136).

```x86asm
# check: run exit=136
        .intel_syntax noprefix; .globl _start
_start: mov eax, 1; xor edx, edx; xor ecx, ecx
        div ecx                         # divide by zero
        mov eax, 60; syscall            # exit(edi)
```

```x86asm
# check: run exit=136
        .intel_syntax noprefix; .globl _start
_start: mov rax, 0x8000000000000000; cqo
        mov rcx, -1
        idiv rcx                        # INT64_MIN / -1
        mov eax, 60; syscall            # exit(edi)
```

```asm
# check: run exit=255
        .globl _start
_start: li t1, 7
        div a0, t1, zero                # divide by zero: -1, no trap
        li t2, 0x8000000000000000; li t3, -1
        div a1, t2, t3                  # INT64_MIN / -1 = INT64_MIN, no trap
        sub a1, a1, t2                  # 0
        add a0, a0, a1                  # -1: status 255
        li a7, 93; ecall                # exit(a0)
```

Trap: a missing zero check does not crash; the quotient is all ones (`divu` 2^64-1, `div` -1) and the remainder is the dividend. Full table with the `*w` forms: `isa-rv64.md` section 5. If the language needs a trap, branch on the divisor yourself.

## 10. Rotates and shifts through carry

0x81 rotated left twice through a clear carry gives 0x05:

```z80
; check: run a=5
        ld a,0x81
        or a            ; clear carry
        rla             ; 0x02, carry = 1
        rla             ; 0x05, carry = 0
        halt
```

```x86asm
# check: run exit=5
        .intel_syntax noprefix; .globl _start
_start: clc; mov al, 0x81
        rcl al, 1                       # 0x02, CF = 1
        rcl al, 1                       # 0x05
        movzx edi, al
        mov eax, 60; syscall            # exit(edi)
```

RISC-V has no carry to rotate through. Zbb rotates a whole register; a multiword shift moves the crossing bit by hand:

```asm
# check: run exit=4
        .globl _start
_start: li t0, 0x8000000000000001
        rori a0, t0, 63                 # Zbb: rotate left by 1 = 3
        li t1, 0x8000000000000000; li t2, 0   # 128-bit (t2:t1) << 1
        srli t3, t1, 63                 # the bit RLA would put in carry
        slli t2, t2, 1; or t2, t2, t3   # high word = 1
        slli t1, t1, 1                  # low word = 0
        add a0, a0, t2; add a0, a0, t1  # 3 + 1 + 0
        li a7, 93; ecall                # exit(a0)
```

Trap: rotates are Zbb, not base (`isa-rv64.md` section 11); `rol`/`ror` use the low 6 bits of the amount, and the `*w` forms rotate 32 bits and sign-extend (same section). A left rotate by a constant n is `rori` by 64-n, as above. Register shifts mask the amount, so a shift by 64 is a shift by 0 (`isa-rv64.md` section 13, item 8).

## 11. Self-modifying code

On the Z80 simulator a store into the instruction stream takes effect at the next fetch:

```z80
; check: run a=5
        ld a,5
        ld (patch+1),a  ; overwrite the immediate of the next LD
patch:  ld a,0
        halt
```

On x86-64 Linux the program's own text is mapped read-only, and the store is killed with SIGSEGV (128+11 = 139):

```x86asm
# check: run exit=139
        .intel_syntax noprefix; .globl _start
_start: lea rax, [rip+_start]
        mov byte ptr [rax], 0x90
        xor edi, edi
        mov eax, 60; syscall            # exit(edi)
```

RISC-V: stores to instruction memory are not guaranteed visible to later fetches, and Linux userspace must not emit `fence.i` by default; after writing code, call `riscv_flush_icache` (syscall 259) or the vDSO `__vdso_flush_icache`. Sources: `isa-rv64.md` section 9.2, `linux-userspace.md` section 5.4. `unverified` here: no code-writing RISC-V example runs in this document.

## 12. I/O ports and interrupts

Nothing in this section is proven here; it only points to sourced material. These mechanisms belong to the privileged architecture, not to user-mode Linux code.

| habit | where to read |
|---|---|
| `IM 1`/`IM 2`, vector table | `privileged-and-bare-metal.md` sections 3 (trap flow, `wfi`), 4 (`mcause`), 5 (`mtvec` direct and vectored) |
| `EI`/`DI` | `privileged-and-bare-metal.md` section 2 (`mstatus`, `mie`, `mip`) |
| a handler that saves registers and returns | `privileged-and-bare-metal.md` section 6 |
| `IN`/`OUT` to a device; interrupt controller | `privileged-and-bare-metal.md` sections 8 (timer, CLINT) and 8.1 (PLIC on QEMU `virt`) |
| x86 `int`/`syscall` into the kernel | `ecall`: `linux-userspace.md` section 1; `privileged-and-bare-metal.md` section 3 |
| code at reset | `privileged-and-bare-metal.md` section 12 |

The privileged code in that file was assembled but not executed (no `qemu-system-riscv64`); its execution status is stated at its top.

## 13. Checklist before you trust your first RISC-V routine

1. Every carry, borrow and overflow is an explicit `sltu`/`slt` sequence, taken before an input is overwritten (section 1).
2. Every loop has a zero-count guard or is proven never to see 0 (section 3).
3. No overlapping copy is used as a fill (section 4).
4. A function that calls another saves `ra`; `sp` moves in multiples of 16 (section 5).
5. No offset outside -2048..2047; no 64-bit constant assumed to be one instruction (sections 6, 7).
6. Every 32-bit value is checked for sign- or zero-extension before it becomes an address or a u64 (section 8).
7. Every divide has an explicit zero check where the program needs one (section 9).
8. Zba and Zbb instructions are in `-march` and on the target CPU (sections 6, 10).
9. Then read `SKILL.md` section 4 ("RV64 facts that bite") and run the code through the loop in `SKILL.md` section 1: explicit `-march`, `objdump -dr -M no-aliases`, a run under QEMU.
