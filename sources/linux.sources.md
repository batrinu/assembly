# Sources for references/linux-userspace.md

Each entry: id, the exact URL opened, verbatim quote(s) (inside code fences; tabs and runs of spaces are literal), and the claim the quote supports.
HTML pages were checked against their tag-stripped, entity-decoded text; kernel/glibc/psABI files are raw text.
Kernel files are from `master` (docs.kernel.org header at fetch time: 7.4.0-rc5; rendered pages: docs.kernel.org/arch/riscv/hwprobe.html, docs.kernel.org/admin-guide/binfmt-misc.html, www.qemu.org/docs/master/user/main.html are the HTML renderings of the .rst files cited); wording may drift, numbers should not.
`[E]` markers in the reference are not listed here: they are shown with their command next to the claim.


## S1 syscall(2) man page

URL: https://man7.org/linux/man-pages/man2/syscall.2.html

Claim: RISC-V: instruction ecall, syscall number in a7, result in a0, second result register a1, no separate error register ('-')

```text
riscv       ecall                 a7      a0   a1   -
```

Claim: RISC-V syscall arguments 1..6 are a0..a5; no 7th argument ('-')

```text
riscv         a0    a1    a2    a3    a4    a5    -
```

Claim: libc syscall() wrapper saves/restores registers

```text
saves CPU registers before making the system call,
```

Claim: libc syscall(): -1 return means error, errno holds the code (previous line ends 'A -1 return value')

```text
indicates an error, and an error number is stored in
```

Claim: the libc syscall() wrapper converts the kernel error into errno (sentence ends 'errno(3).')

```text
stores any error returned by the system call in
```


## S2 Linux arch/riscv/kernel/traps.c (do_trap_ecall_u)

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/traps.c

Claim: syscall number is read from a7

```text
long syscall = regs->a7;
```

Claim: kernel keeps the original a0 privately (orig_a0)

```text
regs->orig_a0 = regs->a0;
```

Claim: result defaults to -ENOSYS before dispatch

```text
regs->a0 = -ENOSYS;
```

Claim: vector state is discarded on every user ecall

```text
riscv_v_vstate_discard(regs);
```

Claim: out-of-range numbers are never dispatched, so a0 stays -ENOSYS

```text
if (syscall >= 0 && syscall < NR_syscalls) {
```


## S3 Linux arch/riscv/include/asm/syscall.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/include/asm/syscall.h

Claim: the syscall result is written to a0 (the only register the handler writes)

```text
regs->a0 = fn(regs);
```

Claim: an error is a0 in the IS_ERR_VALUE range, i.e. -errno

```text
return IS_ERR_VALUE(error) ? error : 0;
```

Claim: argument 1 is taken from orig_a0 because a0 is overwritten by the result

```text
args[0] = regs->orig_a0;
```


## S4 Linux include/linux/err.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/include/linux/err.h

Claim: MAX_ERRNO is 4095

```text
#define MAX_ERRNO	4095
```

Claim: error values are unsigned >= -MAX_ERRNO, i.e. -4095..-1

```text
#define IS_ERR_VALUE(x) unlikely((unsigned long)(void *)(x) >= (unsigned long)-MAX_ERRNO)
```


## S5 Linux arch/riscv/kernel/entry.S (ret_from_exception)

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/entry.S

Claim: return to user restores x6..x31 from pt_regs

```text
restore_from_x6_to_x31
```

Claim: x1 (ra) restored from pt_regs

```text
REG_L x1,  PT_RA(sp)
```

Claim: x2 (sp) restored from pt_regs

```text
REG_L x2,  PT_SP(sp)
```

Claim: x3 (gp) restored from pt_regs

```text
REG_L x3,  PT_GP(sp)
```

Claim: x4 (tp) restored from pt_regs

```text
REG_L x4,  PT_TP(sp)
```

Claim: x5 (t0) restored from pt_regs

```text
REG_L x5,  PT_T0(sp)
```


## S6 glibc sysdeps/unix/sysv/linux/riscv/sysdep.h

URL: https://raw.githubusercontent.com/bminor/glibc/master/sysdeps/unix/sysv/linux/riscv/sysdep.h

Claim: start of the glibc comment on the riscv error convention

```text
/* Performs a system call, handling errors by setting errno.  Linux indicates
```

Claim: Linux signals errors on riscv by a0 in -4095..-1

```text
errors by setting a0 to a value between -1 and -4095.  */
```

Claim: glibc error test: a0 unsigned-greater than -4096 is an error

```text
li a7, -4096;
```

Claim: (same sequence) unsigned compare against the error range

```text
bgtu a0, a7, .Lsyscall_error ## name;
```

Claim: without V the only declared clobber of a syscall is memory (plus the a0 output)

```text
# define __SYSCALL_CLOBBERS "memory"
```

Claim: with V, v0-v31 and vl, vtype, vxrm, vxsat are declared clobbered by a syscall

```text
"v30", "v31", "vl", "vtype", "vxrm", "vxsat", "memory"
```

Claim: a0 is the only register output of the syscall asm

```text
"+r" (__a0)
```

Claim: glibc looks up __vdso_riscv_hwprobe in the vDSO

```text
# define HAVE_RISCV_HWPROBE		"__vdso_riscv_hwprobe"
```

Claim: vDSO version node used for RV64 is LINUX_4.15

```text
#  define VDSO_NAME	"LINUX_4.15"
```


## S7 Linux Documentation/arch/riscv/vector.rst

URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/vector.rst

Claim: vector registers are clobbered by system calls (previous line: 'As indicated by version 1.0 of the V extension [1], vector registers are')

```text
clobbered by system calls.
```

Claim: detect V via the COMPAT_HWCAP_ISA_V bit of AT_HWCAP (ELF_HWCAP)

```text
please read :c:macro:`COMPAT_HWCAP_ISA_V` bit of :c:macro:`ELF_HWCAP` in the
```


## S8 include/uapi/asm-generic/unistd.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/include/uapi/asm-generic/unistd.h

Claim: generic table principle (1/3)

```text
 * As a basic principle, no duplication of functionality
```

Claim: generic table principle (2/3)

```text
 * should be added, e.g. we don't use lseek when llseek
```

Claim: generic table principle (3/3): legacy calls are not provided

```text
 * and implement the less feature-full calls in user space.
```

Claim: openat = 56

```text
#define __NR_openat 56
```

Claim: write = 64

```text
#define __NR_write 64
```

Claim: exit_group = 94

```text
#define __NR_exit_group 94
```

Claim: clone = 220

```text
#define __NR_clone 220
```

Claim: execve = 221

```text
#define __NR_execve 221
```

Claim: mmap = 222 (via __NR3264 alias on 64-bit)

```text
#define __NR3264_mmap 222
```

Claim: 64-bit mmap alias

```text
#define __NR_mmap __NR3264_mmap
```

Claim: clone3 = 435

```text
#define __NR_clone3 435
```

Claim: arch-specific syscalls start at 244 (riscv_hwprobe = +14, riscv_flush_icache = +15 in the packaged riscv uapi header)

```text
#define __NR_arch_specific_syscall 244
```


## S9 scripts/syscall.tbl

URL: https://raw.githubusercontent.com/torvalds/linux/master/scripts/syscall.tbl

Claim: riscv_hwprobe is syscall 258, ABI 'riscv'

```text
258	riscv	riscv_hwprobe			sys_riscv_hwprobe
```

Claim: riscv_flush_icache is syscall 259, ABI 'riscv'

```text
259	riscv	riscv_flush_icache		sys_riscv_flush_icache
```

Claim: getrlimit exists via the 'rlimit' ABI (enabled for riscv64)

```text
163	rlimit	getrlimit			sys_getrlimit			compat_sys_getrlimit
```

Claim: lseek = 62 (64-bit row)

```text
62	64	lseek				sys_lseek
```

Claim: mmap = 222 (64-bit row)

```text
222	64	mmap				sys_mmap
```

Claim: newfstatat = 79 (64-bit row)

```text
79	64	newfstatat			sys_newfstatat
```

Claim: openat = 56

```text
56	common	openat				sys_openat
```

Claim: table principle (1/3)

```text
# As a basic principle, no duplication of functionality
```

Claim: table principle (3/3)

```text
# and implement the less feature-full calls in user space.
```

Claim: fcntl = 25 (64-bit row)

```text
25	64	fcntl				sys_fcntl
```

Claim: ftruncate = 46 (64-bit row)

```text
46	64	ftruncate			sys_ftruncate
```

Claim: sendfile = 71 (64-bit row)

```text
71	64	sendfile			sys_sendfile64
```

Claim: fstat = 80 (64-bit row)

```text
80	64	fstat				sys_newfstat
```

Claim: riscv row 1 (a different call from the x86-64 call with the same number)

```text
1	common	io_destroy			sys_io_destroy
```

Claim: riscv row 2 (a different call from the x86-64 call with the same number)

```text
2	common	io_submit			sys_io_submit			compat_sys_io_submit
```

Claim: riscv row 39 (a different call from the x86-64 call with the same number)

```text
39	common	umount2				sys_umount
```

Claim: riscv row 60 (a different call from the x86-64 call with the same number)

```text
60	common	quotactl			sys_quotactl
```


## S10 arch/riscv/kernel/Makefile.syscalls

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/Makefile.syscalls

Claim: riscv64 additionally selects the riscv, rlimit and memfd_secret ABI rows of syscall.tbl

```text
syscall_abis_64 += riscv rlimit memfd_secret
```


## S11 scripts/Makefile.asm-headers

URL: https://raw.githubusercontent.com/torvalds/linux/master/scripts/Makefile.asm-headers

Claim: default 64-bit syscall ABIs are common and 64

```text
syscall_abis_64  += common,64
```


## S12 arch/riscv/include/uapi/asm/unistd.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/include/uapi/asm/unistd.h

Claim: riscv64 uses the generated asm/unistd_64.h

```text
#include <asm/unistd_64.h>
```


## S13 include/uapi/asm-generic/errno-base.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/include/uapi/asm-generic/errno-base.h

Claim: EPERM 1

```text
#define	EPERM		 1	/* Operation not permitted */
```

Claim: ENOENT 2

```text
#define	ENOENT		 2	/* No such file or directory */
```

Claim: EINTR 4

```text
#define	EINTR		 4	/* Interrupted system call */
```

Claim: EBADF 9

```text
#define	EBADF		 9	/* Bad file number */
```

Claim: EAGAIN 11

```text
#define	EAGAIN		11	/* Try again */
```

Claim: EFAULT 14

```text
#define	EFAULT		14	/* Bad address */
```

Claim: EINVAL 22

```text
#define	EINVAL		22	/* Invalid argument */
```

Claim: EPIPE 32

```text
#define	EPIPE		32	/* Broken pipe */
```

Claim: ERANGE 34

```text
#define	ERANGE		34	/* Math result not representable */
```

Claim: EIO 5

```text
#define	EIO		 5	/* I/O error */
```

Claim: ENOMEM 12

```text
#define	ENOMEM		12	/* Out of memory */
```

Claim: EACCES 13

```text
#define	EACCES		13	/* Permission denied */
```

Claim: EEXIST 17

```text
#define	EEXIST		17	/* File exists */
```


## S14 include/uapi/asm-generic/errno.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/include/uapi/asm-generic/errno.h

Claim: ENOSYS 38

```text
#define	ENOSYS		38	/* Invalid system call number */
```


## S15 include/uapi/linux/fcntl.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/include/uapi/linux/fcntl.h

Claim: AT_FDCWD = -100

```text
#define AT_FDCWD		-100    /* Special value for dirfd used to
```


## S16 include/uapi/asm-generic/fcntl.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/include/uapi/asm-generic/fcntl.h

Claim: O_WRONLY = 1

```text
#define O_WRONLY	(1 << 0)
```

Claim: O_CREAT = 1<<6

```text
#define O_CREAT		(1 << 6)	/* not fcntl */
```

Claim: O_TRUNC = 1<<9

```text
#define O_TRUNC		(1 << 9)	/* not fcntl */
```

Claim: O_APPEND = 1<<10

```text
#define O_APPEND	(1 << 10)
```

Claim: O_CLOEXEC = 1<<19

```text
#define O_CLOEXEC	(1 << 19)	/* set close_on_exec */
```

Claim: O_RDONLY = 0

```text
#define O_RDONLY	0
```


## S17 fs/binfmt_elf.c (create_elf_tables)

URL: https://raw.githubusercontent.com/torvalds/linux/master/fs/binfmt_elf.c

Claim: argc is the first word at the final sp

```text
/* Now, let's put argc (and argv, envp if appropriate) on the stack */
```

Claim: argc stored at sp, then argv pointers follow

```text
if (put_user(argc, sp++))
```

Claim: argv pointer array follows argc

```text
/* Populate list of argv pointers back to argv strings. */
```

Claim: envp pointer array follows the NULL after argv

```text
/* Populate list of envp pointers back to envp strings. */
```

Claim: the auxiliary vector is copied after envp's NULL

```text
if (copy_to_user(sp, mm->saved_auxv, ei_index * sizeof(elf_addr_t)))
```

Claim: auxv ends with AT_NULL (zero entry)

```text
/* AT_NULL is zero; clear the rest too */
```

Claim: initial sp is rounded down to 16 bytes (stack grows down)

```text
(((unsigned long) (sp - items)) &~ 15UL)
```

Claim: AT_PAGESZ entry

```text
NEW_AUX_ENT(AT_PAGESZ, ELF_EXEC_PAGESIZE);
```

Claim: AT_RANDOM entry

```text
NEW_AUX_ENT(AT_RANDOM, (elf_addr_t)(unsigned long)u_rand_bytes);
```

Claim: AT_HWCAP entry

```text
NEW_AUX_ENT(AT_HWCAP, ELF_HWCAP);
```

Claim: AT_EXECFN entry

```text
NEW_AUX_ENT(AT_EXECFN, bprm->exec);
```

Claim: AT_PLATFORM is only emitted when the arch defines a platform string

```text
if (k_platform) {
```


## S18 include/uapi/linux/auxvec.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/include/uapi/linux/auxvec.h

Claim: AT_NULL 0

```text
#define AT_NULL   0	/* end of vector */
```

Claim: AT_PHDR 3

```text
#define AT_PHDR   3	/* program headers for program */
```

Claim: AT_PHENT 4

```text
#define AT_PHENT  4	/* size of program header entry */
```

Claim: AT_PHNUM 5

```text
#define AT_PHNUM  5	/* number of program headers */
```

Claim: AT_PAGESZ 6

```text
#define AT_PAGESZ 6	/* system page size */
```

Claim: AT_BASE 7

```text
#define AT_BASE   7	/* base address of interpreter */
```

Claim: AT_ENTRY 9

```text
#define AT_ENTRY  9	/* entry point of program */
```

Claim: AT_HWCAP 16

```text
#define AT_HWCAP  16    /* arch dependent hints at CPU capabilities */
```

Claim: AT_CLKTCK 17

```text
#define AT_CLKTCK 17	/* frequency at which times() increments */
```

Claim: AT_SECURE 23

```text
#define AT_SECURE 23   /* secure mode boolean */
```

Claim: AT_RANDOM 25

```text
#define AT_RANDOM 25	/* address of 16 random bytes */
```

Claim: AT_HWCAP2 26

```text
#define AT_HWCAP2 26	/* extension of AT_HWCAP */
```

Claim: AT_EXECFN 31

```text
#define AT_EXECFN  31	/* filename of program */
```


## S19 arch/riscv/include/uapi/asm/auxvec.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/include/uapi/asm/auxvec.h

Claim: riscv vDSO base: AT_SYSINFO_EHDR = 33

```text
#define AT_SYSINFO_EHDR 33
```

Claim: AT_L1I_CACHESIZE = 40

```text
#define AT_L1I_CACHESIZE	40
```

Claim: AT_L3_CACHEGEOMETRY = 47 (cache entries 40..47)

```text
#define AT_L3_CACHEGEOMETRY	47
```

Claim: AT_MINSIGSTKSZ = 51

```text
#define AT_MINSIGSTKSZ		51
```


## S20 arch/riscv/kernel/process.c (start_thread)

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/process.c

Claim: start_thread() is where exec sets the initial user registers

```text
void start_thread(struct pt_regs *regs, unsigned long pc,
```

Claim: sets status

```text
regs->status = SR_PIE;
```

Claim: sets the entry pc

```text
regs->epc = pc;
```

Claim: sets sp; no other general-purpose register is written in this function

```text
regs->sp = sp;
```


## S21 glibc sysdeps/riscv/start.S

URL: https://raw.githubusercontent.com/bminor/glibc/master/sysdeps/riscv/start.S

Claim: start of the comment on a0 at entry

```text
/* The entry point's job is to call __libc_start_main.  Per the ABI,
```

Claim: per the ABI a0 holds rtld_fini at _start (dynamic executables)

```text
a0 contains the address of a function to be passed to atexit.
```

Claim: _start moves it to a5 for __libc_start_main

```text
mv    a5, a0  /* rtld_fini.  */
```

Claim: argc is at 0(sp)

```text
REG_L a1, 0(sp)      /* argc.  */
```

Claim: argv is sp+8

```text
addi  a2, sp, SZREG  /* argv.  */
```

Claim: _start calls __libc_start_main

```text
call  __libc_start_main@plt
```

Claim: _start initialises gp itself

```text
lla   gp, __global_pointer$
```

Claim: while disabling linker relaxation around the gp setup

```text
.option norelax
```

Claim: _start calls load_gp (which sets gp) before anything else

```text
call  load_gp
```

Claim: _start aligns sp before calling __libc_start_main

```text
andi  sp, sp, ALMASK /* Align stack. */
```

Claim: a6 = stack_end = sp (after the alignment)

```text
mv    a6, sp  /* stack_end.  */
```

Claim: main is loaded into a0 (non static-PIE case)

```text
la   a0, main
```


## S23 execve(2) man page

URL: https://man7.org/linux/man-pages/man2/execve.2.html

Claim: argv[argc] is NULL (sentence continues 'argv[argc] will be a null pointer.)')

```text
by a null pointer.  (Thus, in the new program,
```

Claim: envp is NULL-terminated (previous words: 'The envp')

```text
array must be terminated by a null pointer.
```


## S24 RISC-V psABI: riscv-cc.adoc

URL: https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc

Claim: syscall ABI is outside the psABI

```text
The calling convention for system calls does not fall within the scope of this
```

Claim: sp preserved

```text
| x2        | sp           | Stack pointer          | Yes
```

Claim: gp unallocatable

```text
| x3        | gp           | Global pointer         | -- (Unallocatable)
```

Claim: tp unallocatable

```text
| x4        | tp           | Thread pointer         | -- (Unallocatable)
```

Claim: t0-t2 not preserved

```text
| x5 - x7   | t0 - t2      | Temporary registers    | No
```

Claim: s0-s1 preserved

```text
| x8 - x9   | s0 - s1      | Callee-saved registers | Yes
```

Claim: a0-a7 not preserved

```text
| x10 - x17 | a0 - a7      | Argument registers     | No
```

Claim: s2-s11 preserved

```text
| x18 - x27 | s2 - s11     | Callee-saved registers | Yes
```

Claim: t3-t6 not preserved

```text
| x28 - x31 | t3 - t6      | Temporary registers    | No
```

Claim: tp/gp must not be modified

```text
In the standard ABI, procedures should not modify the integer registers tp and
```

Claim: integer args a0-a7, return in a0/a1

```text
a0-a7, the first two of which are also used to return values.
```

Claim: FP args fa0-fa7 (hardware FP convention)

```text
argument registers, fa0-fa7, the first two of which are also used to return
```

Claim: variadic arguments use the integer convention (this line continues 'Variadic' from the previous line)

```text
arguments are passed according to the integer calling convention.
```

Claim: stack pointer 16-byte aligned at procedure entry

```text
be aligned to a 128-bit boundary upon procedure entry.
```

Claim: narrow ints are widened (1/3)

```text
When passed in registers or on the stack, integer scalars narrower than XLEN
```

Claim: narrow ints are widened (2/3)

```text
bits are widened according to the sign of their type up to 32 bits, then
```

Claim: narrow ints are widened (3/3)

```text
sign-extended to XLEN bits.
```

Claim: a frame pointer, if used, is x8 = s0 and stays callee-saved

```text
it must reside in x8 (s0); the register remains callee-saved.
```


## S25 Linux RISC-V hardware probing interface

URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/hwprobe.rst

Claim: syscall prototype

```text
long sys_riscv_hwprobe(struct riscv_hwprobe *pairs, size_t pair_count,
```

Claim: userspace fills keys, kernel fills values

```text
must prepopulate the key field for each element, and the kernel will fill in the
```

Claim: unknown key handling (1/2)

```text
value if the key is recognized. If a key is unknown to the kernel, its key field
```

Claim: unknown key handling (2/2)

```text
will be cleared to -1, and its value set to 0. The CPU set is defined by
```

Claim: NULL/0 means all online CPUs (1/2)

```text
Usermode can supply NULL for ``cpus`` and 0 for ``cpusetsize`` as a shortcut for
```

Claim: NULL/0 means all online CPUs (2/2)

```text
all online CPUs. The currently supported flags are:
```

Claim: value-like keys are -1 if CPUs differ; boolean-like keys are ANDed (1/2)

```text
have the same value. Otherwise -1 will be returned. For boolean-like keys, the
```

Claim: boolean-like keys are ANDed (2/2)

```text
value returned will be a logical AND of the values for the specified CPUs.
```

Claim: WHICH_CPUS flag

```text
* :c:macro:`RISCV_HWPROBE_WHICH_CPUS`: This flag basically reverses the behavior
```

Claim: other flags must be zero

```text
All other flags are reserved for future compatibility and must be zero.
```

Claim: return convention

```text
On success 0 is returned, on failure a negative error code is returned.
```

Claim: fence.i caveat (1/2)

```text
* The ``fence.i`` instruction cannot be directly executed by userspace
```

Claim: fence.i caveat (2/2)

```text
kernel-controlled mechanism such as the vDSO).
```

Claim: fence.i caveat, the sentence as quoted in the reference (pitfall 8)

```text
(it may still be executed in userspace via a
      kernel-controlled mechanism such as the vDSO).
```

Claim: CPUPERF_0 is deprecated

```text
* :c:macro:`RISCV_HWPROBE_KEY_CPUPERF_0`: Deprecated.  Returns similar values to
```

Claim: TIME_CSR_FREQ

```text
* :c:macro:`RISCV_HWPROBE_KEY_TIME_CSR_FREQ`: Frequency (in Hz) of `time CSR`.
```

Claim: HIGHEST_VIRT_ADDRESS

```text
* :c:macro:`RISCV_HWPROBE_KEY_HIGHEST_VIRT_ADDRESS`: An unsigned long which
```

Claim: MVENDORID

```text
* :c:macro:`RISCV_HWPROBE_KEY_MVENDORID`: Contains the value of ``mvendorid``,
```


## S26 Linux arch/riscv/include/uapi/asm/hwprobe.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/include/uapi/asm/hwprobe.h

Claim: struct riscv_hwprobe { __s64 key; __u64 value; }

```text
struct riscv_hwprobe {
```

Claim: key 0

```text
#define RISCV_HWPROBE_KEY_MVENDORID	0
```

Claim: key 3

```text
#define RISCV_HWPROBE_KEY_BASE_BEHAVIOR	3
```

Claim: key 4

```text
#define RISCV_HWPROBE_KEY_IMA_EXT_0	4
```

Claim: IMA_EXT_0 bit 0

```text
#define		RISCV_HWPROBE_IMA_FD		_BITULL(0)
```

Claim: IMA_EXT_0 bit 1

```text
#define		RISCV_HWPROBE_IMA_C		_BITULL(1)
```

Claim: IMA_EXT_0 bit 2

```text
#define		RISCV_HWPROBE_IMA_V		_BITULL(2)
```

Claim: IMA_EXT_0 bit 3

```text
#define		RISCV_HWPROBE_EXT_ZBA		_BITULL(3)
```

Claim: IMA_EXT_0 bit 4

```text
#define		RISCV_HWPROBE_EXT_ZBB		_BITULL(4)
```

Claim: IMA_EXT_0 bit 5

```text
#define		RISCV_HWPROBE_EXT_ZBS		_BITULL(5)
```

Claim: IMA_EXT_0 bit 26

```text
#define		RISCV_HWPROBE_EXT_ZVKT		_BITULL(26)
```

Claim: IMA_EXT_0 bit 35

```text
#define		RISCV_HWPROBE_EXT_ZICOND	_BITULL(35)
```

Claim: IMA_EXT_0 bit 63

```text
#define		RISCV_HWPROBE_EXT_ZICFILP	_BITULL(63)
```

Claim: key 5

```text
#define RISCV_HWPROBE_KEY_CPUPERF_0	5
```

Claim: key 6

```text
#define RISCV_HWPROBE_KEY_ZICBOZ_BLOCK_SIZE	6
```

Claim: key 7

```text
#define RISCV_HWPROBE_KEY_HIGHEST_VIRT_ADDRESS	7
```

Claim: key 8

```text
#define RISCV_HWPROBE_KEY_TIME_CSR_FREQ	8
```

Claim: key 9

```text
#define RISCV_HWPROBE_KEY_MISALIGNED_SCALAR_PERF	9
```

Claim: key 10

```text
#define RISCV_HWPROBE_KEY_MISALIGNED_VECTOR_PERF	10
```

Claim: key 11

```text
#define RISCV_HWPROBE_KEY_VENDOR_EXT_THEAD_0	11
```

Claim: key 12

```text
#define RISCV_HWPROBE_KEY_ZICBOM_BLOCK_SIZE	12
```

Claim: key 13

```text
#define RISCV_HWPROBE_KEY_VENDOR_EXT_SIFIVE_0	13
```

Claim: key 14

```text
#define RISCV_HWPROBE_KEY_VENDOR_EXT_MIPS_0	14
```

Claim: key 15

```text
#define RISCV_HWPROBE_KEY_ZICBOP_BLOCK_SIZE	15
```

Claim: key 16

```text
#define RISCV_HWPROBE_KEY_IMA_EXT_1		16
```

Claim: misaligned scalar perf value 3 = fast

```text
#define		RISCV_HWPROBE_MISALIGNED_SCALAR_FAST		3
```

Claim: IMA_EXT_0 bits 6..35 (ZICBOZ 6, ZBC 7, ZBKB 8, ZBKC 9, ZBKX 10, ZKND 11, ZKNE 12, ZKNH 13, ZKSED 14, ZKSH 15, ZKT 16, ZVBB 17, ZVBC 18, ZVKB 19, ZVKG 20, ZVKNED 21, ZVKNHA 22, ZVKNHB 23, ZVKSED 24, ZVKSH 25, ZVKT 26, ZFH 27, ZFHMIN 28, ZIHINTNTL 29, ZVFH 30, ZVFHMIN 31, ZFA 32, ZTSO 33, ZACAS 34, ZICOND 35); the header also defines bits 36..63 (ZIHINTPAUSE .. ZICFILP) and IMA_EXT_1 bits 0..7 (ZICFISS, ZICCLSM, ZICCAMOA, ZICCIF, ZICCRSE, ZA64RS, B, ZIC64B)

```text
#define		RISCV_HWPROBE_EXT_ZICBOZ	_BITULL(6)
#define		RISCV_HWPROBE_EXT_ZBC		_BITULL(7)
#define		RISCV_HWPROBE_EXT_ZBKB		_BITULL(8)
#define		RISCV_HWPROBE_EXT_ZBKC		_BITULL(9)
#define		RISCV_HWPROBE_EXT_ZBKX		_BITULL(10)
#define		RISCV_HWPROBE_EXT_ZKND		_BITULL(11)
#define		RISCV_HWPROBE_EXT_ZKNE		_BITULL(12)
#define		RISCV_HWPROBE_EXT_ZKNH		_BITULL(13)
#define		RISCV_HWPROBE_EXT_ZKSED		_BITULL(14)
#define		RISCV_HWPROBE_EXT_ZKSH		_BITULL(15)
#define		RISCV_HWPROBE_EXT_ZKT		_BITULL(16)
#define		RISCV_HWPROBE_EXT_ZVBB		_BITULL(17)
#define		RISCV_HWPROBE_EXT_ZVBC		_BITULL(18)
#define		RISCV_HWPROBE_EXT_ZVKB		_BITULL(19)
#define		RISCV_HWPROBE_EXT_ZVKG		_BITULL(20)
#define		RISCV_HWPROBE_EXT_ZVKNED	_BITULL(21)
#define		RISCV_HWPROBE_EXT_ZVKNHA	_BITULL(22)
#define		RISCV_HWPROBE_EXT_ZVKNHB	_BITULL(23)
#define		RISCV_HWPROBE_EXT_ZVKSED	_BITULL(24)
#define		RISCV_HWPROBE_EXT_ZVKSH		_BITULL(25)
#define		RISCV_HWPROBE_EXT_ZVKT		_BITULL(26)
#define		RISCV_HWPROBE_EXT_ZFH		_BITULL(27)
#define		RISCV_HWPROBE_EXT_ZFHMIN	_BITULL(28)
#define		RISCV_HWPROBE_EXT_ZIHINTNTL	_BITULL(29)
#define		RISCV_HWPROBE_EXT_ZVFH		_BITULL(30)
#define		RISCV_HWPROBE_EXT_ZVFHMIN	_BITULL(31)
#define		RISCV_HWPROBE_EXT_ZFA		_BITULL(32)
#define		RISCV_HWPROBE_EXT_ZTSO		_BITULL(33)
#define		RISCV_HWPROBE_EXT_ZACAS		_BITULL(34)
#define		RISCV_HWPROBE_EXT_ZICOND	_BITULL(35)
```


## S27 Linux RISC-V Linux User ABI (uabi)

URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/uabi.rst

Claim: cpuinfo isa line semantics

```text
The "isa" line in /proc/cpuinfo describes the lowest common denominator of
```

Claim: presence in cpuinfo (1/1; sentence continues 'has the described capability.')

```text
In both lines, the presence of an extension guarantees only that the hardware
```

Claim: absence caveat (1/2)

```text
Inversely, the absence of an extension in these lines does not necessarily mean
```

Claim: absence caveat (2/2)

```text
the hardware does not support that feature. The running kernel may not recognize
```

Claim: misaligned scalar accesses work but may be slow

```text
Misaligned scalar accesses are supported in userspace, but they may perform
```

Claim: misaligned vector accesses need Zicclsm

```text
poorly.  Misaligned vector accesses are only supported if the Zicclsm extension
```


## S28 vdso(7) man page

URL: https://man7.org/linux/man-pages/man7/vdso.7.html

Claim: vDSO base via auxv (1/3)

```text
The base address of the vDSO (if one exists) is passed by the
```

Claim: vDSO base via auxv (2/3)

```text
kernel to each program in the initial auxiliary vector (see
```

Claim: vDSO base via auxv (3/3: rendered text continues 'getauxval(3)), via the AT_SYSINFO_EHDR tag.')

```text
tag.
```

Claim: do not assume a fixed address

```text
You must not assume the vDSO is mapped at any particular location
```

Claim: symbol lookup needs the version (1/2)

```text
Thus, when looking up a symbol in the vDSO, you must always
```

Claim: symbol lookup needs the version (2/2)

```text
include the version to match the ABI you expect.
```

Claim: vDSO functions use the C calling convention

```text
You use the standard C calling conventions when calling any of
```

Claim: vDSO name on riscv

```text
riscv      linux-vdso.so.1
```

Claim: riscv vDSO symbol list in the man page (rt_sigreturn, gettimeofday, clock_gettime, clock_getres, getcpu, flush_icache)

```text
__vdso_rt_sigreturn    LINUX_4.15
```

Claim: flush_icache listed for riscv

```text
__vdso_flush_icache    LINUX_4.15
```

Claim: vDSO calls are invisible to seccomp (previous line: 'that are exported by the vDSO will not appear in the trace output.')

```text
Those system calls will likewise not be visible to
```

Claim: the kernel maps the vDSO into all user-space applications

```text
library that the kernel automatically maps into the address space
```

Claim: the vDSO is an ELF image, so symbol lookup works

```text
Since the vDSO is a fully formed ELF image, you can do symbol
```

Claim: the vDSO name should not be hardcoded

```text
should not matter to any code, so do not hardcode it.
```


## S29 Linux arch/riscv/kernel/vdso/vdso.lds.S

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/vdso/vdso.lds.S

Claim: version node

```text
LINUX_4.15 {
```

Claim: exported

```text
__vdso_rt_sigreturn;
```

Claim: exported (RV64, HAS_VGETTIMEOFDAY)

```text
__vdso_gettimeofday;
```

Claim: exported

```text
__vdso_clock_gettime;
```

Claim: exported

```text
__vdso_clock_getres;
```

Claim: exported

```text
__vdso_getcpu;
```

Claim: exported

```text
__vdso_flush_icache;
```

Claim: exported unless COMPAT_VDSO

```text
__vdso_riscv_hwprobe;
```

Claim: exported when CONFIG_VDSO_GETRANDOM

```text
__vdso_getrandom;
```

Claim: getrandom condition

```text
#if defined(CONFIG_VDSO_GETRANDOM) && !defined(COMPAT_VDSO)
```

Claim: vDSO linker script emits .gnu.hash (GNU hash table for symbol lookup)

```text
.gnu.hash	: { *(.gnu.hash) }
```

Claim: vDSO linker script emits .dynsym

```text
.dynsym		: { *(.dynsym) }
```

Claim: vDSO linker script emits .dynstr

```text
.dynstr		: { *(.dynstr) }
```

Claim: vDSO linker script emits .gnu.version (symbol versions)

```text
.gnu.version	: { *(.gnu.version) }
```


## S30 Linux arch/riscv/kernel/vdso/flush_icache.S

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/vdso/flush_icache.S

Claim: prototype

```text
/* int __vdso_flush_icache(void *start, void *end, unsigned long flags); */
```

Claim: SMP kernels use the syscall

```text
#ifdef CONFIG_SMP
```

Claim: on SMP kernels __vdso_flush_icache is just the riscv_flush_icache syscall (no userspace fast path)

```text
li a7, __NR_riscv_flush_icache
```

Claim: uniprocessor kernels execute fence.i directly in the vDSO

```text
fence.i
```


## S31 Linux arch/riscv/kernel/vdso/hwprobe.c

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/vdso/hwprobe.c

Claim: vDSO hwprobe falls back to the syscall (1/3)

```text
* Defer to the syscall for exotic requests. The vdso has answers
```

Claim: (2/3)

```text
* stashed away only for the "all cpus" case. If all CPUs are
```

Claim: condition for the fallback

```text
if ((flags != 0) || (!all_cpus && !avd->homogeneous_cpus))
```

Claim: the fallback call

```text
return riscv_hwprobe(pairs, pair_count, cpusetsize, cpus, flags);
```

Claim: the vDSO fast path also answers an unknown key with key -1, value 0 and returns 0 (riscv_vdso_get_values)

```text
			p->key = -1;
			p->value = 0;
```

Claim: exported function, same signature as the syscall

```text
int __vdso_riscv_hwprobe(struct riscv_hwprobe *pairs, size_t pair_count,
```

Claim: (3/3 of the get_values comment) with homogeneous CPUs the vDSO answers any mask

```text
	 * homogeneous, then this function can handle requests for arbitrary
```

Claim: the exported function sends RISCV_HWPROBE_WHICH_CPUS to riscv_vdso_get_cpus; the flags != 0 test above is only in riscv_vdso_get_values

```text
	if (flags & RISCV_HWPROBE_WHICH_CPUS)
		return riscv_vdso_get_cpus(pairs, pair_count, cpusetsize,
```

Claim: riscv_vdso_get_cpus returns -EINVAL itself for a NULL or zero-size CPU set

```text
	if (!cpusetsize || !cpus)
		return -EINVAL;
```

Claim: riscv_vdso_get_cpus defers to the syscall only for an empty mask, other flag bits, or heterogeneous CPUs (fetched 2026-12-02)

```text
	if (empty_cpus || flags != RISCV_HWPROBE_WHICH_CPUS || !avd->homogeneous_cpus)
		return riscv_hwprobe(pairs, pair_count, cpusetsize, cpus, flags);
```


## S32 __riscv_flush_icache(3) man page

URL: https://man7.org/linux/man-pages/man3/__riscv_flush_icache.3.html

Claim: __riscv_flush_icache() (1/2)

```text
enforces ordering between stores and
```

Claim: (2/2)

```text
instruction cache fetches.
```


## S33 Linux kernel/fork.c (sys_clone)

URL: https://raw.githubusercontent.com/torvalds/linux/master/kernel/fork.c

Claim: variant used when the arch selects CLONE_BACKWARDS

```text
#ifdef CONFIG_CLONE_BACKWARDS
```

Claim: clone argument order: flags, newsp (stack)

```text
SYSCALL_DEFINE5(clone, unsigned long, clone_flags, unsigned long, newsp,
```

Claim: then parent_tid

```text
int __user *, parent_tidptr,
```

Claim: then tls

```text
unsigned long, tls,
```

Claim: then child_tid

```text
int __user *, child_tidptr)
```


## S34 Linux arch/riscv/Kconfig

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/Kconfig

Claim: riscv selects CLONE_BACKWARDS

```text
select CLONE_BACKWARDS
```


## S35 clone(2) man page

URL: https://man7.org/linux/man-pages/man2/clone.2.html

Claim: raw clone with a NULL stack: the child uses a (next line) duplicate of the parent's stack

```text
In this case, the child uses a
```

Claim: NULL stack => COW copy of the parent's stack

```text
duplicate of the parent's stack.  (Copy-on-write semantics ensure
```

Claim: the page lists per-arch argument-order variants (riscv is not named)

```text
detailed in the following paragraphs.
```


## S36 exit_group(2) man page

URL: https://man7.org/linux/man-pages/man2/exit_group.2.html

Claim: exit_group ends all threads of the process

```text
This system call terminates all threads in the calling process's
```


## S37 write(2) man page

URL: https://man7.org/linux/man-pages/man2/write.2.html

Claim: short writes are possible (sentence starts 'The number of bytes written may be less than count if, for')

```text
example, there is insufficient space on the underlying physical
```

Claim: partial writes happen; caller can make another write() call (a few lines further)

```text
bytes.  Such partial writes can occur for various reasons; for
```


## S38 Linux arch/riscv/include/uapi/asm/hwcap.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/include/uapi/asm/hwcap.h

Claim: AT_HWCAP bit for V is 'V'-'A'

```text
#define COMPAT_HWCAP_ISA_V	(1 << ('V' - 'A'))
```

Claim: single-letter extensions map to bit letter-'A'

```text
#define COMPAT_HWCAP_ISA_I	(1 << ('I' - 'A'))
```

Claim: C

```text
#define COMPAT_HWCAP_ISA_C	(1 << ('C' - 'A'))
```


## S40 Ubuntu noble package page: libc6-dev-riscv64-cross

URL: https://packages.ubuntu.com/noble/libc6-dev-riscv64-cross

Claim: the package exists under exactly this name in noble (Linux Mint 22.x base)

```text
Package: libc6-dev-riscv64-cross
```


## S41 Ubuntu noble package page: qemu-user-static

URL: https://packages.ubuntu.com/noble/qemu-user-static

Claim: the package exists under exactly this name in noble (Linux Mint 22.x base)

```text
Package: qemu-user-static
```

Claim: the package is in the universe component

```text
published in section universe
```


## S42 Ubuntu noble package page: qemu-user

URL: https://packages.ubuntu.com/noble/qemu-user

Claim: the package exists under exactly this name in noble (Linux Mint 22.x base)

```text
Package: qemu-user
```

Claim: the package is in the universe component

```text
published in section universe
```


## S43 Ubuntu noble package page: gdb-multiarch

URL: https://packages.ubuntu.com/noble/gdb-multiarch

Claim: the package exists under exactly this name in noble (Linux Mint 22.x base)

```text
Package: gdb-multiarch
```

Claim: the package is in the universe component

```text
published in section universe
```


## S44 Ubuntu noble package page: binutils-riscv64-linux-gnu

URL: https://packages.ubuntu.com/noble/binutils-riscv64-linux-gnu

Claim: the package exists under exactly this name in noble (Linux Mint 22.x base)

```text
Package: binutils-riscv64-linux-gnu
```


## S45 Ubuntu noble package page: gcc-riscv64-linux-gnu

URL: https://packages.ubuntu.com/noble/gcc-riscv64-linux-gnu

Claim: the package exists under exactly this name in noble (Linux Mint 22.x base)

```text
Package: gcc-riscv64-linux-gnu
```


## S46 Ubuntu noble package page: libc6-riscv64-cross

URL: https://packages.ubuntu.com/noble/libc6-riscv64-cross

Claim: the package exists under exactly this name in noble (Linux Mint 22.x base)

```text
Package: libc6-riscv64-cross
```


## S49 Ubuntu noble package page: libgcc-13-dev-riscv64-cross

URL: https://packages.ubuntu.com/noble/libgcc-13-dev-riscv64-cross

Claim: the package exists under exactly this name in noble (Linux Mint 22.x base)

```text
Package: libgcc-13-dev-riscv64-cross
```


## S50 Ubuntu noble package page: qemu-user-binfmt

URL: https://packages.ubuntu.com/noble/qemu-user-binfmt

Claim: the package exists under exactly this name in noble (Linux Mint 22.x base)

```text
Package: qemu-user-binfmt
```

Claim: the package is in the universe component

```text
published in section universe
```


## S47 Kernel binfmt_misc documentation

URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/admin-guide/binfmt-misc.rst

Claim: registration string format

```text
:name:type:offset:magic:mask:interpreter:flags
```

Claim: mount command

```text
mount -t binfmt_misc none /proc/sys/fs/binfmt_misc
```

Claim: flag P (rst: ``P`` - preserve-argv[0])

```text
- preserve-argv[0]
```

Claim: flag O

```text
- open-binary
```

Claim: flag C

```text
- credentials
```

Claim: flag F

```text
- fix binary
```

Claim: without P, argv[0] is overwritten (1/2)

```text
Legacy behavior of binfmt_misc is to overwrite
```

Claim: without P, argv[0] is overwritten with the binary path (2/2)

```text
the original argv[0] with the full path to the binary. When this
```

Claim: ordering

```text
Think about the order of adding entries! Later added entries are matched first!
```


## S48 QEMU user-mode emulation: Linux user space emulator

URL: https://raw.githubusercontent.com/qemu/qemu/master/docs/user/main.rst

Claim: command-line synopsis (documented under the qemu-i386 example name)

```text
qemu-i386 [-h] [-d] [-L path] [-s size] [-cpu model] [-g endpoint] [-B offset] [-R size] program [arguments...]
```

Claim: -L sets the ELF interpreter prefix (sysroot)

```text
Set the x86 elf interpreter prefix (default=/usr/local/qemu-i386)
```

Claim: -cpu

```text
Select CPU model (-cpu help for list and additional feature
```

Claim: -E

```text
Set environment var to value.
```

Claim: -d

```text
Activate logging of the specified items (use '-d help' for a list of
```

Claim: -g

```text
Wait gdb connection to a port (e.g.,
```

Claim: -one-insn-per-tb

```text
Run the emulation with one guest instruction per translation block.
```

Claim: QEMU_STRACE

```text
Print system calls and arguments similar to the 'strace' program
```

Claim: real strace does not work under qemu-user (1/2)

```text
(NOTE: the actual 'strace' program will not work because the user
```

Claim: (2/2)

```text
space emulator hasn't implemented ptrace). At the moment this is
```

Claim: master docs only: -g endpoint accepts ,suspend=n (absent from the v8.2.2 docs; the 8.2.2 binary here kept waiting)

```text
If the endpoint address is followed by ``,suspend=n`` (e.g.,
```


## S51 Linux arch/riscv/include/asm/elf.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/include/asm/elf.h

Claim: no platform string on riscv => no AT_PLATFORM

```text
#define ELF_PLATFORM	(NULL)
```

Claim: AT_HWCAP value comes from riscv_get_elf_hwcap()

```text
#define ELF_HWCAP	riscv_get_elf_hwcap()
```

Claim: riscv adds AT_SYSINFO_EHDR (vDSO) via ARCH_DLINFO

```text
NEW_AUX_ENT(AT_SYSINFO_EHDR,
```


## S52 Linux arch/riscv/include/asm/vector.h (__riscv_v_vstate_discard)

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/include/asm/vector.h

Claim: the vstate discard sets vtype to an invalid value (bit BITS_PER_LONG-1)

```text
unsigned long vl, vtype_inval = 1UL << (BITS_PER_LONG - 1);
```

Claim: ...and fills vector registers with all-ones (v0 shown; v8, v16, v24 likewise with m8 grouping)

```text
"vmv.v.i	v0, -1\n\t"
```

Claim: the discard runs only when the task's V state is not Off (riscv_v_vstate_discard; fetched 2026-12-02)

```text
	if (riscv_v_vstate_query(regs)) {
		__riscv_v_vstate_discard();
```


## S53 RISC-V V extension spec (v-spec.adoc)

URL: https://raw.githubusercontent.com/riscv/riscv-v-spec/master/v-spec.adoc

Claim: vlenb is CSR 0xC22, user read-only, holds VLEN/8

```text
| 0xC22 | URO | vlenb  | XLEN | VLEN/8 (vector register length in bytes)
```

Claim: the vill bit is bit XLEN-1 of vtype

```text
NOTE: The `vill` bit is held in bit XLEN-1 of the CSR to support
```

Claim: with vill set, vector instructions that depend on vtype raise illegal-instruction (previous line: "If the `vill` bit is set, then any attempt to execute a vector instruction")

```text
that depends upon `vtype` will raise an illegal-instruction exception.
```


## S54 _exit(2) man page

URL: https://man7.org/linux/man-pages/man2/_exit.2.html

Claim: the raw Linux exit system call ends only the calling thread (2/2)

```text
_exit() system call terminates only the calling thread, and
```

Claim: (1/2)

```text
By contrast with the C library wrapper function, the raw Linux
```


## S55 Linux arch/riscv/kernel/sys_hwprobe.c (hwprobe_one_pair, hwprobe_get_values)

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/sys_hwprobe.c

Claim: unknown keys do not fail the syscall (1/2)

```text
* For forward compatibility, unknown keys don't fail the whole
```

Claim: (2/2): key set to -1, value to 0

```text
* call, but get their element key set to -1 and value set to 0
```

Claim: the unknown-key `default:` case writes key -1, value 0 (the loop in hwprobe_get_values then ends with `return 0;`, so the call itself succeeds)

```text
	default:
		pair->key = -1;
		pair->value = 0;
```

Claim: flags != 0 is rejected with -EINVAL in the value-lookup path

```text
if (flags != 0)
		return -EINVAL;
```


## S56 Linux arch/riscv/kernel/vdso/Makefile

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/vdso/Makefile

Claim: the vgettimeofday symbols (gettimeofday, clock_gettime, clock_getres) are built only for CONFIG_64BIT

```text
ifdef CONFIG_64BIT
```

Claim: (same)

```text
vdso-syms += vgettimeofday
```


## S57 glibc sysdeps/nptl/libc_start_call_main.h

URL: https://raw.githubusercontent.com/bminor/glibc/master/sysdeps/nptl/libc_start_call_main.h

Claim: glibc calls main with (argc, argv, envp)

```text
result = main (argc, argv, __environ MAIN_AUXVEC_PARAM);
```


## S58 Linux include/uapi/asm-generic/signal.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/include/uapi/asm-generic/signal.h

Claim: SIGCHLD = 17

```text
#define SIGCHLD		17
```


## S59 Linux include/uapi/linux/sched.h

URL: https://raw.githubusercontent.com/torvalds/linux/master/include/uapi/linux/sched.h

Claim: CLONE_PARENT_SETTID = 0x00100000

```text
#define CLONE_PARENT_SETTID	0x00100000	/* set the TID in the parent */
```


## S60 Linux arch/riscv/kernel/vdso/sys_hwprobe.S

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/kernel/vdso/sys_hwprobe.S

Claim: the `riscv_hwprobe` function that the vDSO falls back to is a bare syscall stub

```text
li a7, __NR_riscv_hwprobe
```


## S61 Linux arch/x86/entry/syscalls/syscall_64.tbl

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/x86/entry/syscalls/syscall_64.tbl

Claim: x86-64 write = 1

```text
1	common	write			sys_write
```

Claim: x86-64 open = 2

```text
2	common	open			sys_open
```

Claim: x86-64 getpid = 39

```text
39	common	getpid			sys_getpid
```

Claim: x86-64 exit = 60

```text
60	common	exit			sys_exit
```


## S62 Linux include/linux/syscalls.h (kernel-level prototypes)

URL: https://raw.githubusercontent.com/torvalds/linux/master/include/linux/syscalls.h

Claim: ppoll kernel args: fds, nfds, timespec*, sigmask*, sigsetsize (1/2)

```text
asmlinkage long sys_ppoll(struct pollfd __user *, unsigned int,
```

Claim: (2/2) timespec, sigmask, then a size_t

```text
struct __kernel_timespec __user *, const sigset_t __user *,
```

Claim: rt_sigprocmask has the extra sigsetsize argument (1/2)

```text
asmlinkage long sys_rt_sigprocmask(int how, sigset_t __user *set,
```

Claim: (2/2)

```text
sigset_t __user *oset, size_t sigsetsize);
```

Claim: prlimit64(pid, resource, new, old)

```text
asmlinkage long sys_prlimit64(pid_t pid, unsigned int resource,
```

Claim: clone prototype in the CONFIG_CLONE_BACKWARDS branch: flags, newsp, parent_tid (int*), tls, child_tid (int*)

```text
asmlinkage long sys_clone(unsigned long, unsigned long, int __user *, unsigned long,
```


## S63 Linux Documentation/arch/riscv/cmodx.rst (CMODX in the User Space)

URL: https://raw.githubusercontent.com/torvalds/linux/master/Documentation/arch/riscv/cmodx.rst

Claim: the default Linux ABI prohibits fence.i in userspace; reason: the scheduler may migrate the task to a hart whose icache was not synchronized

```text
Though fence.i is an unprivileged instruction, the default Linux ABI prohibits
the use of fence.i in userspace applications. At any point the scheduler may
migrate a task onto a new hart. If migration occurs after the userspace
```

Claim: two ways out: the riscv_flush_icache() syscall, or PR_RISCV_SET_ICACHE_FLUSH_CTX and then fence.i in userspace

```text
There are two ways to solve this problem: use the riscv_flush_icache() syscall,
or use the ``PR_RISCV_SET_ICACHE_FLUSH_CTX`` prctl() and emit fence.i in
userspace. The syscall performs a one-off icache flushing operation. The prctl
```


## S64 Linux arch/riscv/include/asm/asm.h (restore_from_x6_to_x31)

URL: https://raw.githubusercontent.com/torvalds/linux/master/arch/riscv/include/asm/asm.h

Claim: the macro `ret_from_exception` uses to return to user (S5) reloads x10..x17 (a0..a7) from pt_regs (the saved frame); with S3 (the handler assigns only regs->a0) that is why a1..a7 survive an ecall

```text
	.macro restore_from_x6_to_x31
	REG_L x6,  PT_T1(sp)
	REG_L x7,  PT_T2(sp)
	REG_L x8,  PT_S0(sp)
	REG_L x9,  PT_S1(sp)
	REG_L x10, PT_A0(sp)
	REG_L x11, PT_A1(sp)
	REG_L x12, PT_A2(sp)
	REG_L x13, PT_A3(sp)
	REG_L x14, PT_A4(sp)
	REG_L x15, PT_A5(sp)
	REG_L x16, PT_A6(sp)
	REG_L x17, PT_A7(sp)
```

## S65 QEMU docs/user/main.rst at tag v8.2.2 (supported host operating systems)

URL: https://raw.githubusercontent.com/qemu/qemu/v8.2.2/docs/user/main.rst

Claim: QEMU user-mode emulation exists only as linux-user and bsd-user; macOS and Windows are not in the list

```text
The following OS are supported in user space emulation:

-  Linux (referred as qemu-linux-user)

-  BSD (referred as qemu-bsd-user)
```
