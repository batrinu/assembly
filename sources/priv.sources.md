# Sources for privileged-and-bare-metal.md

Each entry: the exact URL the text came from, verbatim single-line quotes (fenced, so markup inside the quote is literal), and the claim it supports. Every quote was machine-checked as a substring of one line of the fetched file (fetched 2026-12-02). Raw `.adoc`/`.c`/`.h`/`.md`/`.edn` files are quoted as-is including AsciiDoc markup (`csr:mtvec[]`, `[#norm:...]#`); the two QEMU manual pages are raw HTML. ISA manual files live under `src/priv/` on `main`; the seed paths `src/priv-csrs.adoc`, `machine.adoc`, `supervisor.adoc`, `priv-insns.adoc` have moved to `src/priv/csrs.adoc`, `machine.adoc`, `supervisor.adoc`, `insns.adoc` (`modules/priv/pages/*` are symlinks to them). QEMU source quotes are from `master` at fetch time; the QEMU manual states version 11.1.92. S49-S51 and the extra quotes in S4, S10, S15, S16, S18, S26, S27, S30, S35, S36, S40, S48 were added in an adversarial re-check on 2026-12-02, which re-fetched every URL and re-matched all quotes (565). In a later revision (2026-12-02) S52-S57 (GNU objcopy manual page, QEMU generic-loader.rst, RISC-V PLIC spec, QEMU sifive_plic.c, Linux arch/riscv/kernel/entry.S, QEMU virt.rst) were added and extra quotes were appended to S26, S27 and S42 for sections 6.1, 8.1 and 12.1; every one of those quotes was machine-checked as a substring of one line of a freshly fetched file. The objcopy page (S52) is raw HTML of the current binutils manual.


## S1
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/intro.adoc

Quotes:
```text
|0 |`00` |User/Application |U
```
```text
|1 |`01` |Supervisor |S
```
```text
|3 |`11` |Machine |M
```
```text
|1 |M |Simple embedded systems
```
```text
|2 |M, U |Secure embedded systems
```
```text
|3 |M, S, U |Systems running Unix-like operating systems
```
```text
[#norm:m_mode_mandatory]#All hardware implementations must provide M-mode#
```

Supports: Privilege level encodings U=00, S=01, M=11; 10 reserved; M is mandatory; legal mode combinations M, M+U, M+S+U.

## S2
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/csrs.adoc

Quotes:
```text
[#norm:Zicsr_rw]#The top two bits (csr[11:10]) indicate whether the register is read/write (`00`,`01`, or `10`) or read-only (`11`).#
```
```text
[#norm:Zicsr_access]#The next two bits (csr[9:8]) encode the lowest privilege level that can access the CSR
```
```text
level, they are also accessible at all higher privilege levels.#
```
```text
|`0x300` |MRW |csr:mstatus[]
```
```text
|`0x302` |MRW |csr:medeleg[]
```
```text
|`0x305` |MRW |csr:mtvec[]
```
```text
|`0x341` |MRW |csr:mepc[]
```
```text
|`0x342` |MRW |csr:mcause[]
```
```text
|`0x3A0` |MRW |csr:pmpcfg0[]
```
```text
|`0x3B0` |MRW |csr:pmpaddr0[]
```
```text
|`0xF14` |MRO |csr:mhartid[]
```
```text
|`0x100` |SRW |csr:sstatus[]
```
```text
|`0x105` |SRW |csr:stvec[]
```
```text
|`0x14D` |SRW |csr:stimecmp[]
```
```text
|`0x180` |SRW |csr:satp[]
```

Supports: CSR address map and access-level encoding; the full 30-name cross-check against the assembler is in the doc ([E], work/csrcheck.sh parses this same table).

## S3
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/images/wavedrom/mstatusreg.edn

Quotes:
```text
{bits:  1, name: 'SIE'},
```
```text
{bits:  1, name: 'MIE'},
```
```text
{bits:  1, name: 'SPIE'},
```
```text
{bits:  1, name: 'UBE'},
```
```text
{bits:  1, name: 'MPIE'},
```
```text
{bits:  1, name: 'SPP'},
```
```text
{bits:  2, name: 'VS[1:0]'},
```
```text
{bits:  2, name: 'MPP[1:0]'},
```
```text
{bits:  2, name: 'FS[1:0]'},
```
```text
{bits:  2, name: 'XS[1:0]'},
```
```text
{bits:  1, name: 'MPRV'},
```
```text
{bits:  1, name: 'SUM'},
```
```text
{bits:  1, name: 'MXR'},
```
```text
{bits:  1, name: 'TVM'},
```
```text
{bits:  1, name: 'TW'},
```
```text
{bits:  1, name: 'TSR'},
```
```text
{bits:  1, name: 'SPELP'},
```
```text
{bits:  1, name: 'SDT'},
```
```text
{bits:  2, name: 'UXL[1:0]'},
```
```text
{bits:  2, name: 'SXL[1:0]'},
```
```text
{bits:  1, name: 'GVA'},
```
```text
{bits:  1, name: 'MPV'},
```
```text
{bits:  1, name: 'MPELP'},
```
```text
{bits:  1, name: 'MDT'},
```
```text
{bits:  1, name: 'SD'},
```

Supports: Field order and widths of RV64 mstatus (LSB first, WPRI gaps included); the bit positions in the doc are the running sum of these widths (SIE 1, MIE 3, SPIE 5, MPIE 7, SPP 8, VS 10:9, MPP 12:11, FS 14:13, XS 16:15, MPRV 17, SUM 18, MXR 19, TVM 20, TW 21, TSR 22, SPELP 23, SDT 24, UXL 33:32, SXL 35:34, GVA 38, MPV 39, MPELP 41, MDT 42, SD 63). Derived, not stated as numbers on the page.

## S4
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
into privilege mode _x_, __x__PIE is set to the value of __x__IE; __x__IE is
```
```text
set to 0; and __x__PP is set to _y_.#
```
```text
[#norm:mstatus_xret_op]#When executing an __x__RET instruction, supposing
```
```text
__x__PP holds the value _y_, __x__IE is set to __x__PIE; the privilege mode is
```
```text
changed to _y_; __x__PIE is set to 1; and __x__PP is set to the
```
```text
least-privileged supported mode (U if U-mode is implemented, else M). If
```
```text
__y__{ne}M, __x__RET also sets csr::[mprv]=0.#
```
```text
Trap handlers must be designed to neither enable interrupts nor cause exceptions
```
```text
[#norm:mstatus_mprv_inst_xlat_op]#Instruction address-translation and protection are unaffected by the
```
```text
[#norm:mstatus_mdt_rst]#Upon reset, the csr::[mdt] field is set to 1.#
```
```text
[#norm:mstatus_mie_set_mdt_0]#The csr::[mie] bit can only be set to 1 by an
```
```text
explicit CSR write if the csr::[mdt] bit is already 0#
```
```text
[#norm:mstatus_mdt_clr_mret_sret]#The csr::[mdt] bit is set to 0.#
```
```text
[#norm:mstatus_mpp_sz]#csr::[mpp] is two bits wide# and [#norm:mstatus_spp_sz]#csr::[spp] is one bit wide.#
```

Supports: Trap pushes xPIE/xIE/xPP; xRET pops them and sets xPP to the least-privileged mode and MPRV=0 when leaving M; handlers must not fault or enable interrupts while saving state; MPRV does not affect instruction fetch. With Smdbltrp: MDT resets to 1, an explicit CSR write can set MIE only if MDT is already 0 (or the same RV64 write clears it), and mret clears MDT. MPP is 2 bits, SPP 1 bit.

## S5
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
[#norm:mepc_op]#When a trap is taken into M-mode, `mepc` is written with the virtual
```
```text
address of the instruction that was interrupted or that encountered the
```
```text
exception. Otherwise, `mepc` is never written by the implementation,
```
```text
[#norm:mcause_op]#When a trap is taken into
```
```text
caused the trap. Otherwise, `mcause` is never written by the
```
```text
[#norm:mcause_intr_op]#The Interrupt bit in the `mcause` register is set if the trap was
```
```text
[#norm:mtval_op]#When a trap is taken into M-mode,
```
```text
information to assist software in handling the trap. Otherwise, `mtval`
```
```text
[#norm:mtval_per_exc_behavior]#The hardware platform will specify which exceptions
```
```text
[#norm:mtval_vaddr_wr_faulting_addr]#If `mtval` is written with a nonzero value when a breakpoint,
```
```text
address-misaligned, access-fault, page-fault, or hardware-error exception
```
```text
[#norm:mtval_instr_bits_lead_in]#The `mtval` register can optionally also be used to return the faulting
```
```text
[#norm:mtval_ill_instr_exc_in_low_bits]#On an illegal-instruction exception, the instruction
```
```text
[#norm:mtval_other_traps_zero]#For other traps, `mtval` is set to zero#, but a future standard may
```

Supports: On a trap into M, mepc/mcause/mtval are written (and only then); mtval content rules.

## S6
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
[#norm:mtvec_sz_warl_acc]#The csr:mtvec[] register is an MXLEN-bit *WARL* read/write register that holds
```
```text
[#norm:mtvec_base_align_4b]#The value in the csr::[base] field must
```
```text
always be aligned on a 4-byte boundary#, and
```
```text
[#norm:mtvec_base_align_func_mode]#the csr::[mode] setting may impose
```
```text
|0 |Direct |All traps set `pc` to csr::[base].
```
```text
|1 |Vectored |Asynchronous interrupts set `pc` to csr::[base]+4{times}cause.
```
```text
|{ge}2 |-- |_Reserved_
```
```text
[#norm:mtvec_mode_vectored_op]#When csr::[mode]=Vectored, all synchronous exceptions into machine mode cause
```
```text
cause the `pc` to be set to the address in the csr::[base] field plus four
```
```text
times the interrupt cause number.#
```
```text
For example, a machine-mode timer interrupt (see <<norm:mcause_exccode_enc_img>>) causes the `pc` to be set to csr::[base]+`0x1c`.
```
```text
modes. In particular, csr::[mode]=Vectored may have stricter alignment
```
```text
Note that the CSR contains only bits XLEN-1 through 2 of the address csr::[base].
```

Supports: mtvec layout, WARL, 4-byte aligned BASE, Direct/Vectored semantics (sync exceptions at BASE, interrupts at BASE+4*cause, MTI = +0x1c), possibly stricter alignment in Vectored.

## S7
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
[#norm:mcause_exccode_wlrl]#The Exception Code is a *WLRL* field, so is only guaranteed to hold supported exception codes.#
```
```text
Interrupts can be separated from other traps with a single branch on the
```
```text
sign of the `mcause` register value. A shift left can remove the
```
```text
|_Reserved_ +
```
```text
Supervisor software interrupt +
```
```text
Machine software interrupt
```
```text
Supervisor timer interrupt +
```
```text
Machine timer interrupt
```
```text
Supervisor external interrupt +
```
```text
Machine external interrupt
```
```text
|12 +
```
```text
13 +
```
```text
14-15 +
```
```text
{ge}16
```
```text
Counter-overflow interrupt +
```
```text
_Designated for platform use_
```
```text
Instruction address misaligned +
```
```text
Instruction access fault +
```
```text
Illegal instruction +
```
```text
Breakpoint +
```
```text
Load address misaligned +
```
```text
Load access fault +
```
```text
Store/AMO address misaligned +
```
```text
Store/AMO access fault +
```
```text
Environment call from U-mode +
```
```text
Environment call from S-mode +
```
```text
Environment call from M-mode +
```
```text
Instruction page fault +
```
```text
Load page fault +
```
```text
Store/AMO page fault +
```
```text
Double trap +
```
```text
Software check +
```
```text
Hardware error +
```
```text
24-31 +
```
```text
48-63 +
```

Supports: mcause encodings (the code of each description is its position in the table's parallel code column: 0..3, 4..7, 8..11, 12..16+ for interrupts; 0..19 for exceptions), reserved/custom ranges, sign-test trick.

## S8
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
[#norm:mip_mie_enc_txt]#Interrupt cause number _i_ (as reported in CSR csr:mcause[],
```
```text
Bits 15:0 are allocated to standard interrupt causes only, while
```
```text
bits 16 and above are designated for platform use.#
```
```text
[#norm:intr_mip_mie_op]#An interrupt _i_ will trap to M-mode (causing the privilege mode to
```
```text
current privilege mode is M and the csr::[mie] bit in the csr:mstatus[] register is
```
```text
set, or the current privilege mode has less privilege than M-mode;
```
```text
(b) bit _i_ is set in both csr:mip[] and csr:mie[]; and (c) if register
```
```text
csr:mideleg[] exists, bit _i_ is not set in csr:mideleg[].#
```
```text
[#norm:mip_meip_rdonly]#csr::[meip] is read-only in csr:mip[], and is set and cleared by a platform-specific
```
```text
[#norm:mip_mtip_rdonly]#csr::[mtip] is read-only in the csr:mip[] register, and is cleared by writing to
```
```text
[#norm:mip_msip_rdonly]#csr::[msip] is read-only in csr:mip[], and is written by accesses to memory-mapped control
```
```text
[#norm:mip_meip_mie_meie_op]#Bits csr:mip[meip] and csr:mie[meie] are the interrupt-pending and
```
```text
[#norm:mip_mtip_mie_mtie_op]#Bits csr:mip[mtip] and csr:mie[mtie] are the interrupt-pending and
```
```text
[#norm:mip_msip_mie_msie_op]#Bits csr:mip[msip] and csr:mie[msie] are the interrupt-pending and
```

Supports: mie/mip bit index equals interrupt cause number; M-mode interrupt taken conditions; MEIP/MTIP/MSIP read-only in mip.

## S9
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
[#norm:trap_def_m_mode]#By default, all traps at any privilege level are handled in machine
```
```text
[#norm:medeleg_mideleg_delegate_op]#setting a bit in csr:medeleg[] or csr:mideleg[] will delegate the
```
```text
corresponding trap, when occurring in S-mode or U-mode, to the S-mode
```
```text
[#norm:trap_del_s_mode_op]#When a trap is delegated to S-mode,
```
```text
the csr:scause[] register is written
```
```text
with the trap cause; the csr:sepc[] register is written with the virtual
```
```text
written with an exception-specific datum; the csr::[spp] field of csr:mstatus[] is
```
```text
written with the active privilege mode at the time of the trap; the
```
```text
csr::[spie] field of csr:mstatus[] is written with the value of the csr::[sie] field at the
```
```text
time of the trap; and the csr::[sie] field of csr:mstatus[] is cleared.#
```
```text
[#norm:trap_del_s_mode_no_m_mode]#The csr:mcause[], csr:mepc[], and csr:mtval[] registers and the csr::[mpp] and csr::[mpie] fields of
```
```text
csr:mstatus[] are not written.#
```
```text
[#norm:medeleg_mideleg_warl]#An implementation can choose to subset the delegatable traps, with the
```
```text
supported delegatable bits found by writing one to every bit location,
```
```text
then reading back the value in csr:medeleg[] or csr:mideleg[] to see which bit
```
```text
[#norm:trap_never_trans_lower]#Traps never transition from a more-privileged mode to a less-privileged mode.
```
```text
[#norm:medeleg_enc_txt]#csr:medeleg[] has a bit position allocated for every synchronous exception
```
```text
[#norm:mideleg_enc_txt]#csr:mideleg[] holds trap delegation bits for individual interrupts, with the
```
```text
csr:medeleg[][11] is read-only zero.#
```
```text
[#norm:medeleg_16_rdonly0]#The csr:medeleg[][16] is read-only zero as double trap is not delegatable.#
```
```text
[#norm:trap_del_intr_priv_lvl]#Delegated interrupts result in the interrupt being masked at the
```

Supports: Delegation semantics: default to M, per-bit delegation to S, what a delegated trap writes (S CSRs, not M CSRs), WARL probing, no downward transitions, medeleg[11] and [16] read-only 0, delegated interrupts masked in M.

## S10
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
environment-call-from-S-mode exception, or environment-call-from-M-mode
```
```text
be set to the address of the ECALL or EBREAK instruction itself, _not_
```
```text
the address of the following instruction.#
```
```text
[#norm:mret_presence]#MRET is always provided.#
```
```text
[#norm:sret_presence]#SRET must be provided if supervisor mode is supported, and
```
```text
SRET must also raise an illegal-instruction exception when executed in S-mode while TSR=1
```
```text
[#norm:xret_in_lower_mode]#Attempting to execute an __x__RET
```
```text
instruction in a mode less privileged than _x_ will raise an
```
```text
illegal-instruction exception.#
```
```text
__x__RET sets the `pc` to the value stored in the `__x__epc` register.#
```
```text
[#norm:wfi_op]#The Wait for Interrupt instruction (WFI) informs the
```
```text
[#norm:wfi_resume_reason]#Implementations are permitted to resume execution for any reason, even if an
```
```text
Hence, a legal implementation is to simply implement the WFI instruction as a NOP.#
```
```text
[#norm:wfi_mepc_val]#If an enabled interrupt is present or later becomes present while the
```
```text
hart is stalled, the interrupt trap will be taken on the following
```
```text
[#norm:wfi_unaffected_conditions]#The operation of WFI must be unaffected by the global interrupt bits in
```
```text
`mstatus` (MIE and SIE) and the delegation register `mideleg` (i.e.,
```
```text
does not cause an interrupt to be taken, execution will resume at `pc` + 4#,
```
```text
[#norm:wfi_ill_exc]#This instruction may raise an illegal-instruction exception when TW=1 in `mstatus`, as
```
```text
execution environment. When executed in U-mode, S-mode, or M-mode, it
```
```text
exception, respectively, and performs no other operation.
```
```text
The insnlink:c.ebreak[] instruction performs the same
```

Supports: ecall causes cause 8/9/11 by mode and records epc at the ecall itself; mret/sret presence and legality; xRET restores pc from xepc; WFI semantics (may be NOP, ignores global enables, interrupt taken on following instruction, else resume at pc+4). c.ebreak does the same as ebreak; its 2-byte size is proven with the assembler, not stated here ([E]).

## S11
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
[#norm:mscratch_sz_acc]#The `mscratch` register is an MXLEN-bit read/write register dedicated
```
```text
machine-mode hart-local context space and swapped with a user register
```
```text
upon entry to an M-mode trap handler.
```

Supports: mscratch is for machine mode and is typically swapped with a register on trap entry.

## S12
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
[#norm:pmp_entry_structure]#PMP entries are described by an 8-bit configuration register and one
```
```text
entries are supported. Implementations may implement zero, 16, or 64 PMP
```
```text
<<pmpcfg-rv64>>.# [#norm:pmp_cfg_rv64_illegal]#For RV64, the odd-numbered
```
```text
each PMP address register encodes bits 55-2 of a 56-bit physical
```
```text
combinations with R=0 and W=1 are reserved.#
```
```text
|OFF +
```
```text
Top of range +
```
```text
Naturally aligned four-byte region +
```
```text
`1111...1111`
```
```text
2^XLEN+3^-byte NAPOT range
```
```text
[#norm:pmp_a_field_off]#When A=0, this PMP entry is disabled and matches no addresses.#
```
```text
[#norm:pmp_check_priv_modes]#PMP checks are applied to all accesses whose effective privilege mode is
```
```text
and data accesses in M-mode when the MPRV bit in `mstatus` is set and
```
```text
[#norm:pmp_entry_priority]#PMP entries are statically prioritized. The lowest-numbered PMP entry
```
```text
[#norm:pmp_full_match_required]#The matching PMP entry must match all bytes of a memory
```
```text
[#norm:pmp_no_entry_match]#If no PMP entry matches any byte of an M-mode memory operation, the operation succeeds.
```
```text
fails if at least one PMP entry is implemented and succeeds otherwise.#
```
```text
[#norm:pmp_access_fault_exception]#Failed memory operations generate an instruction, load, or store access-fault
```
```text
[#norm:pmp_l_bit_function]#The L bit indicates that the PMP entry is locked, i.e., writes to the
```
```text
Locked PMP entries remain locked until the hart is reset.
```
```text
[#norm:pmp_l_bit_m_mode_enforcement]#In addition to locking the PMP entry, the L bit indicates whether the
```
```text
accessible to M-mode.#
```
```text
are modified, M-mode software must synchronize the PMP settings with the
```
```text
_rs2_=`x0`, after the PMP CSRs are written.#
```

Supports: PMP structure (entries, RV64 pmpcfg numbering, address encoding 55:2), A modes, NAPOT all-ones covers everything, who PMP applies to, priority and match rules, no-match behaviour, access-fault exceptions, L bit locking, sfence.vma after changes.

## S13
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/supervisor.adoc

Quotes:
```text
[#norm:satp_mode_bare_op]#When MODE=Bare, supervisor virtual addresses are
```
```text
[#norm:satp_mode_bare_zero_fields]#To select MODE=Bare, software must write
```
```text
|0    |Bare |No translation or protection.
```
```text
|8    |Sv39 |Page-based 39-bit virtual addressing (see <<sv39>>).
```
```text
|9    |Sv48 |Page-based 48-bit virtual addressing (see <<sv48>>).
```
```text
|10   |Sv57 |Page-based 57-bit virtual addressing (see <<sv57>>).
```
```text
`satp` is written with an unsupported MODE, the entire write has no
```
```text
effect; no fields in `satp` are modified.
```
```text
[#norm:asidlen]#The number of ASID bits is UNSPECIFIED and may be zero.# The number of implemented
```
```text
value of ASIDLEN, termed ASIDMAX, is 9 for Sv32 or 16 for Sv39, Sv48,
```
```text
The `satp` CSR is considered _active_ when the effective privilege
```
```text
mode is S-mode or U-mode. Executions of the address-translation
```
```text
[#norm:satp_op_sfence_vma]#Note that writing `satp` does not imply any ordering constraints between
```
```text
page-table updates and subsequent address translations, nor does it
```
```text
[#norm:Sv39_va_signext]#must have bits 63–39 all equal to bit 38, or else
```
```text
The [#norm:Sv39_vpn_sz]#27-bit VPN# is translated into a
```
```text
[#norm:satp_ppn_Sv39_sz]#44-bit PPN# via a
```
```text
[#norm:Sv39_levels]#three-level page table#, while the
```
```text
[#norm:Sv39_page_offset_sz]#12-bit page offset is untranslated#.
```
```text
[#norm:Sv39_pte_count_sz]#Sv39 page tables contain 2^9^ page table entries
```
```text
(PTEs), eight bytes each.#
```
```text
[#norm:Sv39_leaf_any_level]#Any level of PTE may be a leaf PTE#, so in
```
```text
[#norm:Sv39_page_sizes]#2 MiB megapages and 1 GiB gigapages#, each of
```
```text
[#norm:Sv39_superpage_align]#must be virtually and physically
```
```text
[#norm:Sv48_va_signext]#must have bits 63–48 all equal to bit 47, or else
```
```text
[#norm:Sv48_levels]#four-level page table#, while the
```
```text
[#norm:Sv48_page_sizes]#2 MiB megapages, 1 GiB gigapages, and
```
```text
512 GiB terapages#, each of which
```
```text
[#norm:Sv48_requires_Sv39]#Implementations that support Sv48 must also
```

Supports: satp MODE encodings and Bare rules, unsupported-MODE write ignored, ASID width, satp active in S/U, satp write is not a fence, Sv39/Sv48 geometry (canonical VA, VPN widths, levels, PTE size, leaf sizes, Sv48 implies Sv39). satp field positions (MODE 63:60, ASID 59:44, PPN 43:0) follow from bits 59-0 in the Bare rule, ASIDMAX 16 and the 44-bit PPN above, and the figure in S48.

## S14
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/supervisor.adoc

Quotes:
```text
[#norm:sfence_vma_op]#The supervisor memory-management fence instruction SFENCE.VMA is used to
```
```text
* [#norm:sfence_vma_all_asid_va]#If __rs1__=`x0` and __rs2__=`x0`, the fence orders all reads and writes
```
```text
made to any level of the page tables, for all address spaces. The fence
```
```text
also invalidates all address-translation cache entries, for all address
```
```text
Consequently, other harts must be notified separately when the
```
```text
memory-management data structures have been modified. One approach is to
```

Supports: sfence.vma with x0,x0 orders all page-table accesses and invalidates all translation caches for all address spaces; local hart only, other harts need separate notification.

## S15
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/supervisor.adoc

Quotes:
```text
[#norm:sstatus_subset_mstatus]#The `sstatus` register is a subset of the `mstatus` register.#
```
```text
  {bits:  1, name: 'SPELP'},
```
```text
  {bits:  1, name: 'SUM'},
```
```text
  {bits:  2, name: 'UXL[1:0]'},
```
```text
The SPP bit indicates the privilege level at which a hart was executing
```
```text
before entering supervisor mode. When a trap is taken, SPP is set to 0
```
```text
if the trap originated from user mode, or 1 otherwise. When an SRET
```
```text
mode, SPIE is set to SIE, and SIE is set to 0. When an SRET instruction
```
```text
is executed, SIE is set to SPIE, then SPIE is set to 1.
```
```text
field. When MODE=Vectored, all synchronous exceptions into supervisor
```
```text
interrupts cause the `pc` to be set to the address in the BASE field
```
```text
plus four times the interrupt cause number. For example, a
```
```text
causes the `pc` to be set to BASE+`0x14`. Setting MODE=Vectored may
```
```text
At the beginning of a trap handler, software normally uses a CSRRW
```
```text
instruction to swap `sscratch` with an integer register to obtain an
```
```text
When a trap is taken into S-mode, `sepc` is written with the virtual
```
```text
The `scause` CSR is an SXLEN-bit read-write register formatted as
```
```text
.Supervisor cause (`scause`) register values after trap. Synchronous exception priorities are given by <<norm:exc_priority>>.
```
```text
An interrupt _i_ will trap to S-mode if both of the following are true:
```
```text
(a) either the current privilege mode is S and the SIE bit in the
```
```text
privilege than S-mode; and (b) bit _i_ is set in both `sip` and `sie`.
```
```text
Bits 3, 7, and 11 of `sip` and `sie` correspond to the machine-mode
```
```text
`sip`. When the Sstc extension is not implemented, STIP is set and cleared by
```
```text
Bits `sip`.SEIP and `sie`.SEIE are the interrupt-pending and
```
```text
Bits `sip`.STIP and `sie`.STIE are the interrupt-pending and interrupt-enable
```
```text
Bits `sip`.SSIP and `sie`.SSIE are the interrupt-pending and
```
```text
If the Sscofpmf extension is implemented, bits `sip`.LCOFIP and `sie`.LCOFIE
```
```text
10-11 +
```
```text
16-17 +
```
```text
{bits:  1, name: 'SIE'},
```
```text
{bits:  3, name: 'WPRI'},
```
```text
{bits:  1, name: 'UBE'},
```
```text
{bits:  1, name: 'SPP'},
```
```text
{bits:  2, name: 'VS[1:0]'},
```
```text
{bits:  2, name: 'XS[1:0]'},
```
```text
{bits:  1, name: 'MXR'},
```
```text
{bits:  1, name: 'SDT'},
```
```text
{bits: 29, name: 'WPRI'},
```
```text
{bits:  1, name: 'SD'},
```

Supports: S-mode twins: sstatus is a subset of mstatus (RV64 sstatus fields/positions), SPP/SPIE/SIE trap and sret behaviour, stvec Direct/Vectored (STI at BASE+0x14), sscratch swap idiom, sepc, scause table, S-mode interrupt conditions, STIP set by the execution environment without Sstc. In the scause table the exception-code rows list 10-11 and 16-17 as reserved (so codes 11 and 16 do not exist in scause) and the interrupt rows give only SSI/STI/SEI/LCOFI. The sstatus figure source gives the field widths used for the positions in the doc (derived by summing, as for mstatus).

## S16
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
to read or write the corresponding state will cause an
```
```text
illegal-instruction exception.#
```
```text
[#norm:mstatus_fs_wr]#Changing the setting of csr::[fs] has no effect on the contents of the
```
```text
|0 |Off     |All off
```
```text
|1 |Initial |None dirty or clean, some on
```
```text
|2 |Clean   |None dirty, some clean
```
```text
|3 |Dirty   |Some dirty
```
```text
[#norm:mstatus_tvm_op]#When csr::[tvm]=1, attempts to
```
```text
[#norm:mstatus_tsr_op]#When csr::[tsr]=1, attempts to
```
```text
[#norm:mstatus_tw_op]#When csr::[tw]=0, the insn:wfi[] instruction may execute in modes less privileged than M when not prevented for
```
```text
[#norm:mstatus_mprv_ldst_op]#When csr::[mprv]=0, explicit memory accesses
```
```text
as though the current privilege mode were set to csr::[mpp].#
```
```text
[#norm:mstatus_sum_op]#When csr::[sum]=0, S-mode memory accesses to pages that are accessible by U-mode
```
```text
[#norm:mstatus_mxr_op]#When csr::[mxr]=0, only loads from pages marked readable (R=1 in <<sv32pte>>) will succeed.
```
```text
[#norm:mstatus_fs_vs_xs_off_op]#When an extension's status is set to Off, any instruction that attempts
```
```text
floating-point register state. In particular, setting csr::[fs]=Off does not
```
```text
destroy the state, nor does setting csr::[fs]=Initial clear the contents.# Similarly,
```
```text
[#norm:mstatus_sxl_uxl_warl_op]#For RV64 harts, the csr::[sxl] and csr::[uxl] fields are *WARL* fields that control the
```
```text
[#norm:mstatus_sd_acc]#The csr::[sd] bit is a read-only bit# that
```

Supports: FS/VS/XS encoding and Off => illegal-instruction; TVM/TSR/TW trapping; MPRV/SUM/MXR semantics. SXL/UXL give the XLEN of S/U, SD is a read-only summary bit.

## S17
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
[#norm:mtime_sz]#The `mtime` register has a 64-bit precision on all RV32 and RV64 systems.#
```
```text
[#norm:mtimecmp_sz]#Platforms provide a 64-bit memory-mapped machine-mode timer
```
```text
[#norm:mtime_intr_pending]#A machine timer interrupt becomes pending
```
```text
whenever `mtime` contains a value greater than or equal to `mtimecmp`,
```
```text
treating the values as unsigned integers.
```
```text
The interrupt remains posted until `mtimecmp` becomes greater than `mtime`#
```
```text
[#norm:mtime_mtimecmp_rv64_wr]#For RV64, naturally aligned 64-bit memory accesses to the `mtime` and
```
```text
`mtimecmp` registers are additionally supported and are atomic.#
```
```text
A spurious timer interrupt might occur if an interrupt handler
```

Supports: mtime/mtimecmp: 64-bit memory-mapped, MTIP condition and clearing, atomic 64-bit access on RV64, spurious interrupts possible.

## S18
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
[#norm:m_mode_priv_at_reset]#Upon reset, a hart’s privilege mode is set to M.#
```
```text
[#norm:pc_rst]#The `pc` is set to an implementation-defined reset vector.#
```
```text
[#norm:rst_other_state_unspec]#All other hart state is UNSPECIFIED.#
```
```text
[#norm:mstatus_mie_mprv_rst]#The `mstatus` fields MIE and MPRV are reset to 0.#
```

Supports: A hart resets into M-mode at an implementation-defined reset vector; other state (e.g. mstatus.FS) is unspecified.

## S19
URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-sbi-doc/master/src/binary-encoding.adoc

Quotes:
```text
* An `ECALL` is used as the control transfer instruction between the supervisor
```
```text
* `a7` encodes the SBI extension ID (*EID*).
```
```text
* `a6` encodes the SBI function ID (*FID*) for a given extension ID encoded
```
```text
* `a0` through `a5` contain the arguments for the SBI function call.
```
```text
* All registers except `a0` & `a1` must be preserved across an SBI call by the
```
```text
* SBI functions must return a pair of values in `a0` and `a1`, with `a0`
```
```text
(*FIDs*) are encoded as signed 32-bit integers. When passed in registers these
```
```text
|  SBI_SUCCESS               |  0    | Completed successfully
```
```text
|  SBI_ERR_FAILED            | -1    | Failed
```
```text
|  SBI_ERR_NOT_SUPPORTED     | -2    | Not supported
```
```text
|  SBI_ERR_INVALID_PARAM     | -3    | Invalid parameter(s)
```
```text
|  SBI_ERR_DENIED            | -4    | Denied or not allowed
```
```text
|  SBI_ERR_INVALID_ADDRESS   | -5    | Invalid address(s)
```
```text
|  SBI_ERR_ALREADY_AVAILABLE | -6    | Already available
```
```text
|  SBI_ERR_ALREADY_STARTED   | -7    | Already started
```
```text
|  SBI_ERR_ALREADY_STOPPED   | -8    | Already stopped
```
```text
|  SBI_ERR_NO_SHMEM          | -9    | Shared memory not available
```
```text
|  SBI_ERR_INVALID_STATE     | -10   | Invalid state
```
```text
|  SBI_ERR_BAD_RANGE         | -11   | Bad (or invalid) range
```
```text
|  SBI_ERR_TIMEOUT           | -12   | Failed due to timeout
```
```text
|  SBI_ERR_IO                | -13   | Input/Output error
```
```text
|  SBI_ERR_DENIED_LOCKED     | -14   | Denied or not allowed due to lock status
```
```text
An `ECALL` with an unsupported SBI extension ID (*EID*) or an unsupported SBI
```
```text
function ID (*FID*) must return the error code `SBI_ERR_NOT_SUPPORTED`.
```

Supports: SBI calling convention (a7=EID, a6=FID, a0-a5 args, a0=error, a1=value, all other registers preserved), signed 32-bit EID/FID, standard error codes, unsupported => NOT_SUPPORTED.

## S20
URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-sbi-doc/master/src/ext-base.adoc

Quotes:
```text
== Base Extension (EID #0x10)
```
```text
| sbi_get_spec_version     | 0.2         |   0 | 0x10
```
```text
| sbi_get_impl_id          | 0.2         |   1 | 0x10
```
```text
| sbi_get_impl_version     | 0.2         |   2 | 0x10
```
```text
| sbi_probe_extension      | 0.2         |   3 | 0x10
```
```text
| sbi_get_mvendorid        | 0.2         |   4 | 0x10
```
```text
| sbi_get_marchid          | 0.2         |   5 | 0x10
```
```text
| sbi_get_mimpid           | 0.2         |   6 | 0x10
```
```text
Returns 0 if the given SBI extension ID (EID) is not available, or 1 if it is
```

Supports: Base extension EID 0x10 and FIDs 0-6; probe_extension returns 0 when absent.

## S21
URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-sbi-doc/master/src/ext-legacy.adoc

Quotes:
```text
* The SBI function ID field in `a6` register is ignored because these are
```
```text
* Nothing is returned in `a1` register.
```
```text
* All registers except `a0` must be preserved across an SBI call by the
```
```text
The legacy SBI extensions are deprecated in favor of the TIME, IPI, RFENCE,
```
```text
| sbi_set_timer             | 0.1         |   0 | 0x00      | 0x54494D45
```
```text
| sbi_console_putchar       | 0.1         |   0 | 0x01      | 0x4442434E
```
```text
| sbi_console_getchar       | 0.1         |   0 | 0x02      | 0x4442434E
```
```text
| sbi_clear_ipi             | 0.1         |   0 | 0x03      | N/A
```
```text
| sbi_send_ipi              | 0.1         |   0 | 0x04      | 0x735049
```
```text
| sbi_remote_fence_i        | 0.1         |   0 | 0x05      | 0x52464E43
```
```text
| sbi_remote_sfence_vma     | 0.1         |   0 | 0x06      | 0x52464E43
```
```text
| sbi_remote_sfence_vma_asid| 0.1         |   0 | 0x07      | 0x52464E43
```
```text
| sbi_shutdown              | 0.1         |   0 | 0x08      | 0x53525354
```

Supports: Legacy extensions EID 0x00-0x08: a6 ignored, only a0 returned/clobbered, deprecated, replacement EIDs.

## S22
URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-sbi-doc/master/src/ext-debug-console.adoc

Quotes:
```text
== Debug Console Extension (EID #0x4442434E "DBCN")
```
```text
This extension replaces the legacy console putchar (EID #0x01) and
```
```text
The physical base address of the input memory is represented
```
```text
by two XLEN bits wide parameters. The `base_addr_lo` parameter specifies
```
```text
This is a non-blocking SBI call and it may do partial/no writes if
```
```text
This is a blocking SBI call and it will only return after writing
```
```text
| sbi_debug_console_write         | 2.0         | 0   | 0x4442434E
```
```text
| sbi_debug_console_read          | 2.0         | 1   | 0x4442434E
```
```text
| sbi_debug_console_write_byte    | 2.0         | 2   | 0x4442434E
```
```text
struct sbiret sbi_debug_console_write(unsigned long num_bytes,
```
```text
The number of bytes written is returned in `sbiret.uvalue` and the
```

Supports: DBCN EID 0x4442434E; FID 0 write(num_bytes, base_lo, base_hi) physical address, non-blocking/partial; FID 1 read; FID 2 write_byte blocking; supersedes legacy putchar/getchar.

## S23
URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-sbi-doc/master/src/ext-time.adoc

Quotes:
```text
== Timer Extension (EID #0x54494D45 "TIME")
```
```text
Programs the clock for next event after *stime_value* time. *stime_value*
```
```text
is in absolute time.
```
```text
into the future (i.e., (uint64_t)-1). Alternatively, to not receive timer
```
```text
| sbi_set_timer | 0.2         | 0   | 0x54494D45
```

Supports: TIME extension EID 0x54494D45, FID 0 set_timer with an absolute time value; (uint64_t)-1 disables.

## S24
URL: https://www.qemu.org/docs/master/system/riscv/virt.html

Quotes:
```text
it is designed for use in virtual machines. It is the recommended board type
```
```text
<li><p>Core Local Interruptor (CLINT)</p></li>
```
```text
<li><p>Either 1 or 2 NS16550 compatible UARTs</p></li>
```
```text
<li><p>1 SiFive Test device</p></li>
```
```text
machine automatically generates a device tree blob
```
```text
the various devices in the system. Guest software should discover the devices
```
```text
<p>This documentation is for QEMU version 11.1.92.</p>
```

Supports: virt board device list (CLINT, NS16550 UARTs, SiFive test device), guests should discover devices from the generated DTB, and the doc version (11.1.92).

## S25
URL: https://www.qemu.org/docs/master/system/target-riscv.html

Quotes:
```text
will load the default OpenSBI firmware automatically. The firmware is included
```
```text
<p>QEMU will not automatically load any firmware. It is up to the user to load all
```

Supports: -bios default loads bundled OpenSBI; -bios none loads no firmware.

## S26
URL: https://raw.githubusercontent.com/qemu/qemu/master/hw/riscv/virt.c

Quotes:
```text
[VIRT_MROM] =         {     0x1000,        0xf000 },
```
```text
[VIRT_TEST] =         {   0x100000,        0x1000 },
```
```text
[VIRT_CLINT] =        {  0x2000000,       0x10000 },
```
```text
[VIRT_PLIC] =         {  0xc000000, VIRT_PLIC_SIZE(VIRT_CPUS_MAX * 2) },
```
```text
[VIRT_UART0] =        { 0x10000000,         0x100 },
```
```text
[VIRT_VIRTIO] =       { 0x10001000,        0x1000 },
```
```text
[VIRT_FW_CFG] =       { 0x10100000,          0x18 },
```
```text
[VIRT_FLASH] =        { 0x20000000,     0x4000000 },
```
```text
[VIRT_PCIE_ECAM] =    { 0x30000000,    0x10000000 },
```
```text
[VIRT_PCIE_MMIO] =    { 0x40000000,    0x40000000 },
```
```text
[VIRT_DRAM] =         { 0x80000000,           0x0 },
```
```text
hwaddr start_addr = s->memmap[VIRT_DRAM].base;
```
```text
firmware_end_addr = riscv_find_and_load_firmware(machine, &boot_info,
```
```text
kernel_entry = boot_info.image_low_addr;
```
```text
/* Per-socket SiFive CLINT */
```
```text
i * s->memmap[VIRT_CLINT].size + RISCV_ACLINT_SWI_SIZE,
```
```text
RISCV_ACLINT_DEFAULT_MTIMECMP, RISCV_ACLINT_DEFAULT_MTIME,
```
```text
riscv_setup_rom_reset_vec(machine, &s->soc[0], start_addr,
```
```text
start_addr = s->memmap[VIRT_FLASH].base;
```
```text
if (machine->firmware && !strcmp(machine->firmware, "none") &&
```
```text
0, qdev_get_gpio_in(mmio_irqchip, UART0_IRQ), 399193,
```
```text
if (virt_aclint_allowed() && s->have_aclint) {
```
```text
if (s->aia_type == VIRT_AIA_TYPE_APLIC_IMSIC) {
```
```text
/* Per-socket ACLINT MTIMER */
```
```text
kernel_start_addr = riscv_calc_kernel_start_addr(&boot_info,
```
```text
riscv_load_kernel(machine, &boot_info, kernel_start_addr,
```
```text
if (s->aia_type == VIRT_AIA_TYPE_NONE) {
```
```text
s->irqchip[i] = virt_create_plic(s->memmap, i,
```
```text
((1U << VIRT_IRQCHIP_NUM_PRIO_BITS) - 1),
```
```text
plic_hart_config = riscv_plic_hart_config_string(hart_count);
```
```text
memmap[VIRT_PLIC].base + socket * memmap[VIRT_PLIC].size,
```

Supports: virt memory map (MROM 0x1000, test 0x100000, CLINT 0x2000000, PLIC 0xc000000, UART0 0x10000000, virtio 0x10001000 x8, fw_cfg, flash, PCIe, DRAM 0x80000000); start_addr defaults to DRAM base; CLINT mtimer sits at CLINT base + SWI size with default mtimecmp/mtime offsets (SiFive CLINT path). Exception to start_addr = DRAM base: with a pflash0 image and -bios none, start_addr becomes the flash base (0x20000000). UART0 is a serial-mm with regshift 0 (LSR at +5). The CLINT/MTIMER layout depends on aclint= and aia= (default: SiFive CLINT path, MTIMER at CLINT base + SWI size; aclint=on with aia=aplic-imsic puts the MTIMER at the CLINT base instead). The PLIC is per socket, at PLIC base + socket * size, with its own hart config string (a single-socket guest has it at 0xc000000 with contexts counted from its first hart). PLIC is created only when aia_type is none; its max priority is (1<<VIRT_IRQCHIP_NUM_PRIO_BITS)-1 = 7; the hart config comes from riscv_plic_hart_config_string; kernel_start_addr = riscv_calc_kernel_start_addr(firmware_end_addr), where firmware_end_addr stays start_addr (DRAM base) with -bios none (see S27), and riscv_load_kernel loads there.

## S27
URL: https://raw.githubusercontent.com/qemu/qemu/master/hw/riscv/boot.c

Quotes:
```text
* NB: Use low address not ELF entry point to ensure that the fw_dynamic
```
```text
kernel_size = load_elf_ram_sym(kernel_filename, NULL, NULL, NULL, NULL,
```
```text
} else if (strcmp(firmware_filename, "none")) {
```
```text
/* If not "none" load the firmware */
```
```text
reset_vec[0] = const_le32(0x00000297);      /* 1:  auipc  t0, %pcrel_hi(fw_dyn) */
```
```text
reset_vec[2] = const_le32(0xf1402573);      /*     csrr   a0, mhartid  */
```
```text
reset_vec[3] = const_le32(0x0202b583);  /*     ld     a1, 32(t0) */
```
```text
reset_vec[5] = const_le32(0x00028067);      /*     jr     t0 */
```
```text
stq_le_p(&reset_vec[6], start_addr);
```
```text
rom_add_blob_fixed_as("mrom.reset", reset_vec, sizeof(reset_vec),
```
```text
return QEMU_ALIGN_UP(firmware_end_addr, 2 * MiB);
```
```text
dinfo64.next_mode = be ? cpu_to_be64(FW_DYNAMIC_INFO_NEXT_MODE_S)
```
```text
dinfo64.next_addr = be ? cpu_to_be64(kernel_entry)
```
```text
hwaddr firmware_end_addr = *firmware_load_addr;
```
```text
reset_vec[4] = const_le32(0x0182b283);  /*     ld     t0, 24(t0) */
```
```text
stq_le_p(&reset_vec[8], fdt_load_addr);
```
```text
hwaddr firmware_end_addr = *firmware_load_addr;
```
```text
/* If not "none" load the firmware */
```
```text
return QEMU_ALIGN_UP(firmware_end_addr, 2 * MiB);
```
```text
kernel_size = load_uimage_as(kernel_filename, &info->image_low_addr,
```
```text
kernel_size = load_image_targphys_as(kernel_filename, kernel_start_addr,
```
```text
} else if (riscv_has_ext(env, RVS)) {
```
```text
vals[i] = "MS";
```
```text
vals[i] = "M";
```

Supports: With -bios none no firmware is loaded; the MROM reset vector sets a0=mhartid, a1=fdt address and jumps to start_addr; a kernel ELF is loaded at its own addresses and its lowest address (not the ELF entry) is the next stage; with firmware, kernel start is firmware end aligned up to 2 MiB (RV64) and fw_dynamic next mode is S. The reset vector jumps to the data word at offset 24 (start_addr) and loads a1 from offset 32 (fdt_load_addr); the jump target is start_addr, not the ELF entry or lowest load address, which only go into the fw_dynamic info (next_addr). With no firmware loaded firmware_end_addr starts as start_addr (DRAM base). -kernel handling: ELF first, then uImage, then a raw image loaded at kernel_start_addr; kernel_start_addr = firmware end rounded up to 2 MiB (RV64), and with `-bios none` firmware_end_addr is just the incoming start_addr (DRAM base); PLIC hart config string is "MS" per hart with S extension, else "M".

## S28
URL: https://raw.githubusercontent.com/qemu/qemu/master/include/hw/misc/sifive_test.h

Quotes:
```text
FINISHER_FAIL = 0x3333,
```
```text
FINISHER_PASS = 0x5555,
```
```text
FINISHER_RESET = 0x7777
```

Supports: SiFive test device finisher status values.

## S29
URL: https://raw.githubusercontent.com/qemu/qemu/master/include/hw/intc/riscv_aclint.h

Quotes:
```text
RISCV_ACLINT_DEFAULT_MTIMECMP      = 0x0,
```
```text
RISCV_ACLINT_DEFAULT_MTIME         = 0x7ff8,
```
```text
RISCV_ACLINT_DEFAULT_TIMEBASE_FREQ = 10000000,
```
```text
RISCV_ACLINT_SWI_SIZE              = 0x4000
```

Supports: Default mtimer offsets (mtimecmp 0x0, mtime 0x7ff8), 10 MHz timebase, SWI region size 0x4000; with CLINT base 0x2000000 this gives mtimecmp 0x2004000 and mtime 0x200bff8 (arithmetic).

## S30
URL: https://raw.githubusercontent.com/qemu/qemu/master/hw/char/serial.c

Quotes:
```text
#define UART_LSR_THRE       0x20    /* Transmit-hold-register empty */
```
```text
ret = s->lsr;
```
```text
.min_access_size = 1,
```
```text
.max_access_size = 1,
```
```text
s->lsr = UART_LSR_TEMT | UART_LSR_THRE;
```
```text
s->lcr = 0;
```
```text
if (s->lcr & UART_LCR_DLAB) {
```
```text
s->thr = (uint8_t) val;
```
```text
if (s->tsr_retry == 0) {
```

Supports: QEMU NS16550 model: LSR returned for register 5, THRE bit is 0x20, byte-wide accesses only. Reset state: LSR = TEMT|THRE and LCR = 0 (DLAB clear), so a write to offset 0 goes to THR and is transmitted at once; no divisor or FIFO setup is needed on QEMU.

## S31
URL: https://raw.githubusercontent.com/riscv-software-src/opensbi/master/docs/platform_requirements.md

Quotes:
```text
3. The MTVEC CSR on all HARTs must support direct mode
```
```text
2. At least one HART should have S-mode support because:
```

Supports: OpenSBI requires mtvec Direct mode on all harts.

## S32
URL: https://raw.githubusercontent.com/riscv-software-src/opensbi/master/lib/sbi/sbi_hart.c

Quotes:
```text
sbi_hart_switch_mode(unsigned long arg0, unsigned long arg1,
```
```text
val = INSERT_FIELD(val, MSTATUS_MPP, next_mode);
```
```text
val = INSERT_FIELD(val, MSTATUS_MPIE, 0);
```
```text
csr_write(CSR_MEPC, next_addr);
```
```text
csr_write(CSR_STVEC, tvec);
```
```text
csr_write(CSR_SSCRATCH, 0);
```
```text
csr_write(CSR_SIE, 0);
```
```text
csr_write(CSR_SATP, 0);
```
```text
register unsigned long a0 asm("a0") = arg0;
```
```text
register unsigned long a1 asm("a1") = arg1;
```
```text
__asm__ __volatile__("mret" : : "r"(a0), "r"(a1));
```
```text
* for a reserved mode and the result is implementation-defined
```
```text
* (the write is ignored, or the old mode is kept).  Install the
```

Supports: OpenSBI's M-to-S drop: MPP=next mode, MPIE=0, mepc=entry, stvec/sscratch/sie/satp initialised, a0/a1 = args, mret; a mode-bit-bearing 2-byte-aligned stvec is implementation-defined.

## S33
URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/boot.rst

Quotes:
```text
* ``$a0`` to contain the hartid of the current core.
```
```text
* ``$a1`` to contain the address of the devicetree in memory.
```
```text
* ``$satp = 0``: the MMU, if present, must be disabled.
```
```text
The RISC-V kernel expects to be placed at a PMD boundary (2MB aligned for rv64
```

Supports: Linux RISC-V boot contract: a0=hartid, a1=DTB, satp=0, kernel 2 MiB aligned on rv64.

## S34
URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-asm-manual/main/src/asm-manual.adoc

Quotes:
```text
it is recommended to use the unambiguous `.p2align` or `.balign` directives
```
```text
or when the `.option norvc` directive is used.
```
```text
|.option      | {arch,rvc,norvc,pic,nopic,relax,norelax,push,pop} | RISC-V options. Refer to <<.option, .option>> for a more detailed description.
```

Supports: Prefer .p2align/.balign over .align; .option norvc/push/pop exist for controlling compressed encoding.

## S35
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/supervisor.adoc

Quotes:
```text
The V bit indicates whether the PTE is valid; if it is 0, all other bits
```
```text
permission bits, R, W, and X, indicate whether the page is readable,
```
```text
writable, and executable, respectively. When all three are zero, the PTE
```
```text
is a pointer to the next level of the page table; otherwise, it is a
```
```text
leaf PTE. Writable pages must also be marked readable; the contrary
```
```text
[#norm:pte_rsw_ignored]#The RSW field is reserved for use by supervisor software; the
```
```text
Bits 9-0 have the same meaning as for Sv32.
```
```text
Bit 63 is reserved for use by the extlink:svnapot[] extension.
```
```text
Bits 62-61 are reserved for use by the extlink:svpbmt[] extension.
```
```text
Bits 60-54 are reserved for future standard use and, until their use is
```
```text
[#norm:Svade_access_ad_bit_clear]#The _Svade_ extension: when a virtual page is accessed and the A bit is
```
```text
clear, or is written and the D bit is clear, a page-fault exception is
```
```text
[#norm:Sv39_pte_Svnapot_rsv]#If Svnapot is not implemented, bit 63 remains
```
```text
[#norm:Sv39_pte_Svpbmt_rsv]#If Svpbmt is not implemented, bits 62-61 remain
```
```text
reserved and must be zeroed by software for forward compatibility, or
```

Supports: PTE semantics: V, R/W/X pointer-vs-leaf rule, RSW, reserved/PBMT/N bits of Sv39, Svade A/D fault rule. Bits 63 and 62:61 must be zero (else page fault) unless Svnapot / Svpbmt is implemented.

## S36
URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-sbi-doc/master/src/ext-hsm.adoc

Quotes:
```text
== Hart State Management Extension (EID #0x48534D "HSM")
```
```text
| sbi_hart_start      | 0.2         |  0  | 0x48534D
```
```text
| sbi_hart_stop       | 0.2         |  1  | 0x48534D
```
```text
| sbi_hart_get_status | 0.2         |  2  | 0x48534D
```
```text
| sbi_hart_suspend    | 0.3         |  3  | 0x48534D
```

Supports: HSM extension EID 0x48534D, FIDs 0 hart_start, 1 hart_stop, 2 hart_get_status.

## S37
URL: https://raw.githubusercontent.com/qemu/qemu/master/hw/riscv/riscv_hart.c

Quotes:
```text
DEFINE_PROP_UINT64("resetvec", RISCVHartArrayState, resetvec,
```
```text
qdev_prop_set_uint64(DEVICE(&s->harts[idx]), "resetvec", s->resetvec);
```

Supports: All harts of a hart array get the same resetvec property.

## S38
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/machine.adoc

Quotes:
```text
== Machine-Level ISA, Version 1.13
```

Supports: Version of the machine-level chapter on the main branch at fetch time.

## S39
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/images/bytefield/pmpcfg.edn

Quotes:
```text
(draw-box "L" {:span 5})
```
```text
(draw-box "0" {:span 6})
```
```text
(draw-box "A" {:span 6})
```
```text
(draw-box "X" {:span 5})
```
```text
(draw-box "W" {:span 5})
```
```text
(draw-box "R" {:span 5})
```
```text
(draw-box "7" {:span 5 :borders {}})
```
```text
(draw-box "0" {:span 5 :borders {}})
```

Supports: pmpcfg byte layout, MSB first: L(7), reserved (6:5), A (4:3), X(2), W(1), R(0) (bit-number header row 7,6,5,4,3,2,1,0).

## S40
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/images/bytefield/sv39pte.edn

Quotes:
```text
(draw-box "N")
```
```text
(draw-box "PBMT" {:span 2})
```
```text
(draw-box "PPN[2]" {:span 4})
```
```text
(draw-box "PPN[1]" {:span 4})
```
```text
(draw-box "PPN[0]" {:span 4})
```
```text
(draw-box "RSW" {:span 4})
```
```text
(draw-box "D")
```
```text
(draw-box "A")
```
```text
(draw-box "G")
```
```text
(draw-box "U")
```
```text
(draw-box "X")
```
```text
(draw-box "W")
```
```text
(draw-box "R")
```
```text
(draw-box "V")
```
```text
(draw-box "62" {:borders {}})
```
```text
(draw-box "61" {:borders {}})
```
```text
(draw-box "54" {:span 2 :text-anchor "end" :borders {}})
```
```text
(draw-box "53" {:span 2 :text-anchor "start" :borders {}})
```
```text
(draw-box "28" {:span 2 :text-anchor "end" :borders {}})
```
```text
(draw-box "27" {:span 2 :text-anchor "start" :borders {}})
```
```text
(draw-box "19" {:span 2 :text-anchor "end" :borders {}})
```
```text
(draw-box "18" {:span 2 :text-anchor "start" :borders {}})
```
```text
(draw-box "10" {:span 2 :text-anchor "end" :borders {}})
```
```text
(draw-box "9" {:span 2 :text-anchor "start" :borders {}})
```
```text
(draw-box "26" {:span 4 :borders {}})
```

Supports: Sv39 PTE field order MSB to LSB: N, PBMT, reserved, PPN[2], PPN[1], PPN[0], RSW, D, A, G, U, X, W, R, V (so V=0 ... D=7). The figure source also carries the bit-number labels: 62, 61 (PBMT), 54, 53, 28 (PPN[2] = 53:28, 26 bits), 27, 19 (PPN[1] = 27:19), 18, 10 (PPN[0] = 18:10), 9 (RSW 9:8). The PPN split is stated, not inferred.

## S41
URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-sbi-doc/master/src/ext-sys-reset.adoc

Quotes:
```text
== System Reset Extension (EID #0x53525354 "SRST")
```
```text
struct sbiret sbi_system_reset(uint32_t reset_type, uint32_t reset_reason)
```
```text
a synchronous call and does not return if it succeeds.
```
```text
| 0x00000000              | Shutdown
```
```text
| 0x00000001              | Cold reboot
```
```text
| 0x00000002              | Warm reboot
```
```text
| sbi_system_reset    | 0.3         |   0 | 0x53525354
```

Supports: SRST EID 0x53525354, FID 0 system_reset(type, reason), types 0/1/2, does not return on success.

## S42
URL: https://raw.githubusercontent.com/qemu/qemu/master/include/hw/riscv/virt.h

Quotes:
```text
UART0_IRQ = 10,
```
```text
#define VIRT_IRQCHIP_NUM_SOURCES 96
```
```text
#define VIRT_IRQCHIP_NUM_PRIO_BITS 3
```
```text
#define VIRT_PLIC_PENDING_BASE 0x1000
```
```text
#define VIRT_PLIC_ENABLE_BASE 0x2000
```
```text
#define VIRT_PLIC_ENABLE_STRIDE 0x80
```
```text
#define VIRT_PLIC_CONTEXT_BASE 0x200000
```
```text
#define VIRT_PLIC_CONTEXT_STRIDE 0x1000
```
```text
VIRTIO_IRQ = 1, /* 1 to 8 */
```

Supports: virt UART0 interrupt number. PLIC layout on virt: 96 sources, 3 priority bits, pending at 0x1000, enable at 0x2000 stride 0x80, context (threshold/claim) at 0x200000 stride 0x1000; virtio-mmio IRQs 1..8.

## S43
URL: https://raw.githubusercontent.com/qemu/qemu/master/hw/intc/riscv_aclint.c

Quotes:
```text
addr < (mtimer->timecmp_base + (mtimer->num_harts << 3))) {
```
```text
((addr - mtimer->timecmp_base) >> 3);
```

Supports: mtimecmp registers are 8 bytes apart per hart (index = (addr - timecmp_base) >> 3).

## S44
URL: https://raw.githubusercontent.com/qemu/qemu/master/hw/misc/sifive_test.c

Quotes:
```text
int status = val64 & 0xffff;
```
```text
int code = (val64 >> 16) & 0xffff;
```
```text
case FINISHER_PASS:
```
```text
case FINISHER_FAIL:
```
```text
case FINISHER_RESET:
```

Supports: Finisher: write at offset 0; low 16 bits = status, bits 31:16 = code passed to the shutdown request.

## S45
URL: https://raw.githubusercontent.com/riscv-software-src/opensbi/master/docs/platform/qemu_virt.md

Quotes:
```text
the `DEBUG=1 FW_TEXT_START=0x80000000` configuration.
```
```text
Parameter *-gdb tcp::1234* specifies 1234 as the debug port.
```
```text
Parameter *-S* lets QEMU wait at the first instruction.
```
```text
-ex 'target remote localhost:1234'
```
```text
qemu-system-riscv64 -M virt -m 256M -nographic \
```

Supports: OpenSBI-on-QEMU debug recipe: FW_TEXT_START=0x80000000, -gdb tcp::1234 -S, gdb 'target remote localhost:1234'.

## S46
URL: https://raw.githubusercontent.com/riscv-software-src/opensbi/master/docs/firmware/fw.md

Quotes:
```text
* hartid via *a0* register
```
```text
* device tree blob address in memory via *a1* register. The address must
```

Supports: OpenSBI expects hartid in a0 and the DTB address in a1 from the previous boot stage.

## S47
URL: https://raw.githubusercontent.com/riscv-software-src/opensbi/master/lib/sbi/sbi_hsm.c

Quotes:
```text
sbi_hart_switch_mode(hartid, next_arg1, next_addr, next_mode, false);
```
```text
static void sbi_hsm_hart_wait(struct sbi_scratch *scratch)
```
```text
/* Wait for state transition requested by sbi_hsm_hart_start() */
```

Supports: OpenSBI passes hartid in a0 and next_arg1 in a1 to the next stage; non-boot harts wait in sbi_hsm_hart_wait until sbi_hsm_hart_start().

## S48
URL: https://raw.githubusercontent.com/riscv/riscv-isa-manual/main/src/priv/images/bytefield/rv64satp.edn

Quotes:
```text
(draw-box "MODE" {:span 5 :text-anchor "end" :borders {:top :border-unrelated :bottom :border-unrelated :left :border-unrelated}})
```
```text
(draw-box "ASID" {:span 5 :text-anchor "end" :borders {:top :border-unrelated :bottom :border-unrelated :left :border-unrelated}})
```
```text
(draw-box "PPN" {:span 6 :text-anchor "end" :borders {:top :border-unrelated :bottom :border-unrelated :left :border-unrelated}})
```
```text
(draw-box "4" {:span 10 :borders {}})
```
```text
(draw-box "16" {:span 10 :borders {}})
```
```text
(draw-box "44" {:span 12 :borders {}})
```
```text
(draw-box "63" {:span 5 :text-anchor "start" :borders {}})
```
```text
(draw-box "60" {:span 5 :text-anchor "end" :borders {}})
```
```text
(draw-box "59" {:span 5 :text-anchor "start" :borders {}})
```
```text
(draw-box "44" {:span 5 :text-anchor "end" :borders {}})
```
```text
(draw-box "43" {:span 6 :text-anchor "start" :borders {}})
```
```text
(draw-box "0" {:span 6 :text-anchor "end" :borders {}})
```

Supports: RV64 satp field order MODE, ASID, PPN with widths 4, 16, 44 (so MODE 63:60, ASID 59:44, PPN 43:0). The figure source states the bit numbers 63/60, 59/44, 43/0 directly.

## S49
URL: https://raw.githubusercontent.com/riscv-software-src/opensbi/master/platform/generic/objects.mk

Quotes:
```text
  # This needs to be 2MB aligned for 64-bit system
```
```text
  FW_JUMP_OFFSET=0x200000
```

Supports: OpenSBI's generic platform (what QEMU virt runs) places the next stage 0x200000 above the firmware load address on RV64, i.e. 0x80200000 when OpenSBI is at 0x80000000; the next stage must be 2 MiB aligned on RV64.

## S50
URL: https://raw.githubusercontent.com/qemu/qemu/master/include/hw/elf_ops.h.inc

Quotes:
```text
addr = ph->p_paddr;
```
```text
* then we use memsz for the segment length, to handle ELF files
```
```text
* which assume that the loader will do the zero-initialization.
```
```text
low = addr;
```

Supports: QEMU's ELF loader places each PT_LOAD at its p_paddr, takes the lowest such address as the image low address, and zero-fills memsz beyond filesz (unless it would overlap another segment).

## S51
URL: https://raw.githubusercontent.com/riscv-software-src/opensbi/master/firmware/fw_dynamic.S

Quotes:
```text
/* Save next arg1 in 'a1' */
```
```text
REG_S	a1, (a4)
```

Supports: fw_dynamic saves the a1 it received from the previous stage (the DTB address) as next_arg1, which sbi_hart_switch_mode later passes in a1.

## S52
URL: https://sourceware.org/binutils/docs/binutils/objcopy.html

Quotes:
```text
a memory dump of the contents of the input object file.  All symbols and
```
```text
relocation information will be discarded.  The memory dump will start at
```
```text
the load address of the lowest section copied into the output file.
```
```text
<dd><p>Fill gaps between sections with <var class="var">val</var>.  This operation applies to
```
```text
the <em class="emph">load address</em> (LMA) of the sections.  It is done by increasing
```
```text
the size of the section with the lower address, and filling in the extra
```
```text
filled in with the value specified by <samp class="option">--gap-fill</samp> (default zero).
```
```text
<dd><p>Pad the output file up to the load address <var class="var">address</var>.  This is
```

Supports: `objcopy -O binary` writes a raw memory dump of the loaded sections starting at the lowest load address (symbols/relocations dropped, so no entry point or load address in the file); gaps between sections (by LMA) are filled (--gap-fill, default zero); --pad-to pads up to an address. The page is the current binutils manual (HTML, fetched 2026-12-02); the installed objcopy is 2.42 and was run in section 12.1 to confirm the behaviour.

## S53
URL: https://raw.githubusercontent.com/qemu/qemu/master/docs/system/generic-loader.rst

Quotes:
```text
The loader device also allows files to be loaded into memory. It can load ELF,
```
```text
The memory address where the file should be loaded. This is required
```
```text
for raw images and ignored for non-raw files.
```
```text
* this CPU's PC will be set to the address where the raw file is loaded
```
```text
Setting 'force-raw=on' forces the file to be treated as a raw image.
```

Supports: `-device loader,file=...`: addr is required for raw images and ignored for ELF/other executable formats; cpu-num makes that CPU's PC the raw load address (or the ELF entry); force-raw=on loads an ELF as raw.

## S54
URL: https://raw.githubusercontent.com/riscv/riscv-plic-spec/master/riscv-plic.adoc

Quotes:
```text
at the value 1. An interrupt ID of 0 is reserved to mean “no interrupt”. +
```
```text
registers specified in this chapter have a width of 32-bits. The bits are accessed atomically with LW and SW instructions.
```
```text
the interrupt. Priority 1 is the lowest active priority while the maximum level of priority depends on PLIC implementation. Ties between global interrupts of the
```
```text
same priority are broken by the Interrupt ID; interrupts with the lowest ID have
```
```text
the highest effective priority. +
```
```text
for interrupt ID N is stored in bit (N mod 32) of word (N/32).  Bit 0
```
```text
`enables` register. The `enables` registers are accessed as a contiguous array
```
```text
of 32-bit registers, packed the same way as the `pending` bits. Bit 0 of enable
```
```text
is out of RISC-V PLIC specification scope, however it must be spec-out in vendor's
```
```text
base + 0x001000: Interrupt Pending bit 0-31
```
```text
base + 0x002000: Enable bits for sources 0-31 on context 0
```
```text
base + 0x002080: Enable bits for sources 0-31 on context 1
```
```text
base + 0x200000: Priority threshold for context 0
```
```text
base + 0x200004: Claim/complete for context 0
```
```text
base + 0x201000: Priority threshold for context 1
```
```text
base + 0x201004: Claim/complete for context 1
```
```text
threshold` value of zero permits all interrupts with non-zero priority. +
```
```text
threshold register` is a WARL field. The PLIC will mask all
```
```text
PLIC interrupts of a priority less than or equal to `threshold`.  For example,
```
```text
were no pending interrupts for the target when the claim was serviced. +
```
```text
zero if there is no pending interrupt.  A successful claim will also atomically
```
```text
clear the corresponding pending bit on the interrupt source. The PLIC can perform a claim at any time and the claim operation is not affected
```
```text
by the setting of the priority threshold register. +
```
```text
before exiting the handler, to allow more efficient service of other interrupts
```
```text
The PLIC signals it has completed executing an interrupt handler by writing the
```
```text
interrupt ID it received from the claim to the `claim/complete` register.  The
```
```text
priority value of 0 is reserved to mean "never interrupt" and effectively disables
```
```text
register, which returns the ID of the highest priority pending interrupt or
```
```text
The gateway only forwards a new interrupt request to the PLIC core after receiving
```
```text
message, if the interrupt is level-triggered and the interrupt is still asserted, a
```
```text
new interrupt request will be forwarded to the PLIC core. The gateway does not
```
```text
The notification only appear in lower-privilege xip registers if external interrupts
```
```text
have been delegated to the lower-privilege modes. +
```

Supports: PLIC semantics: IDs from 1 (0 = none); priority 0 = "never interrupt" (quoted from the priority section); lowest ID wins ties; source interrupts a context iff priority > threshold; 32-bit registers via lw/sw; register offsets (priority base+4*src, pending 0x1000, enable 0x2000 + 0x80*ctx, threshold 0x200000 + 0x1000*ctx, claim/complete +4); context numbering is platform-defined; claim returns the highest-priority pending ID (0 = none), clears the pending bit, works at any time regardless of threshold; completion = write the ID back to claim/complete, after which a still-asserted level source re-interrupts; M/S external interrupts reach lower modes only if delegated.

## S55
URL: https://raw.githubusercontent.com/qemu/qemu/master/hw/intc/sifive_plic.c

Quotes:
```text
.min_access_size = 4,
```
```text
.max_access_size = 4
```
```text
plic->source_priority[irq] = value % (plic->num_priorities + 1);
```
```text
* "MS,MS"          2 harts, 0-1 with M and S mode
```
```text
plic->addr_config[addrid].hartid = hartid;
```
```text
plic->addr_config[addrid].mode = m;
```
```text
addrid++;
```
```text
uint32_t max_prio = plic->target_priority[addrid];
```
```text
if (enabled && prio > max_prio) {
```
```text
sifive_plic_set_pending(plic, max_irq, false);
```
```text
sifive_plic_set_claimed(plic, value, false);
```
```text
uint32_t max_irq = sifive_plic_claimed(plic, addrid);
```

Supports: QEMU PLIC model: 4-byte accesses only (`.valid` min = max = 4); priorities are WARL modulo (num_priorities+1); contexts (addr_config) are numbered sequentially in hart-config string order, so "MS,MS" gives hart 0 M=ctx 0, S=ctx 1, hart 1 M=ctx 2, S=ctx 3 (derived from the addrid++ loop); a source fires only if prio > the context's threshold; a claim read clears pending and marks the source claimed, a write to claim/complete clears claimed. The claim read goes through `sifive_plic_claimed()`, which starts `max_prio` at the context's threshold and only accepts `prio > max_prio`, so unlike the spec text (claim not affected by the threshold) QEMU's claim does apply the threshold.

## S56
URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/entry.S

Quotes:
```text
csrrw tp, CSR_SCRATCH, tp
```
```text
bnez tp, .Lsave_context
```
```text
* If coming from userspace, preserve the user thread pointer and load
```
```text
* the kernel thread pointer.  If we came from the kernel, the scratch
```
```text
* register will contain 0, and we should continue on the current TP.
```
```text
* Set the scratch register to 0, so that if a recursive exception
```
```text
* occurs, the exception vector knows it came from the kernel
```
```text
csrw CSR_SCRATCH, x0
```
```text
andi s0, s0, SR_SPP
```
```text
* Save TP into the scratch register , so we can find the kernel data
```
```text
csrw CSR_SCRATCH, tp
```

Supports: Linux `handle_exception`: while user code runs sscratch holds the kernel tp, in the kernel it holds 0; entry swaps tp with sscratch and branches on non-zero (from U); after saving it writes 0 to sscratch so a nested trap reads as from-kernel; `ret_from_exception` writes tp back to sscratch only when the saved sstatus.SPP is 0 (returning to U). Linux swaps tp, not sp (fetched master 2026-12-02; the `sp` variant in section 6.1 is this skill's adaptation).

## S57
URL: https://raw.githubusercontent.com/qemu/qemu/master/docs/system/riscv/virt.rst

Quotes:
```text
Firmware images used for pflash must be exactly 32 MiB in size.
```
```text
MSIs. When not specified, this option is assumed to be "none" which selects
```
```text
SiFive PLIC to handle wired interrupts.
```

Supports: pflash firmware images must be exactly 32 MiB; the default aia=none selects the SiFive PLIC (aia=aplic/aplic-imsic replace it).

## S58
URL: https://raw.githubusercontent.com/qemu/qemu/v8.2.2/target/riscv/op_helper.c

Quotes:
```text
    if (riscv_cpu_cfg(env)->pmp &&
        !pmp_get_num_rules(env) && (prev_priv != PRV_M)) {
        riscv_raise_exception(env, RISCV_EXCP_INST_ACCESS_FAULT, GETPC());
    }
```

Supports: in QEMU v8.2.2 `helper_mret`, when the CPU has PMP, no PMP rule is active and MPP is not M, the `mret` itself raises instruction-access-fault (cause 1) while still in M, so mepc = the `mret` (fetched tag v8.2.2, 2026-12-02).
