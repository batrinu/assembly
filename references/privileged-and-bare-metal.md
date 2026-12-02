# Privileged architecture and bare-metal (RISC-V RV64)

Scope: M/S/U modes, trap CSRs and trap flow, mcause, mtvec modes, handler skeletons (M and S), delegation and M-to-S drop, PLIC, PMP, Sv39/Sv48, SBI, booting `qemu-system-riscv64 -machine virt`, raw images. Sources are in `sources/priv.sources.md`; `[Sn]` = quoted there, `[E]` = proven with the local toolchain (command shown or in the adjacent block).

**Execution status.** Every `asm` block below is assembled with GNU as 2.42. The blocks of sections 5, 6, 6.1, 7, 8.1, 10 (`enable_sv39`) and 12 are `# check: system` blocks: `scripts/check_examples.py` links each at 0x80000000 and runs it on `qemu-system-riscv64 -machine virt -bios none`, QEMU 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.18) [E]. Each has a small driver (comment `# ---- driver`) that sets up, triggers the trap or interrupt, checks the result and exits through the SiFive test device: exit 0 only if every check passes, exit 1 otherwise. The code under `# ---- the example` (in section 12: everything above the driver lines) is the reference code. In sections 6, 6.1 and 8.1 the placeholder hooks (`irq_dispatch` and `fatal`, `s_trap_c`, `device_isr`) are given test bodies by the driver, after the example. The section 11 SBI block needs OpenSBI, so it stays `assemble`; it was run separately under the bundled OpenSBI (section 11). The `run` block in section 10 checks only arithmetic (PTE/satp offsets) under `qemu-riscv64-static` (user mode).

**Spec vintage.** ISA manual `main` branch, Machine ISA v1.13 [S38]; its mstatus already carries Smdbltrp/Ssdbltrp/Zicfilp fields (SDT, MDT, SPELP, MPELP) [S3]. QEMU facts are from `master` (docs say 11.1.92) [S24]; the installed QEMU is 8.2.2. Its generated DTB (`qemu-system-riscv64 -machine virt,dumpdtb=virt.dtb`, then a DTB parse) gives the addresses of the section 12 table for 8.2.2 [E]: UART 0x10000000 (IRQ 10), test 0x100000, CLINT 0x2000000 size 0x10000, PLIC 0xc000000 size 0x600000, virtio-mmio 0x10001000..0x10008000 (IRQ 1..8), fw_cfg 0x10100000 size 0x18, flash 0x20000000, PCIe ECAM 0x30000000, DRAM 0x80000000, `timebase-frequency` 0x989680 (10 MHz). Releases other than 8.2.2 and `master` are unverified.

**Contents:** 1 Modes and CSR map; 2 mstatus/mie/mip bits; 3 Trap flow, xRET, ecall, wfi; 4 mcause; 5 mtvec direct/vectored; 6 Handler skeleton (6.1 S-mode entry, U vs S); 7 Delegation and M-to-S drop; 8 Timer (CLINT), 8.1 External interrupts (PLIC); 9 PMP; 10 Paging (satp, Sv39/Sv48); 11 SBI; 12 Booting on QEMU virt (12.1 Raw images); 13 Pitfalls; 14 Further reading.

## 1. Modes and CSR map

Levels: U = 0 (`00`, applications), S = 1 (`01`, OS, optional), M = 3 (`11`, mandatory, only mode with unfettered access; hart resets into M); `10` reserved [S1][S18].

Supported combinations: M; M+U; M+S+U [S1][S18]. A CSR is accessible at its own level and above; address bits [9:8] give the lowest level, [11:10]=11 means read-only [S2].

| M CSR | Addr | S twin | Addr | Role |
|---|---|---|---|---|
| mstatus | 0x300 | sstatus | 0x100 | status; sstatus is a subset view [S15] |
| medeleg / mideleg | 0x302 / 0x303 | - | | delegate exceptions / interrupts to S [S9] |
| mie | 0x304 | sie | 0x104 | interrupt enables |
| mtvec | 0x305 | stvec | 0x105 | trap vector base + mode |
| mscratch | 0x340 | sscratch | 0x140 | free register for the handler |
| mepc | 0x341 | sepc | 0x141 | pc to resume at |
| mcause | 0x342 | scause | 0x142 | cause; MSB = interrupt |
| mtval | 0x343 | stval | 0x143 | faulting address / instruction bits / 0 |
| mip | 0x344 | sip | 0x144 | interrupt pending |
| - | | satp | 0x180 | root page table + mode + ASID |
| misa, mhartid | 0x301, 0xf14 | | | ISA bits; hart id |
| mcounteren, menvcfg | 0x306, 0x30a | scounteren | 0x106 | counter / feature gating |
| pmpcfg0,2,..14; pmpaddr0..63 | 0x3a0.., 0x3b0.. | | | PMP (RV64: even pmpcfg only) [S12] |
| - | | stimecmp (Sstc) | 0x14d | S-level timer compare |

Addresses cross-checked [S2][E]: `csrr a0, <name>` assembled for 30 names with `riscv64-linux-gnu-as -march=rv64gc_zicsr_sstc`, then `insn >> 20` from `objdump -d` compared with the spec table: 30/30 match (e.g. mstatus 0x300, mtvec 0x305, satp 0x180, stimecmp 0x14d).

## 2. mstatus / sstatus / mie / mip bits

RV64 `mstatus` positions, computed from the field widths in the figure source [S3]:

| Bit | Field | Meaning |
|---|---|---|
| 1 | SIE | S global interrupt enable (S view: same bit in sstatus) |
| 3 | MIE | M global interrupt enable |
| 5 / 7 | SPIE / MPIE | previous SIE / MIE (pushed on trap) |
| 8 | SPP | previous mode for S traps: 0=U, 1=S (1 bit) [S15][S4] |
| 10:9 | VS | vector state: 0 Off, 1 Initial, 2 Clean, 3 Dirty [S16] |
| 12:11 | MPP | previous mode for M traps (2 bits) [S4] |
| 14:13 / 16:15 | FS / XS | FP state / other-extension summary (same 0-3 encoding) [S16] |
| 17 | MPRV | loads/stores use MPP's privilege (not fetches) [S16][S4] |
| 18 / 19 | SUM / MXR | S may access U pages / loads from X-only pages [S16] |
| 20 / 21 / 22 | TVM / TW / TSR | trap satp+sfence.vma / wfi / sret from S [S16] |
| 33:32, 35:34 | UXL, SXL | XLEN of U / S [S16] |
| 63 | SD | summary dirty (read-only) [S16] |

Also SPELP 23, SDT 24, GVA 38, MPV 39, MPELP 41, MDT 42 [S3]. `sstatus` RV64 exposes SIE, SPIE, UBE, SPP, VS, FS, XS, SUM, MXR, SPELP, SDT, UXL, SD at the same positions [S15]. FS/VS=Off makes any FP/vector state access raise illegal-instruction (set them nonzero before using F/D/V in M or S; reset leaves other state unspecified [S18]); setting Off does not destroy state [S16]. With Smdbltrp, MDT resets to 1, an explicit write can set MIE only if MDT is already 0 (or the same RV64 write clears it), and `mret` clears MDT [S4]: on such a hart a bare `csrsi mstatus, 8` leaves MIE clear while MDT=1, so clear MDT (bit 42) first.

`mie`/`mip`/`mideleg` bit index = interrupt cause number (1 SSI, 3 MSI, 5 STI, 7 MTI, 9 SEI, 11 MEI, 13 LCOFI); bits 15:0 standard, 16+ platform; mie names are SSIE.., mip names SSIP, MSIP, STIP, MTIP, SEIP, MEIP, LCOFIP [S8]. MEIP, MTIP, MSIP are read-only in mip: cleared at the source (interrupt controller / writing mtimecmp) [S8]. S traps taken iff (in S with SIE=1, or in U) and bit set in both sip and sie [S15]; M traps iff (in M with MIE=1, or in S/U), bit set in mip and mie, and not delegated [S8].

## 3. What hardware does on a trap

Trap from mode y into M (not delegated) [S4][S5][S6]:
1. `mepc` <- address of the interrupted / faulting instruction (for `ecall`/`ebreak`: the instruction itself, not the next one [S10]).
2. `mcause` <- cause; MSB=1 for interrupts.
3. `mtval` <- exception-specific value or 0.
4. `mstatus`: MPIE <- MIE; MIE <- 0; MPP <- y.
5. Privilege <- M; `pc` <- mtvec (section 5).

For a trap delegated to S: same with `sepc/scause/stval`, `SPIE <- SIE`, `SIE <- 0`, `SPP <- y`; mcause/mepc/mtval/MPP/MPIE are not written [S9]. Traps never go to a less-privileged mode; a trap taken in M is not delegated [S9]. Nothing else is specified: no GPR save, no stack switch, no change to mscratch/sscratch. unverified: negative claim, no sentence to quote; the chapters read define no such action.

`mret` / `sret`: `pc <- mepc/sepc`; mode <- xPP; xIE <- xPIE; xPIE <- 1; xPP <- least-privileged supported mode; if the new mode is not M, MPRV <- 0 [S4][S10]. `mret` always exists; `sret` only with S, and `sret` in S with TSR=1 is illegal. xRET in a lower mode than x raises illegal-instruction [S10].

`wfi`: legal as a NOP, may resume for any reason, so always loop: `1: wfi; j 1b`. Unaffected by MIE/SIE/mideleg but honours individual enables (MTIE...). If it wakes without a trap, execution continues at pc+4; if an interrupt is taken, mepc is the following instruction. With TW=1 it may raise illegal-instruction in modes below M [S10][S16].

`ecall` from U/S/M raises cause 8/9/11 respectively and does nothing else; the handler must add 4 to `mepc` before returning (`ecall` has no compressed form: `00000073` [E]) [S10]. Handlers must not enable interrupts or fault while the critical state (mepc, mcause...) is unsaved [S4].

## 4. mcause table

MSB (bit 63) = Interrupt. Code is WLRL [S7].

| Int | Code | Meaning | | Int | Code | Meaning |
|---|---|---|---|---|---|---|
| 1 | 1 | Supervisor software | | 0 | 0 | Instruction address misaligned |
| 1 | 3 | Machine software | | 0 | 1 | Instruction access fault |
| 1 | 5 | Supervisor timer | | 0 | 2 | Illegal instruction |
| 1 | 7 | Machine timer | | 0 | 3 | Breakpoint |
| 1 | 9 | Supervisor external | | 0 | 4 | Load address misaligned |
| 1 | 11 | Machine external | | 0 | 5 | Load access fault |
| 1 | 13 | Counter overflow | | 0 | 6 | Store/AMO address misaligned |
| 1 | >=16 | platform use | | 0 | 7 | Store/AMO access fault |
| | | | | 0 | 8 / 9 / 11 | Ecall from U / S / M |
| | | | | 0 | 12 / 13 / 15 | Instr / Load / Store-AMO page fault |
| | | | | 0 | 16 / 18 / 19 | Double trap / Software check / Hardware error |

Other codes reserved or custom (24-31, 48-63 custom); interrupt codes 0,2,4,6,8,10,12,14,15 reserved [S7]. `scause` uses the same encodings except that codes 11 (ecall from M) and 16 (double trap) are reserved there, and only the S-level interrupts (1, 5, 9) and 13 exist [S15]. `medeleg` bit n delegates exception code n; `mideleg` bit n delegates interrupt n; medeleg[11] (ecall from M) and [16] are read-only 0 [S9]. Interrupts vs exceptions: one branch on the sign of mcause (`bltz`); `slli` by 1 drops the interrupt bit [S7].

mtval: faulting virtual address for breakpoint/misaligned/access/page faults on fetch/load/store; optionally the faulting instruction bits (zero-extended) for illegal-instruction; else 0. The platform decides which exceptions set it nonzero [S5]. QEMU 8.2.2 [E]: the instruction bits for an illegal instruction (0xffffffff for `.word 0xffffffff`, section 6 driver), the faulting VA for a load page fault (section 10 driver), 0 for `ebreak` and `ecall` (stval, measured with the section 6.1 test on 8.2.2). QEMU 10.2.1 leaves a non-zero stval in the same test [E], which the specification allows for a breakpoint, so the driver no longer checks it: do not rely on either value.

## 5. mtvec / stvec: direct vs vectored

`mtvec` = BASE (bits XLEN-1:2, 4-byte aligned) | MODE (bits 1:0): 0 Direct, 1 Vectored, >=2 reserved. WARL: read back after writing [S6]. Direct: every trap goes to BASE. Vectored: synchronous exceptions go to BASE; interrupts go to BASE + 4*cause (MTI = BASE+0x1c; STI in stvec = BASE+0x14) [S6][S15]. Vectored mode may impose a stricter BASE alignment [S6]. OpenSBI requires Direct support on all harts [S31].

Slot 0 of a vector table is the synchronous-exception entry (interrupt cause 0 is reserved) [S6][S7]. Each slot is 4 bytes, so use uncompressed `j`: with C enabled GNU as emits a 2-byte `c.j` and the slots misalign; `.option norvc` makes them 4 bytes [S34][E]. With the example part of the block below linked alone at 0x80000000 and disassembled (stub targets defined), it gives 4-byte `j` slots with the MTI jump at 0x8000001c (BASE+0x1c); with the `.option norvc` line removed the slots are 2-byte `c.j` and the MTI jump lands at 0x8000000e. Run on QEMU 8.2.2 by the block's driver [E]: MODE reads back 1, a CLINT software interrupt lands in slot 3, a timer interrupt in slot 7, an `ecall` in slot 0; with the `.option norvc` line removed it exits 1.

```asm
# check: system exit=0
# ---- driver: point mtvec at the table (Vectored), raise MSI, MTI and an ecall, check which slot ran
        .option norelax                   # gp is not set up here: no gp-relative la
        .globl  _start
_start: la      t0, vec_table
        ori     t0, t0, 1
        csrw    mtvec, t0
        csrr    t1, mtvec
        bne     t1, t0, fail              # MODE did not read back 1: Vectored refused
        li      t0, 0x2000000
        li      t1, 1
        sw      t1, 0(t0)                 # CLINT msip[0] = 1: MSI pending
        li      t0, 1<<3                  # MSIE
        li      s1, 3                     # expected slot
        jal     ra, take
        li      t0, 0x2004000
        sd      zero, 0(t0)               # mtimecmp[0] = 0: MTI pending
        li      t0, 1<<7                  # MTIE
        li      s1, 7
        jal     ra, take
        li      s2, -1
        ecall                             # synchronous: slot 0
        bnez    s2, fail
        li      t0, 0x100000
        li      t1, 0x5555                # pass: exit 0
        sw      t1, 0(t0)
1:      j       1b
take:   csrw    mie, t0                   # enable one interrupt, open MIE for two instructions
        li      s2, -1
        csrsi   mstatus, 1<<3
        nop
        csrci   mstatus, 1<<3
        csrw    mie, zero
        bne     s2, s1, fail
        ret
# ---- the example
        .balign 256                       # convention: >= 4*slots, power of two
vec_table:
        .option push
        .option norvc                     # force 4-byte j
        j       exc_entry                 # 0: all synchronous exceptions
        j       bad_irq                   # 1  SSI
        j       bad_irq                   # 2  reserved
        j       msi_entry                 # 3  MSI
        j       bad_irq; j bad_irq; j bad_irq   # 4, 5 STI, 6
        j       mti_entry                 # 7  MTI
        j       bad_irq; j bad_irq; j bad_irq   # 8, 9 SEI, 10
        j       mei_entry                 # 11 MEI (pad the table to the highest cause you enable)
        .option pop
# ---- driver: the entries record the slot number in s2 and clear the source
exc_entry:
        li      s2, 0
        csrr    t0, mepc
        addi    t0, t0, 4                 # skip the ecall
        csrw    mepc, t0
        mret
msi_entry:
        li      s2, 3
        li      t0, 0x2000000
        sw      zero, 0(t0)               # msip[0] = 0
        mret
mti_entry:
        li      s2, 7
        li      t0, 0x2004000
        li      t1, -1
        sd      t1, 0(t0)                 # mtimecmp[0] = -1
        mret
bad_irq:
mei_entry:
fail:   li      t0, 0x100000
        li      t1, 0x13333               # fail: exit 1
        sw      t1, 0(t0)
1:      j       1b
```
Enable: `la t0, vec_table; ori t0, t0, 1; csrw mtvec, t0`, then `csrr` it back: if MODE does not read 1 the hart refused Vectored (WARL), so fall back to Direct [S6].

## 6. Handler skeleton

Direct mode, M-mode, non-nesting. Convention (not spec-mandated): `mscratch` holds the top of a dedicated trap stack while the interrupted code runs; `csrrw sp, mscratch, sp` yields a usable `sp` and parks the interrupted `sp` in mscratch. Works for traps from U, S and M. Frame: slot 0 = mepc, xN at 8*N (N=1..31), 256 mcause, 264 mtval, 272 mstatus, FRAME=288 (16-aligned). For S-mode replace m->s (`sscratch`, `sepc`, `scause`, `stval`, `sret`); `sret` needs S; for traps from U and S in one handler see 6.1. [S11][S15]

```asm
# check: system exit=0
# ---- driver: ecall with all registers preloaded, one timer interrupt, one illegal instruction
        .option norelax                   # gp is not set up here: no gp-relative la
        .globl  _start
_start: la      t0, _trap_stack_top
        csrw    mscratch, t0
        la      t0, trap_entry
        csrw    mtvec, t0                 # Direct
        la      sp, regs                  # sp = save area; must come back unchanged
        .irp    r, 1,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
        li      x\r, 0x1000+\r
        .endr
        ecall                             # handler: mepc += 4, restore everything
        .irp    r, 1,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
        sd      x\r, 8*\r(sp)
        .endr
        la      t0, regs
        bne     sp, t0, fail
        .irp    r, 1,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
        ld      t0, 8*\r(sp)
        li      t1, 0x1000+\r
        bne     t0, t1, fail
        .endr
        csrr    t0, mscratch
        la      t1, _trap_stack_top
        bne     t0, t1, fail              # mscratch = trap stack top again
        li      t0, 0x2004000
        sd      zero, 0(t0)               # mtimecmp[0] = 0: MTI pending
        li      t0, 1<<7
        csrw    mie, t0
        li      s3, 0
        li      s4, 0
        csrsi   mstatus, 1<<3             # interrupt is taken here
        addi    s3, s3, 1                 # lost if the handler skipped mepc
        addi    s4, s4, 1
        csrci   mstatus, 1<<3
        li      t0, 1
        bne     s3, t0, fail
        bne     s4, t0, fail
        ld      t0, irqs
        bne     t0, s3, fail              # exactly one interrupt
        .word   0xffffffff                # illegal instruction: handler goes to fatal
        j       fail
# ---- the example
        .equ    FRAME, 288
        .balign 4                         # mtvec BASE must be 4-byte aligned; low bits are MODE
trap_entry:
        csrrw   sp, mscratch, sp          # sp = trap stack top; mscratch = interrupted sp
        addi    sp, sp, -FRAME
        .irp    r, 1,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
        sd      x\r, 8*\r(sp)
        .endr
        csrr    t0, mscratch
        sd      t0, 16(sp)                # x2 = interrupted sp
        csrr    t0, mepc
        sd      t0, 0(sp)
        csrr    t1, mcause
        sd      t1, 256(sp)
        csrr    t2, mtval
        sd      t2, 264(sp)
        csrr    t3, mstatus
        sd      t3, 272(sp)
        mv      a0, sp                    # a0 = &frame
        bltz    t1, 1f                    # MSB set: interrupt
        addi    t4, t1, -8                # exception: codes 8..11 are ecalls
        li      t5, 3
        bgtu    t4, t5, fatal
        ld      t0, 0(sp)
        addi    t0, t0, 4                 # ecall is 4 bytes; mepc points AT the ecall
        sd      t0, 0(sp)
        j       restore
1:      jal     ra, irq_dispatch          # interrupts: mepc already correct, do not skip
restore:
        ld      t0, 0(sp)
        csrw    mepc, t0
        .irp    r, 1,3,4,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
        ld      x\r, 8*\r(sp)
        .endr
        addi    t0, sp, FRAME
        csrw    mscratch, t0              # mscratch = trap stack top again
        ld      t0, 5*8(sp)
        ld      sp, 2*8(sp)               # interrupted sp, last
        mret
# ---- driver: test bodies for the two hooks (a real irq_dispatch reads mcause from the frame,
#      dispatches (8.1: PLIC) and clears the source; a real fatal parks: 1: wfi; j 1b)
irq_dispatch:
        li      t0, 0x2004000
        li      t1, -1
        sd      t1, 0(t0)                 # clear the source: mtimecmp[0] = -1
        la      t0, irqs
        ld      t1, 0(t0)
        addi    t1, t1, 1
        sd      t1, 0(t0)
        ret
fatal:  ld      t0, 256(a0)               # frame mcause
        li      t1, 2                     # illegal instruction
        bne     t0, t1, fail
        ld      t0, 264(a0)               # frame mtval: QEMU gives the instruction bits
        li      t1, 0xffffffff
        bne     t0, t1, fail
        li      t0, 0x100000
        li      t1, 0x5555                # pass: exit 0
        sw      t1, 0(t0)
1:      j       1b
fail:   li      t0, 0x100000
        li      t1, 0x13333               # fail: exit 1
        sw      t1, 0(t0)
1:      j       1b
        .data
        .balign 8
irqs:   .dword  0
regs:   .space  256
        .bss
        .balign 16
        .space  4096
_trap_stack_top:
```
Limits: not re-entrant (a fault in the handler clobbers mscratch/mepc; keep the first instructions fault-free [S4]); mstatus is saved but not restored (restore it only for context switches); FP/vector state is not saved. Before first use: `la t0, _trap_stack_top; csrw mscratch, t0` (done in the section 12 boot code).

Run on QEMU 8.2.2 `virt` by the block's driver [E]: an M-mode `ecall` with x1, x3..x31 preloaded returns with all of them and `sp` unchanged, mepc skipped by 4 and mscratch = `_trap_stack_top` again; a timer interrupt goes through `irq_dispatch` once and the two instructions after `csrsi mstatus` both run (mepc not skipped); an illegal instruction reaches `fatal` with mcause 2. Earlier, the frame logic was also run under `qemu-riscv64-static` with `csrrw sp, mscratch, sp` replaced by `amoswap.d sp, sp, (gp)`, `csrr/csrw` of mscratch/mepc/mcause/mtval/mstatus replaced by `ld/sd` at 0/8/16/24/32(gp), and `mret` by a jump to a checker; x1..x31 (except gp) preloaded with distinct values and compared after return, with the saved frame slots and the restored mscratch. Results: mcause 8, 9, 11 -> all OK, mepc 0x1000 -> 0x1004; interrupt (0x8000000000000007) -> all OK, mepc unchanged; mcause 8 with the checker expecting 0x1000 -> mismatch (exit 2, not vacuous); mcause 2 -> reaches `fatal` (exit 77).

### 6.1 S-mode entry: telling U from S (sscratch)

A handler in S-mode must know whether the trap came from U (`sp` is the user's) or from S (`sp` is already a kernel stack). Linux's convention (arch/riscv/kernel/entry.S, `master`): `sscratch` holds a kernel pointer while user code runs and 0 while in the kernel; entry swaps a register with it, and a zero result means "from S" [S56]. Linux swaps `tp`, not `sp`: `csrrw tp, CSR_SCRATCH, tp` then `bnez tp, .Lsave_context` [S56].

Linux's comment: "If coming from userspace, preserve the user thread pointer and load the kernel thread pointer. If we came from the kernel, the scratch register will contain 0, and we should continue on the current TP." After saving state it executes `csrw CSR_SCRATCH, x0` ("so that if a recursive exception occurs, the exception vector knows it came from the kernel"); `ret_from_exception` writes `tp` back into `sscratch` only when the saved sstatus.SPP is 0, i.e. when returning to U [S56]. Boot code must leave `sscratch=0` for S (the section 7 drop does) and set it to the kernel stack top before the first `sret` to U.

The same invariant with `sp` as the swap register, for a kernel without a per-task `tp` (my adaptation, not Linux code; x3..x31 and sepc are saved as in section 6 and omitted here). Run in real S and U mode on QEMU 8.2.2 `virt` by the block's driver [E] (breakpoint and ecall-from-U delegated to S): for one trap from S and two from U, the C handler sees sscratch=0, the right interrupted `sp` in slot 16 and `a0` = the new frame (`sp` - FRAME); on exit `sp`/`ra` come back, sscratch is 0 again after the S trap, and the second U trap gets the same frame as the first, so sscratch was set back to the stack top. Inverting `bnez sp` or the SPP test, or replacing the `ra`/sscratch swap with a plain read, makes it exit 1:

```asm
# check: system exit=0
# ---- driver (M): PMP open, delegate breakpoint and ecall-from-U to S, drop to S at s_main
        .option norelax                   # gp is not set up here: no gp-relative la
        .globl  _start
_start: la      t0, fail
        csrw    mtvec, t0                 # any trap that reaches M is a failure
        li      t0, -1
        csrw    pmpaddr0, t0
        li      t0, 0x1f
        csrw    pmpcfg0, t0
        li      t0, (1<<3)|(1<<8)
        csrw    medeleg, t0
        la      t0, s_main
        csrw    mepc, t0
        li      t0, 3<<11
        csrc    mstatus, t0
        li      t0, 1<<11                 # MPP = S
        csrs    mstatus, t0
        mret
# ---- driver (S, then U). Trap entry clobbers t0-t2 and a0 here (x3..x31 are not saved in this fragment)
s_main: la      t0, s_trap_entry
        csrw    stvec, t0
        csrw    sscratch, zero            # in the kernel: sscratch = 0
        la      sp, s_stack_top
        li      ra, 0x5a5a
        .option push
        .option norvc
        ebreak                            # trap from S
        .option pop
        la      t0, s_stack_top
        bne     sp, t0, fail              # sp back
        li      t0, 0x5a5a
        bne     ra, t0, fail              # ra back
        csrr    t0, sscratch
        bnez    t0, fail                  # still 0
        la      t0, s_stack_top
        li      t1, 0
        jal     s0, verify                # slot 16 = S sp, a0 = S sp - FRAME
        la      t0, k_stack_top
        csrw    sscratch, t0              # before the first sret to U: sscratch = kernel stack top
        la      t0, u_main
        csrw    sepc, t0
        li      t0, 1<<8
        csrc    sstatus, t0               # SPP = U
        sret
u_main: la      sp, u_stack_top
        li      ra, 0x7b7b
        ecall                             # trap from U
        la      t0, u_stack_top
        bne     sp, t0, fail
        li      t0, 0x7b7b
        bne     ra, t0, fail
        la      t0, u_stack_top
        la      t1, k_stack_top
        jal     s0, verify                # slot 16 = U sp, a0 = kernel stack top - FRAME
        ecall                             # second trap from U: needs sscratch = stack top again
        la      t0, u_stack_top
        la      t1, k_stack_top
        jal     s0, verify
        li      t0, 0x100000              # pass: exit 0 (PMP lets U reach the device)
        li      t1, 0x5555
        sw      t1, 0(t0)
1:      j       1b
verify: la      t2, rec                   # t0 = expected interrupted sp, t1 = expected stack top (0: same as t0)
        ld      a0, 0(t2)
        bne     a0, t0, fail
        bnez    t1, 1f
        mv      t1, t0
1:      addi    t1, t1, -288
        ld      a0, 8(t2)
        bne     a0, t1, fail
        ld      a0, 16(t2)
        bnez    a0, fail                  # sscratch = 0 inside the handler
        ld      a0, 24(t2)
        # stval is not checked: 0 on QEMU 8.2.2, non-zero on QEMU 10.2.1 for this test (both measured)
        jr      s0
# ---- the example
        .equ    FRAME, 288
        .balign 4
s_trap_entry:
        csrrw   sp, sscratch, sp          # sp <-> sscratch
        bnez    sp, 1f                    # old sscratch != 0: from U, sp = kernel stack top
        csrrw   sp, sscratch, zero        # from S: sp = interrupted sp again, sscratch stays 0
        addi    sp, sp, -FRAME
        sd      ra, 8(sp)
        addi    ra, sp, FRAME             # ra = interrupted sp
        j       2f
1:      addi    sp, sp, -FRAME
        sd      ra, 8(sp)
        csrrw   ra, sscratch, zero        # ra = user sp; sscratch = 0: a nested trap now reads as "from S"
2:      sd      ra, 16(sp)                # slot of x2; save x3..x31, sepc, sstatus as in section 6
        csrr    t0, sstatus
        sd      t0, 272(sp)
        mv      a0, sp
        jal     ra, s_trap_c
s_trap_exit:
        ld      t0, 272(sp)
        csrw    sstatus, t0
        andi    t0, t0, 1<<8              # saved SPP: 1 = returning to S
        bnez    t0, 3f
        addi    t0, sp, FRAME
        csrw    sscratch, t0              # returning to U: sscratch = kernel stack top
3:      ld      t0, 5*8(sp)               # x5 (x3..x31 except t0 restored before, as in section 6)
        ld      ra, 8(sp)
        ld      sp, 16(sp)                # interrupted sp, last
        sret
# ---- driver: test body for s_trap_c (a0 = frame): record slot 16, a0, sscratch; skip the 4-byte ebreak/ecall
s_trap_c:
        la      t1, rec
        ld      t2, 16(a0)
        sd      t2, 0(t1)
        sd      a0, 8(t1)
        csrr    t2, sscratch
        sd      t2, 16(t1)
        csrr    t2, stval
        sd      t2, 24(t1)
        csrr    t2, sepc
        addi    t2, t2, 4
        csrw    sepc, t2
        ret
        .balign 4
fail:   li      t0, 0x100000
        li      t1, 0x13333               # fail: exit 1
        sw      t1, 0(t0)
1:      j       1b
        .data
        .balign 8
rec:    .space  32
        .bss
        .balign 16
        .space  1024
s_stack_top:
        .space  1024
k_stack_top:
        .space  1024
u_stack_top:
```

## 7. Delegation and dropping M to S

Drop recipe, mirroring OpenSBI's `sbi_hart_switch_mode`: set MPP=S, MPIE=0, `mepc`=entry, `stvec`=entry (direct), `sscratch=0`, `sie=0`, `satp=0`, `a0`=hartid, `a1`=DTB, then `mret` [S32]. Linux expects `a0`=hartid, `a1`=DTB, `satp=0` [S33]. S/U accesses that match no PMP entry fail if at least one PMP entry is implemented [S12], so without an entry S-mode cannot run. QEMU 8.2.2 already faults on the `mret` itself: with the two `csrw pmpaddr0/pmpcfg0` lines removed, the M handler sees mcause 1, mepc = the `mret`, MPP = 3 (M) and mtval = 0, not the S entry address [E] (auditor's `sec7nopmp` test, re-run), because QEMU v8.2.2 `helper_mret` raises the fault when PMP exists, no PMP rule is set and MPP is not M [S58]. After writing the PMP CSRs M-mode must run `sfence.vma zero, zero` [S12].

```asm
# check: system exit=0
# ---- driver (M): arm the M timer, call m_to_s; the MTI taken from S-mode wfi comes back to m_trap
        .option norelax                   # gp is not set up here: no gp-relative la
        .globl  _start
_start: mv      s0, a0                    # a0 = hartid, a1 = DTB, as QEMU's reset code set them
        mv      s1, a1
        la      t0, m_trap
        csrw    mtvec, t0
        li      t0, 0x2004000
        ld      t1, 0(t0)
        bnez    t1, fail                  # QEMU: mtimecmp[0] is 0 after reset, so MTIP is already pending
        li      t0, 0x200bff8
        ld      t1, 0(t0)                 # mtime
        addi    t1, t1, 1000              # + 100 us at 10 MHz
        li      t0, 0x2004000
        sd      t1, 0(t0)                 # mtimecmp[0]: write it before MTIE
        li      t0, 1<<7
        csrw    mie, t0                   # MTIE; not delegated, so it reaches M even from S
        j       m_to_s
# ---- the example
m_to_s:                                   # a0 = hartid, a1 = dtb (kept for S entry)
        li      t0, (1<<8)|(1<<12)|(1<<13)|(1<<15)   # ecall-from-U, inst/load/store page faults
        csrw    medeleg, t0
        li      t0, (1<<1)|(1<<5)|(1<<9)             # SSI, STI, SEI
        csrw    mideleg, t0
        li      t0, -1
        csrw    pmpaddr0, t0              # all-ones = NAPOT covering everything
        li      t0, 0x1f                  # A=NAPOT(3)<<3 | X|W|R
        csrw    pmpcfg0, t0
        sfence.vma zero, zero             # required after writing PMP CSRs when paging exists
        csrw    satp, zero
        csrw    sie, zero
        la      t0, s_entry
        csrw    sscratch, zero
        csrw    stvec, t0
        csrw    mepc, t0
        li      t0, (3<<11)|(1<<7)        # clear MPP and MPIE
        csrc    mstatus, t0
        li      t0, 1<<11                 # MPP = S
        csrs    mstatus, t0
        mret
        .balign 4                         # stvec low 2 bits are MODE
s_entry:
        wfi
        j       s_entry
# ---- driver (M): check where the timer interrupt came from and what S-mode was given
        .balign 4
m_trap: csrr    t0, mcause
        li      t1, -1
        slli    t1, t1, 63
        ori     t1, t1, 7
        bne     t0, t1, fail              # machine timer interrupt
        csrr    t0, mstatus
        srli    t0, t0, 11
        andi    t0, t0, 3
        li      t1, 1
        bne     t0, t1, fail              # MPP = S: the hart was in S-mode
        csrr    t0, mepc
        la      t1, s_entry
        sub     t0, t0, t1
        li      t1, 8
        bgeu    t0, t1, fail              # interrupted inside the s_entry loop
        bne     a0, s0, fail              # a0, a1 reached S unchanged
        bne     a1, s1, fail
        csrr    t0, sscratch
        bnez    t0, fail
        csrr    t0, satp
        bnez    t0, fail
        csrr    t0, stvec
        la      t1, s_entry
        bne     t0, t1, fail
        csrr    t0, medeleg
        li      t1, 0xb100
        bne     t0, t1, fail
        li      t0, 0x100000
        li      t1, 0x5555                # pass: exit 0
        sw      t1, 0(t0)
1:      j       1b
fail:   li      t0, 0x100000
        li      t1, 0x13333               # fail: exit 1
        sw      t1, 0(t0)
1:      j       1b
```
medeleg/mideleg are WARL: write ones and read back to find which bits stick [S9]. Delegated interrupts are masked while in M [S9].

## 8. Timer interrupts (CLINT on virt)

`mtime` and `mtimecmp` are memory-mapped 64-bit; MTIP is pending while mtime >= mtimecmp (unsigned) and stays posted until mtimecmp > mtime; clear by writing mtimecmp, not mip; RV64 naturally aligned 64-bit accesses are atomic; spurious timer interrupts are possible [S17]. On QEMU virt (SiFive CLINT layout, TCG): CLINT base 0x2000000, mtimecmp(hart h) = 0x2004000 + 8*h, mtime = 0x200bff8, timebase 10 MHz [S26][S29][S43] (derived: base + 0x4000 SWI size + 0x0 / + 0x7ff8; stride 8 bytes per hart [S43]; this is the default path, and it is the same with `aclint=on` and the default `aia=none`; with `aclint=on,aia=aplic-imsic` the MTIMER sits at the CLINT base instead [S26]).

To arm it: `ld` mtime, add the delta, `sd` the sum to mtimecmp as one 64-bit store [S17], then `li t0, 1<<7; csrs mie, t0` (MTIE; `csrs mie, 1<<7` is rejected: "improper CSRxI immediate (128)" [E]) and `csrsi mstatus, 1<<3` (MIE); in the handler write a new mtimecmp. Same shape as the PLIC init in 8.1 (run there). On QEMU 8.2.2 mtimecmp is 0 after reset, so MTIP is pending from the start: write mtimecmp before setting MTIE [E] (checked at reset by the section 7 driver, which then uses this sequence).

### 8.1 External interrupts: PLIC on virt

Sources are numbered from 1 (ID 0 = "no interrupt"); priority 0 = never interrupt; a source reaches a context only if its priority is greater than the context's threshold; ties go to the lowest ID [S54]. Registers are 32-bit, accessed with `lw`/`sw` [S54]; QEMU's PLIC accepts only 4-byte accesses [S55]. On virt (the PLIC exists with the default `aia=none`; `aia=aplic*` replaces it [S57][S26]): base 0x0c000000 [S26], 96 interrupt IDs (0..95; 0 = none), so sources 1..95: the QEMU 8.2.2 DTB says `riscv,ndev` = 0x5f (95), and priority[95] keeps a written 1 while priority[96] reads back 0 [E] (auditor's `plic` test, re-run); priorities 0..7, UART0 = source 10, virtio-mmio = 1..8 [S42][S26][S55]. Offsets from the base [S54][S42]:

| Register | Address |
|---|---|
| priority(src) | base + 4*src |
| pending(src), read-only | base + 0x1000 + 4*(src/32), bit src%32 |
| enable(ctx, src) | base + 0x2000 + 0x80*ctx + 4*(src/32), bit src%32 |
| threshold(ctx) | base + 0x200000 + 0x1000*ctx |
| claim (read) / complete (write) | base + 0x200004 + 0x1000*ctx |

Context numbering is platform-defined [S54]. QEMU virt (default single socket; with `-smp sockets=N` each socket gets its own PLIC at base + socket*size, contexts counted within the socket [S26]) builds the PLIC from a hart-config string, "MS" per hart ("M" if the hart has no S extension), and numbers contexts in string order: hart h = M context 2h, S context 2h+1 (M-only: h) [S27][S55]. Hart 0 uses context 0 (M) and 1 (S).

Sequence for one external interrupt [S54]:
1. `priority[src]` >= 1; set the source's bit in `enable[ctx]`; set `threshold[ctx]` (0 lets every priority >= 1 through).
2. Enable at the hart: `mie.MEIE` (bit 11) and `mstatus.MIE`; S-mode twins `sie.SEIE` (bit 9) and `sstatus.SIE` (bit 1), with SEI delegated in `mideleg` (section 7) [S8][S54].
3. On the trap (interrupt cause 11 / 9) read `claim`: it returns the highest-priority pending enabled ID and clears its pending bit; 0 = none. In the spec a claim is legal at any time and ignores the threshold [S54]; QEMU's claim does apply it (only IDs with priority > threshold are returned) [S55].
4. Service the device and deassert it there, then write the same ID to `complete`: the gateway forwards nothing more from that source until then, and a level source still asserted interrupts again. Looping claim until 0 handles several sources per trap.

Immediates checked in `objdump -d` [E] (priority at 0xc000028, enable word 0xc002000 = 0x400, threshold 0xc200000, mie 0x800, claim 0xc200004). Run on QEMU 8.2.2 by the block's driver [E]: with UART0's THR-empty interrupt enabled (IER = 2), the trap has mcause 0x800000000000000b, `irq_external` claims ID 10, and MEIP is clear after the complete; with threshold 7 instead of 0, or enable written for context 1 instead of 0, it exits 1. `irq_external` is what the section 6 `irq_dispatch` calls when mcause is interrupt 11:

```asm
# check: system exit=0
# ---- driver (M): init the PLIC, make UART0 raise its THR-empty interrupt, wait for irq_external
        .option norelax                   # gp is not set up here: no gp-relative la
        .globl  _start
_start: la      sp, stack_top
        la      t0, m_trap
        csrw    mtvec, t0
        jal     ra, plic_init_m           # the example: priority, enable, threshold, MEIE, MIE
        li      t0, 0x10000000
        li      t1, 2
        sb      t1, 1(t0)                 # UART IER = ETBEI: THR empty raises source 10
        li      s2, 100000
1:      ld      t0, got_id
        bnez    t0, 2f
        addi    s2, s2, -1
        bnez    s2, 1b
2:      csrci   mstatus, 1<<3
        ld      t0, got_id
        li      t1, 10
        bne     t0, t1, fail              # irq_external claimed source 10
        ld      t0, got_cause
        li      t1, -1
        slli    t1, t1, 63
        ori     t1, t1, 11
        bne     t0, t1, fail              # mcause = machine external interrupt
        csrr    t0, mip
        li      t1, 1<<11
        and     t0, t0, t1
        bnez    t0, fail                  # MEIP clear after complete
        li      t0, 0x100000
        li      t1, 0x5555                # pass: exit 0
        sw      t1, 0(t0)
3:      j       3b
        .balign 4
m_trap: addi    sp, sp, -16
        sd      ra, 8(sp)
        csrr    t0, mcause
        la      t1, got_cause
        sd      t0, 0(t1)
        bgez    t0, fail                  # an exception: fail
        jal     ra, irq_external
        ld      ra, 8(sp)
        addi    sp, sp, 16
        mret
# ---- the example
        .equ    PLIC,      0x0c000000
        .equ    UART0_IRQ, 10
plic_init_m:                              # virt, hart 0 M-mode = context 0 (S-mode: ctx 1)
        li      t0, PLIC + 4*UART0_IRQ
        li      t1, 7
        sw      t1, 0(t0)                 # priority[10] = 7 (max on virt)
        li      t0, PLIC + 0x2000 + 0x80*0 + 4*(UART0_IRQ/32)
        li      t1, 1<<(UART0_IRQ%32)
        sw      t1, 0(t0)                 # enable[ctx 0] bit 10
        li      t0, PLIC + 0x200000 + 0x1000*0
        sw      zero, 0(t0)               # threshold[ctx 0] = 0
        li      t0, 1<<11
        csrs    mie, t0                   # MEIE
        csrsi   mstatus, 1<<3             # MIE
        ret
irq_external:
        addi    sp, sp, -32
        sd      ra, 24(sp)
        sd      s0, 16(sp)
        sd      s1, 8(sp)
        li      s0, PLIC + 0x200004 + 0x1000*0   # claim/complete, ctx 0
1:      lw      s1, 0(s0)                 # claim
        beqz    s1, 2f                    # 0: nothing pending
        mv      a0, s1
        jal     ra, device_isr            # a0 = source ID; must deassert the device
        sw      s1, 0(s0)                 # complete: same ID, after servicing
        j       1b
2:      ld      ra, 24(sp)
        ld      s0, 16(sp)
        ld      s1, 8(sp)
        addi    sp, sp, 32
        ret
# ---- driver: test body for device_isr: record the ID, deassert the UART (IER = 0)
device_isr:
        la      t0, got_id
        sd      a0, 0(t0)
        li      t0, 0x10000000
        sb      zero, 1(t0)
        ret
fail:   li      t0, 0x100000
        li      t1, 0x13333               # fail: exit 1
        sw      t1, 0(t0)
1:      j       1b
        .data
        .balign 8
got_id:    .dword 0
got_cause: .dword 0
        .bss
        .balign 16
        .space  1024
stack_top:
```

## 9. PMP

Per-hart, M-only CSRs; up to 64 entries (0, 16 or 64 implemented), one 8-bit cfg + one address register each; RV64 packs 8 cfgs per pmpcfg and only even pmpcfg numbers exist. cfg bits: R0 W1 X2 A4:3 (0 OFF, 1 TOR, 2 NA4, 3 NAPOT) L7 [S39]; R=0,W=1 reserved. pmpaddr holds address bits 55:2. QEMU 8.2.2 does not mask the unimplemented upper bits: after `li t0, -1; csrw pmpaddr0, t0`, `csrr` reads back 0xffffffffffffffff [E] (M-mode program run with `-bios none`), so read-back does not show the implemented width there. Lowest-numbered matching entry decides; it must match every byte of the access. Checks apply to S/U (and to M only for locked entries, or MPRV with MPP=S/U); with no match, M succeeds and S/U fail if any PMP entry is implemented. L locks the entry until reset. After changing PMP, run `sfence.vma zero, zero` when paging exists [S12]. NAPOT with pmpaddr=all-ones covers the whole space (`li t0, -1; csrw pmpaddr0, t0; li t0, 0x1f; csrw pmpcfg0, t0`, section 7; `csrw pmpaddr0, -1` does not assemble because the immediate form of `csrw` is `csrwi` and only takes 0..31 [E]) [S12].

## 10. Paging: satp, Sv39/Sv48, sfence.vma

`satp` RV64: MODE 63:60, ASID 59:44 (up to 16 bits, may be 0), PPN 43:0 (root table address >> 12) [S13][S48]. MODE: 0 Bare, 8 Sv39, 9 Sv48, 10 Sv57; writing an unsupported MODE is ignored entirely (probe by read-back); Bare requires the other fields = 0 [S13]. `satp` is active when the effective privilege is S or U; M-mode loads/stores are translated only with MPRV=1 and MPP<M, fetches never [S13][S16][S4].

| | Sv39 | Sv48 |
|---|---|---|
| VA bits | 39, bits 63:39 must equal bit 38 | 48, bits 63:48 must equal bit 47 |
| Levels | 3 (VPN[2:0], 9 bits each) | 4 |
| Leaf sizes | 4 KiB, 2 MiB, 1 GiB | + 512 GiB |
| PTE | 8 bytes, 512 per 4 KiB table | same |

Sv48 hardware must also support Sv39 [S13]. Non-canonical VA gives a page fault [S13]. PTE bits: V0 R1 W2 X3 U4 G5 A6 D7 RSW 9:8, PPN 53:10 (PPN[0] 18:10, PPN[1] 27:19, PPN[2] 53:28), bits 60:54 reserved-zero, PBMT 62:61 (Svpbmt), N 63 (Svnapot); without the extension, 63 and 62:61 must be zero or the access page-faults [S35][S40] (positions are the bit-number labels in the figure source, which also gives PPN[2]=53:28 as 26 bits). R=W=X=0 means pointer to next level; W without R is reserved; any level may be a leaf, aligned to its size [S13][S35]. With Svade (no hardware A/D update) an access to a page with A=0, or a write with D=0, faults: set A and D in bare-metal PTEs [S35].

`satp` write does not order page-table stores or flush translations; use `sfence.vma` (rs1=x0, rs2=x0 = all addresses, all ASIDs; local hart only; other harts need IPI + their own fence) [S13][S14].

```asm
# check: system exit=0 stdout="S-mode, Sv39 on\n"
# ---- driver (M): open PMP, call enable_sv39, check satp, drop to S
        .option norelax                   # gp is not set up here: no gp-relative la
        .globl  _start
_start: la      sp, stack_top
        la      t0, m_trap
        csrw    mtvec, t0
        li      t0, -1
        csrw    pmpaddr0, t0
        li      t0, 0x1f
        csrw    pmpcfg0, t0
        jal     ra, enable_sv39           # the example; M-mode itself is not translated
        la      t0, root_pt
        srli    t0, t0, 12
        li      t1, 8
        slli    t1, t1, 60
        or      t0, t0, t1
        csrr    t1, satp
        bne     t0, t1, fail              # satp = Sv39 | root PPN (QEMU keeps a supported MODE)
        la      t0, s_code
        csrw    mepc, t0
        li      t0, 3<<11
        csrc    mstatus, t0
        li      t0, 1<<11                 # MPP = S
        csrs    mstatus, t0
        mret
# ---- driver (S): fetch, load and UART store go through the identity map; then touch an unmapped VA
s_code: la      a0, msg
        li      t2, 0x10000000            # UART0, in the gigapage at VA 0
1:      lbu     t3, 0(a0)
        beqz    t3, 3f
2:      lbu     t4, 5(t2)
        andi    t4, t4, 0x20
        beqz    t4, 2b
        sb      t3, 0(t2)
        addi    a0, a0, 1
        j       1b
3:      li      t0, 0x40000000            # VPN[2] = 1: no PTE (PCIe MMIO in PA, unmapped in VA)
unmapped:
        ld      t1, 0(t0)                 # load page fault (13) to M: proves translation is on
        j       fail
        .balign 4
m_trap: csrr    t0, mcause
        li      t1, 13
        bne     t0, t1, fail
        csrr    t0, mtval
        li      t1, 0x40000000
        bne     t0, t1, fail              # mtval = faulting VA
        csrr    t0, mepc
        la      t1, unmapped
        bne     t0, t1, fail
        li      t0, 0x100000
        li      t1, 0x5555                # pass: exit 0
        sw      t1, 0(t0)
1:      j       1b
fail:   li      t0, 0x100000
        li      t1, 0x13333               # fail: exit 1
        sw      t1, 0(t0)
1:      j       1b
        .section .rodata
msg:    .asciz  "S-mode, Sv39 on\n"
        .bss
        .balign 16
        .space  512
stack_top:
# ---- the example
        .equ    PTE_V, 1<<0
        .equ    PTE_R, 1<<1
        .equ    PTE_W, 1<<2
        .equ    PTE_X, 1<<3
        .equ    PTE_A, 1<<6
        .equ    PTE_D, 1<<7
        .section .bss.pgtbl, "aw", @nobits
        .balign 4096
root_pt: .space 4096
        .text
enable_sv39:                              # identity map, 1 GiB gigapages: 0..1GiB (UART/CLINT/PLIC), 0x80000000..0xbfffffff (RAM)
        la      t0, root_pt
        li      t1, PTE_V|PTE_R|PTE_W|PTE_A|PTE_D                      # PA 0, VPN[2]=0: MMIO, no X
        sd      t1, 0*8(t0)
        li      t1, ((0x80000000>>12)<<10)|PTE_V|PTE_R|PTE_W|PTE_X|PTE_A|PTE_D  # VPN[2]=2: RAM
        sd      t1, 2*8(t0)               # index = (0x80000000>>30)&0x1ff = 2
        srli    t0, t0, 12                # PPN
        li      t2, 8
        slli    t2, t2, 60                # MODE = Sv39
        or      t0, t0, t2
        sfence.vma zero, zero
        csrw    satp, t0
        sfence.vma zero, zero
        ret
```
Run on QEMU 8.2.2 by the block's driver [E]: satp reads back Sv39 | root PPN, S-mode runs and prints through the identity map (UART in the gigapage at VA 0), and a load from the unmapped VA 0x40000000 gives mcause 13 with mtval = 0x40000000; without the RAM PTE's X bit, or with the `slli t2, t2, 60` shift set to 0, it exits 1. Arithmetic of the PTE (0x200000cf for 0x80000000 RWXAD, PPN[2] = 2), satp, VPN index (low and high half), vector offset and mcause decode, executed in user mode [E]; mutating any constant (0xcf, MODE 8, the 0x1ff mask, 0x1c, the sign test, the shift amounts) makes it exit 1:

```asm
# check: run exit=0
        .macro  expect r, v
        li      a6, \v
        bne     \r, a6, fail
        .endm
        .globl _start
_start:
        li      t0, 0x80000000
        srli    t1, t0, 12
        slli    t1, t1, 10
        ori     t1, t1, 0xcf              # V R W X A D
        expect  t1, 0x200000cf
        li      t3, 0x80400000            # satp for root at 0x80400000
        srli    t3, t3, 12
        li      t4, 8
        slli    t4, t4, 60                # MODE = Sv39
        or      t3, t3, t4
        expect  t3, 0x8000000000080400
        srli    t6, t0, 30                # Sv39 VPN[2] of 0x80000000
        andi    t6, t6, 0x1ff
        expect  t6, 2
        li      a0, -0x40000000           # 0xffffffffc0000000, canonical high-half Sv39 VA
        srli    t6, a0, 30
        andi    t6, t6, 0x1ff             # the 9-bit mask matters here (0x1ff, not 0x3ffffffff)
        expect  t6, 0x1ff
        srli    t6, t1, 28                # PPN[2] = PTE bits 53:28; PA 0x80000000 -> 2
        expect  t6, 2
        li      a1, 7                     # MTI cause -> vectored slot offset
        slli    a1, a1, 2
        expect  a1, 0x1c
        li      a3, -1
        slli    a3, a3, 63
        ori     a3, a3, 7                 # mcause: interrupt bit | 7
        bgez    a3, fail                  # sign = interrupt
        slli    a4, a3, 1
        srli    a4, a4, 1                 # strip interrupt bit
        expect  a4, 7
        li      a0, 0
        j       done
fail:   li      a0, 1
done:   li      a7, 93                    # exit
        ecall
```

## 11. SBI

S-mode calls the SEE (OpenSBI = M-mode firmware) with `ecall`: `a7`=EID, `a6`=FID, `a0..a5` args; returns `a0`=error, `a1`=value; every other register is preserved. EID/FID are signed 32-bit [S19]. Unsupported EID/FID returns SBI_ERR_NOT_SUPPORTED (-2) [S19]. Errors [S19]: 0 SUCCESS, -1 FAILED, -2 NOT_SUPPORTED, -3 INVALID_PARAM, -4 DENIED, -5 INVALID_ADDRESS, -6 ALREADY_AVAILABLE, -7 ALREADY_STARTED, -8 ALREADY_STOPPED, -9 NO_SHMEM, -10 INVALID_STATE, -11 BAD_RANGE, -12 TIMEOUT, -13 IO, -14 DENIED_LOCKED.

| Extension | EID | FID: function |
|---|---|---|
| Base | 0x10 | 0 get_spec_version, 1 get_impl_id, 2 get_impl_version, 3 probe_extension(eid), 4 mvendorid, 5 marchid, 6 mimpid [S20] |
| TIME | 0x54494D45 | 0 set_timer(stime_value absolute; -1 = never) [S23] |
| DBCN | 0x4442434E | 0 write(num_bytes, base_lo, base_hi) non-blocking, 1 read, 2 write_byte(byte) blocking [S22] |
| SRST | 0x53525354 | 0 system_reset(type, reason): type 0 shutdown, 1 cold, 2 warm [S41] |
| HSM | 0x48534D | 0 hart_start, 1 hart_stop, 2 hart_get_status, 3 hart_suspend [S36] |
| Legacy | 0x00-0x08 | a6 ignored, only a0 returned/clobbered, deprecated: 0 set_timer, 1 console_putchar, 2 console_getchar, 3 clear_ipi, 4 send_ipi, 5 remote_fence_i, 6 remote_sfence_vma, 7 remote_sfence_vma_asid, 8 shutdown [S21] |

ASCII check: "DBCN"=0x4442434e, "TIME"=0x54494d45, "SRST"=0x53525354 [E] (python `int.from_bytes`). DBCN takes a physical address range, passed as two XLEN halves (hi=0 on RV64); a partial or zero write is possible [S22]. DBCN supersedes legacy putchar/getchar [S22]. Probe before use: `sbi_probe_extension` returns 0 when absent [S20]. `sbi_system_reset` does not return on success [S41]. The block below needs OpenSBI in M-mode, so it is not a `system` check; it was run [E] inside an S-mode payload linked at 0x80200000 under the default firmware of QEMU 8.2.2 (OpenSBI v1.3), with `qemu-system-riscv64 -machine virt -nographic -kernel sbi.elf` (auditor's `sbi` test, re-run): `sbi_probe` gave 1 for DBCN, TIME and SRST and 0 for 0x12345678, an unknown EID gave -2, impl_id 1 and impl_version 0x10003, `sbi_write` printed its 17 bytes and returned error 0 and 17, and `sbi_shutdown` ended QEMU with exit status 0.

```asm
# check: assemble
        .macro  sbi eid, fid
        li      a7, \eid
        li      a6, \fid
        ecall
        .endm
sbi_probe:                                # a0 = EID -> a0 = value (0 = absent)
        sbi     0x10, 3                   # Base: probe_extension
        mv      a0, a1
        ret
sbi_write:                                # a0 = phys ptr, a1 = len -> a0 = error, a1 = bytes written
        mv      t0, a0
        mv      a0, a1                    # num_bytes
        mv      a1, t0                    # base_addr_lo
        li      a2, 0                     # base_addr_hi
        sbi     0x4442434E, 0             # DBCN: write
        ret
sbi_shutdown:
        li      a0, 0                     # reset_type: shutdown
        li      a1, 0                     # reason: none
        sbi     0x53525354, 0             # SRST: system_reset
1:      wfi
        j       1b
```

## 12. Booting on QEMU virt

`-bios` options: default = bundled OpenSBI; `none` = no firmware, you load everything; `<file>` = custom firmware [S25]. Devices: CLINT, PLIC, NS16550 UARTs, SiFive test device, virtio-mmio x8, PCIe, fw_cfg, flash (the QEMU 8.2.2 DTB also has a Goldfish RTC, `google,goldfish-rtc`, at 0x101000, IRQ 11 [E]); `virt` generates a DTB and passes it to the guest, which should discover devices from it [S24].

| Region | Base | Size |
|---|---|---|
| MROM (QEMU reset vector) | 0x1000 | 0xf000 |
| SiFive test (finisher) | 0x100000 | 0x1000 |
| CLINT | 0x2000000 | 0x10000 |
| PLIC | 0xc000000 | 0x600000 (8.2.2 DTB [E]) |
| UART0 (NS16550, IRQ 10) | 0x10000000 | 0x100 |
| virtio-mmio 0..7 | 0x10001000 | 0x1000 each |
| fw_cfg | 0x10100000 | 0x18 |
| pflash | 0x20000000 | 0x4000000 (two 32 MiB banks in the 8.2.2 DTB [E]) |
| PCIe ECAM / MMIO | 0x30000000 / 0x40000000 | |
| DRAM (size from `-m`) | **0x80000000** | |

[S26][S42] (QEMU master `virt_memmap`; UART0 IRQ from `virt.h`). Do not hardcode in portable code: parse the DTB (a1).

**`-bios none -kernel prog.elf`:** reset code in MROM sets `a0`=mhartid, `a1`=DTB address (the data word at offset 32) and jumps to start_addr (the word at offset 24), which stays DRAM base **0x80000000** when no firmware is loaded [S26][S27]. Exception: with `-bios none` and a pflash0 image supplied, start_addr becomes the flash base 0x20000000 [S26]. The ELF is loaded with each PT_LOAD at its PhysAddr (p_paddr), memsz beyond filesz is zero-filled by QEMU [S50]; the ELF entry point and the lowest load address do not decide where execution starts, they only go into the fw_dynamic info (next_addr = lowest load address) that firmware would read [S27]. So link `_start` as the first byte of the lowest LOAD segment at 0x80000000. You start in M-mode [S18]. Every hart gets the same `resetvec` and so runs the same code; park all but one via `mhartid` [S27][S37].

**Default OpenSBI:** OpenSBI is built for 0x80000000 in QEMU's debug recipe (`FW_TEXT_START=0x80000000`) [S45]; for a raw `-kernel` image QEMU picks the firmware end rounded up to 2 MiB (RV64). On QEMU 8.2.2 [E] the bundled `opensbi-riscv64-generic-fw_dynamic.bin` (OpenSBI v1.3) is 269440 bytes (0x41c80), so it ends at 0x80041c80 and a raw kernel goes to 0x80200000: the section 11 payload as a raw `.bin` ran at 0x802001xx, and the OpenSBI banner printed "Domain0 Next Address      : 0x0000000080200000", "Next Arg1 ... 0x0000000087e00000" and "Next Mode ... S-mode"; the payload got a0 = 0, a1 = 0x87e00000, and the fw_dynamic info it passes says next mode = S, next addr = the kernel's lowest load address (an ELF keeps its own addresses) [S27]. OpenSBI itself expects `a0`=hartid, `a1`=DTB from the previous stage [S46], and enters the next stage in S-mode with `a0`=hartid, `a1`=next_arg1 [S32][S47]; fw_dynamic takes next_arg1 from the `a1` it was entered with, i.e. the DTB address [S51]. Link S-mode payloads at 0x80200000 (OpenSBI's generic RV64 FW_JUMP_OFFSET is 0x200000 above its 0x80000000 base and must be 2 MiB aligned [S49]), use SBI for timer/console/reset, do not touch M CSRs.

UART: NS16550 [S24], byte-wide registers [S30], mapped with regshift 0 so LSR is at +5 [S26]; LSR bit 5 (0x20) = THR empty [S30]. QEMU's model resets with LSR = TEMT|THRE and LCR = 0 (DLAB clear), and a write to offset 0 is transmitted at once, so no divisor or FIFO init is needed on QEMU [S30]; real 16550 hardware does need its own init (unverified here). Exit QEMU from the guest: write to 0x100000 the value 0x5555 (pass), 0x3333 (fail), 0x7777 (reset); the upper 16 bits carry a code passed to the shutdown request [S28][S44]. That code becomes QEMU's exit status, so a bare 0x3333 (code 0) exits with status 0, the same as pass: on QEMU 8.2.2, 0x5555 gave exit 0, 0x3333 gave 0, 0x73333 gave 7 [E]. For failure write `(code << 16) | 0x3333` with code != 0 (the blocks here use 0x13333). The shutdown is asynchronous: the hart keeps running after the store, and a later finisher write wins (0x5555 followed by 0x23333 exited 2 [E]), so park in a loop right after the store.

```text
$ qemu-system-riscv64 -machine virt -nographic -bios none -kernel hello.elf [-gdb tcp::1234 -S]   # -S waits for gdb
$ gdb-multiarch hello.elf -ex 'target remote localhost:1234'                                      # attach [S45]
```

Linker script skeleton:

```text
OUTPUT_ARCH(riscv)
ENTRY(_start)
MEMORY { RAM (rwx) : ORIGIN = 0x80000000, LENGTH = 128M }
PHDRS { text PT_LOAD FLAGS(5); data PT_LOAD FLAGS(6); }
SECTIONS {
  .text   : { *(.text.init) *(.text .text.*) } > RAM :text
  .rodata : { *(.rodata .rodata.*) } > RAM :text
  .data   : ALIGN(8) { *(.data .data.*) } > RAM :data
  .bss    : ALIGN(8) { _bss_start = .; *(.bss .bss.* COMMON) . = ALIGN(8); _bss_end = .; } > RAM :data
  .stack (NOLOAD) : ALIGN(16) { . += 16K; _stack_top = .; . += 4K; _trap_stack_top = .; } > RAM :data
}
```

Minimal M-mode program (parks other harts, zeroes bss, sets mtvec and mscratch, prints, exits through the finisher):

```asm
# check: system exit=0 stdout="hello from M-mode\n"
        .section .text.init, "ax"
        .globl  _start
_start:
        csrr    t0, mhartid
        bnez    t0, park                  # hart 0 only
        la      sp, _stack_top
        la      t0, _trap_stack_top
        csrw    mscratch, t0              # for the section 6 handler
        la      t0, _bss_start
        la      t1, _bss_end
1:      bgeu    t0, t1, 2f
        sd      zero, 0(t0)
        addi    t0, t0, 8
        j       1b
2:      la      t0, trap_entry
        csrw    mtvec, t0                 # Direct
        la      a0, msg
        jal     ra, puts
        li      t0, 0x100000
        li      t1, 0x5555                # FINISHER_PASS
        sw      t1, 0(t0)
park:   wfi
        j       park
puts:                                     # a0 = NUL-terminated string
        li      t2, 0x10000000            # UART0
1:      lbu     t3, 0(a0)
        beqz    t3, 3f
2:      lbu     t4, 5(t2)                 # LSR
        andi    t4, t4, 0x20              # THRE
        beqz    t4, 2b
        sb      t3, 0(t2)
        addi    a0, a0, 1
        j       1b
3:      ret
        .balign 4
trap_entry:                               # replace with the section 6 handler
        li      t0, 0x100000
        li      t1, 0x13333               # FINISHER_FAIL, code 1 (a bare 0x3333 is code 0: exit status 0)
        sw      t1, 0(t0)
1:      wfi
        j       1b
        .section .rodata
msg:    .asciz  "hello from M-mode\n"
# ---- driver: without the linker script, these weak defaults stand in for its symbols (the script overrides them)
        .weak   _bss_start, _bss_end, _stack_top, _trap_stack_top
        .set    _bss_start, 0x80100000
        .set    _bss_end, 0x80100040
        .set    _stack_top, 0x80110000
        .set    _trap_stack_top, 0x80111000
```

The block is run by the checker [E] (QEMU 8.2.2, `-bios none`, linked without the script: the weak `.set` lines stand in for the script's symbols; output "hello from M-mode", exit 0). Linked with the script it also printed that text and exited 0 as `hello.elf`, as raw `hello.bin` via `-kernel`, and with `-smp 4` (other harts park) [E]. Link check with that script (GNU as/ld 2.42; the script's symbols override the weak defaults) [E]: `riscv64-linux-gnu-as -march=rv64gc_zicsr -o hello.o hello.s && riscv64-linux-gnu-ld -T virt.ld -o hello.elf hello.o && riscv64-linux-gnu-readelf -lW hello.elf` gives Entry point 0x80000000 and two LOAD segments:

```text
  Type  Offset   VirtAddr           PhysAddr           FileSiz  MemSiz   Flg Align
  LOAD  0x001000 0x0000000080000000 0x0000000080000000 0x0000af 0x0000af R E 0x1000
  LOAD  0x0000b0 0x00000000800000b0 0x00000000800000b0 0x000000 0x005000 RW  0x1000
```

`nm` shows `_start` 0x80000000, `_stack_top` 0x800040b0, `_trap_stack_top` 0x800050b0. ld does not zero `.bss`; the program clears `_bss_start.._bss_end` itself. `.stack` is NOLOAD (no file bytes; it appears as MemSiz in the second LOAD). QEMU's ELF loader zero-fills memsz beyond filesz unless that would overlap another segment [S50], which is not true of real hardware or other loaders, so the code does not depend on it.

### 12.1 Raw images: objcopy -O binary, ELF vs raw in QEMU

`objcopy -O binary` produces "a memory dump of the contents of the input object file": symbols and relocations are discarded and the dump starts "at the load address of the lowest section copied" [S52]. The file has no entry point and no load address; byte 0 is the first instruction executed and the loader must be told where it goes. Run here on the `hello.elf` above [E]:

```text
$ riscv64-linux-gnu-objcopy -O binary hello.elf hello.bin
$ stat -c %s hello.bin       # 175 = 0xaf = 0x800000af - 0x80000000 = FileSiz of the first LOAD; NOBITS .bss/.stack add nothing
$ xxd -l 4 hello.bin         # f3 22 40 f1 -> 0xf14022f3 = csrr t0,mhartid, the first instruction of _start
```

Size check: file size = end of the last loaded section - load address of the first. A PROGBITS `.data` after `.rodata` is appended (adding one `.dword` gave 184 bytes: 175 + 1 alignment + 8), and gaps between loaded sections are filled with zeros (`--gap-fill val` changes the fill byte: 0xff showed up at byte 175; `--pad-to addr` extends the end) [S52][E], so a section placed far from the rest makes the file huge; `--pad-to 0x80001000` gave exactly 4096 bytes [E]. What qemu-system does with the file (QEMU source and docs; each row also run on QEMU 8.2.2 [E]: an ELF and the same program as raw `.bin` via `-kernel` both started at 0x80000000 with a0 = 0, a1 = 0x87e00000; the loader row is below; a pflash0 image built with `ld -Ttext=0x20000000` and `truncate -s 32M` started at 0x20000000, and a 16 MiB image was refused: "device requires 33554432 bytes, block backend provides 16777216 bytes"):

| Command | Behaviour |
|---|---|
| `-bios none -kernel x.elf` | ELF tried first; each segment goes to its physical address [S27][S50] |
| `-bios none -kernel x.bin` | not ELF, not uImage: loaded raw at `kernel_start_addr` = firmware end rounded up to 2 MiB (RV64) [S27][S26]; with no firmware that is DRAM base 0x80000000 |
| `-bios none -device loader,file=x.bin,addr=0x80000000,cpu-num=0` | `addr` required for raw images; `cpu-num` sets that CPU's PC to the load address; `force-raw=on` loads an ELF as raw [S53]; the PC goes straight to 0x80000000 and the MROM stub does not run, so a1 is 0, not the DTB (entry registers a0 = 0, a1 = 0) [E, QEMU 8.2.2] |
| `-bios none` + pflash0 image | execution starts at the flash base 0x20000000; pflash images must be exactly 32 MiB: `truncate -s 32M` [S26][S57] |

With `-bios none` the MROM reset code jumps to start_addr = 0x80000000 whatever the ELF entry says (section 12), so `_start` must be the first byte there. A raw image has lost its link addresses: link it for the address it is loaded at. With the default OpenSBI a raw `-kernel` image lands after the firmware at the next 2 MiB boundary instead [S27] (section 12, "Default OpenSBI").

## 13. Pitfalls

- **mepc after `ecall`/`ebreak` points at the instruction**, interrupts resume exactly (mepc = interrupted instruction [S5]); skipping +4 on an interrupt loses an instruction; with C enabled GNU as turns a plain `ebreak` into the 2-byte `c.ebreak` (`9002`), so `mepc+4` after an `ebreak` is wrong, use +2 or check the instruction length [S10][E].
- **All harts enter `_start`.** `-smp N` without parking = N harts on one stack [S27][S37]. Under OpenSBI the non-boot harts wait inside the firmware (`sbi_hsm_hart_wait`) until started with HSM `sbi_hart_start` [S47][S36].
- **mtvec low 2 bits are MODE:** a handler address that is only 2-byte aligned asks for a reserved mode (MODE >= 2) [S6]; OpenSBI's own comment says the result is implementation-defined (write ignored, or old mode kept) [S32]. Align handlers 4.
- **S-mode cannot use mtime/mtimecmp or M CSRs;** use SBI TIME (or Sstc `stimecmp` if enabled) [S23][S15]. SBI clobbers only a0/a1 (legacy: only a0); DBCN wants *physical* addresses [S19][S21][S22].
- **`.align` differs per target:** prefer `.p2align`/`.balign` [S34].

## 14. Further reading

- RISC-V ISA manual (privileged): https://github.com/riscv/riscv-isa-manual (sources under `src/priv/`: `csrs.adoc`, `machine.adoc`, `supervisor.adoc`, `insns.adoc`); SBI spec: https://github.com/riscv-non-isa/riscv-sbi-doc; PLIC spec: https://github.com/riscv/riscv-plic-spec
- QEMU virt: https://www.qemu.org/docs/master/system/riscv/virt.html; OpenSBI docs: https://github.com/riscv-software-src/opensbi/tree/master/docs
