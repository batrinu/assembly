# Linux userspace on RV64: syscalls, process start, toolchain, libc

Markers: `[Sn]` = sourced, quote in `sources/linux.sources.md`. `[E]` = proven by running the toolchain here
(binutils 2.42, qemu-user 8.2.2, gdb 15.1; command shown or the adjacent example). `unverified` = no source, no test.
RV64 / LP64D / Linux; kernel facts are from the live `master` tree and may move (numbers do not).

Contents: 1 Syscall ABI | 2 Syscall numbers | 3 Process entry state and initial stack | 4 Runnable programs | 5 Feature detection | 6 libc interop | 7 Toolchain on Debian / Ubuntu / Mint | 8 qemu-user | 9 Pitfalls | 10 Further reading

## 1. Syscall ABI

**The one rule: the result is in `a0` only; the kernel restores `a1`-`a7`. `syscall(2)` also lists `a1` as a second return register, so do not keep live data in `a1` across a call you have not checked.** [S1] [S3] [S5] [S6]

| Item | RV64 Linux | Src |
|---|---|---|
| Trap / number / arguments 1..6 | `ecall` / `a7` / `a0 a1 a2 a3 a4 a5` (no 7th); result `a0` (the man page's "Ret val2" column lists `a1`; not relied on, see the rule) | [S1] [S2] |
| Error signalling | no flag register; `a0` in `[-4095, -1]` is `-errno` | [S3] [S4] [S6] |
| Unknown / out-of-range number | `a0 = -ENOSYS` (38) | [S2] [E] |
| libc `syscall()` | wrapper: copies regs, returns -1 and sets `errno` | [S1] |
| psABI position | "calling convention for system calls does not fall within the scope" of the psABI | [S24] |

```text
li   a7, NR ; ecall          # a0 = result or -errno
errno test:  li t0,-4095 ; bgeu a0,t0,err     # unsigned compare, same range as IS_ERR_VALUE
```

State across `ecall`:

| Registers | After the call | Evidence |
|---|---|---|
| `a0` | overwritten with the result (`regs->a0 = fn(regs)`); it is also argument 1, so copy it first (the kernel keeps `orig_a0` for itself) | [S2] [S3] |
| `a1..a7`, `t0..t6`, `s0..s11`, `ra`, `sp`, `gp`, `tp` | preserved: `ret_from_exception` reloads x1, x3, x4, x5, x6..x31 and x2 from `pt_regs`; the handler writes only `a0`; glibc's inline asm declares only an `a0` output + `"memory"` clobber | [S5] [S64] [S3] [S6] |
| FP `f0..f31` | glibc declares no FP clobber, so preserved | [S6] |
| Vector `v0..v31`, `vl`, `vtype`, `vxrm`, `vxsat` | **clobbered** by the ABI (vector.rst; glibc lists them as clobbers when built with V). When the task's V state is active, master's discard writes -1 into `v0..v31` and sets `vtype` to `1UL << (BITS_PER_LONG - 1)`, i.e. `vill`: dependent vector instructions raise illegal-instruction until the next `vsetvli`. That code does not reset `vxrm`/`vxsat`; treat them as clobbered anyway. qemu-user does not model this: `vtype.vill` read 0 after a `write` ecall [E], so a missing `vsetvli` passes under qemu and fails on Linux | [S2] [S6] [S7] [S52] [S53] |

- Use `bgeu` against `-4095` for calls that can return pointers (`mmap`, `brk`); `bltz` is enough for fd/length results (`MAX_ERRNO = 4095`). [S4]
- `write` may be short and `-EINTR` is possible: loop (4.5). [S37]
- Errno (asm-generic, same on riscv) [S13] [S14]: EPERM 1, ENOENT 2, EINTR 4, EIO 5, EBADF 9, EAGAIN 11, ENOMEM 12, EACCES 13, EFAULT 14, EEXIST 17, EINVAL 22, EPIPE 32, ERANGE 34, ENOSYS 38.
- Open flags: `O_RDONLY=0`, `O_WRONLY=1`, `O_CREAT=1<<6`, `O_TRUNC=1<<9`, `O_APPEND=1<<10`, `O_CLOEXEC=1<<19` [S16]; `AT_FDCWD=-100` [S15]; `O_WRONLY|O_CREAT|O_TRUNC` = 577 (mode in `a3`).

## 2. Syscall numbers

- RISC-V uses the "generic" table, not x86's: "no duplication of functionality should be added, e.g. we don't use lseek when llseek is present. New architectures should use this file and implement the less feature-full calls in user space." [S8] [S9]
- Master generates riscv's `asm/unistd_64.h` from `scripts/syscall.tbl` (ABIs `common,64` plus `riscv rlimit memfd_secret`) [S10] [S11] [S12]; `asm-generic/unistd.h` has the same numbers [S8] (scripted compare on master fetched 2026-12-02: all 329 riscv64 rows agree, `newfstatat` being `__NR3264_fstatat`, except the two riscv-only ones; master keeps adding rows [E]).
- riscv-only: `258 riscv_hwprobe`, `259 riscv_flush_icache` [S9]; headers define them as `__NR_arch_specific_syscall (244) + 14 / + 15` [S8] = 258 / 259 [E] (noble `linux-libc-dev-riscv64-cross` 6.8). Cross-sysroot headers: `/usr/riscv64-linux-gnu/include/asm/unistd.h` [E].

| nr | name | args (a0..) | nr | name | args |
|---|---|---|---|---|---|
| 17 | getcwd | buf,size | 129 | kill | pid,sig |
| 23 | dup | fd | 131 | tgkill | tgid,tid,sig |
| 24 | dup3 | old,new,flags | 134 | rt_sigaction | sig,act,old,sigsetsize |
| 25 | fcntl | fd,cmd,arg | 135 | rt_sigprocmask | how,set,old,sigsetsize |
| 29 | ioctl | fd,req,arg | 139 | rt_sigreturn | (kernel use) |
| 34 | mkdirat | dirfd,path,mode | 160 | uname | buf |
| 35 | unlinkat | dirfd,path,flags | 163 | getrlimit | res,rlim |
| 48 | faccessat | dirfd,path,mode | 167 | prctl | op,a2..a5 |
| 56 | openat | dirfd,path,flags,mode | 169 | gettimeofday | tv,tz |
| 57 | close | fd | 172 | getpid | |
| 59 | pipe2 | fds[2],flags | 173 | getppid | |
| 61 | getdents64 | fd,buf,count | 178 | gettid | |
| 62 | lseek | fd,off,whence | 198 | socket | dom,type,proto |
| 63 | read | fd,buf,count | 214 | brk | addr |
| 64 | write | fd,buf,count | 215 | munmap | addr,len |
| 65 | readv | fd,iov,cnt | 216 | mremap | old,olen,nlen,flags,new |
| 66 | writev | fd,iov,cnt | 220 | clone | flags,stack,ptid,tls,ctid |
| 67 | pread64 | fd,buf,count,off | 221 | execve | path,argv,envp |
| 68 | pwrite64 | fd,buf,count,off | 222 | mmap | addr,len,prot,flags,fd,off |
| 72 | pselect6 | n,r,w,e,ts,sig | 226 | mprotect | addr,len,prot |
| 73 | ppoll | fds,n,ts,sigmask,sz | 258 | riscv_hwprobe | pairs,n,cpusz,cpus,flags |
| 78 | readlinkat | dirfd,path,buf,sz | 259 | riscv_flush_icache | start,end,flags |
| 79 | newfstatat | dirfd,path,st,flags | 260 | wait4 | pid,status,opts,rusage |
| 80 | fstat | fd,st | 261 | prlimit64 | pid,res,new,old |
| 93 | exit | status (this thread) | 276 | renameat2 | od,op,nd,np,flags |
| 94 | exit_group | status (all threads) | 278 | getrandom | buf,len,flags |
| 96 | set_tid_address | ptr | 291 | statx | dirfd,path,flags,mask,buf |
| 98 | futex | uaddr,op,val,... | 435 | clone3 | args,size |
| 101 | nanosleep | req,rem | 437 | openat2 | dirfd,path,how,size |
| 113 | clock_gettime | clk,ts | 439 | faccessat2 | dirfd,path,mode,flags |
| 115 | clock_nanosleep | clk,fl,req,rem | | | |
| 124 | sched_yield | | | | |

Numbers: [S8] [S9]. `exit_group` "terminates all threads in the calling process's thread group" [S36]; `exit` ends only the calling thread [S54]. Argument lists are the kernel-level ones from `include/linux/syscalls.h` [S62] (they include arguments libc hides, e.g. `sigsetsize`); all rows compared except `mmap`, `rt_sigreturn`, `riscv_hwprobe`, `riscv_flush_icache` [E]. riscv `clone` uses the "backwards" order `flags, stack, parent_tid, tls, child_tid` [S33] [S34] (clone(2) lists the variants but not riscv by name [S35]).

Legacy calls with no riscv64 row [E] (script over `scripts/syscall.tbl`, filter `common|64|riscv|rlimit|memfd_secret`; `renameat` is only reachable as `renameat2`):

| old call | use instead |
|---|---|
| open, creat | `openat(AT_FDCWD, ...)` (creat = `O_WRONLY\|O_CREAT\|O_TRUNC`) |
| fork, vfork | `clone(SIGCHLD,0,0,0,0)` or `clone3` |
| dup2 / pipe | `dup3` / `pipe2` |
| stat, lstat, fstatat64 | `newfstatat(dirfd, path, st, flags)` (`AT_SYMLINK_NOFOLLOW` for lstat), `fstat`, `statx` |
| poll / select | `ppoll` / `pselect6` |
| access, mkdir, rmdir, unlink, link, symlink, readlink, rename, chmod, chown, mknod | `faccessat`, `mkdirat`, `unlinkat` (`AT_REMOVEDIR`), `linkat`, `symlinkat`, `readlinkat`, `renameat2`, `fchmodat`, `fchownat`, `mknodat` |
| getdents | `getdents64` |
| time, utime(s), pause, alarm, getpgrp | `clock_gettime`/`gettimeofday`, `utimensat`, `ppoll`/`rt_sigsuspend`, `setitimer`, `getpgid(0)` |
| epoll_create, eventfd, inotify_init, signalfd | `epoll_create1`, `eventfd2`, `inotify_init1`, `signalfd4` |

`getrlimit`/`setrlimit` (163/164) exist (the `rlimit` ABI is enabled) [S9] [S10]. `lseek`, `mmap`, `fcntl`, `ftruncate`, `sendfile`, `fstat`, `newfstatat` use the 64-bit rows [S9].

## 3. Process entry state and initial stack

The ELF loader's `create_elf_tables` builds the stack; riscv `start_thread()` writes only `status`, `epc`, `sp` (plus FP and CFI bookkeeping). [S17] [S20]
So at `_start` **only `sp` and `pc` are defined**: read `ra, gp, tp, a1..a7, t*, s*` as garbage, and `a0` is not argc. Under qemu-user they are all 0 [E] (`gdb` `info registers` at the first instruction); do not rely on that. On a real kernel `a0` is probably 0 at a static `_start` (`regs->a0 = fn(regs)` stores execve's return value after `start_thread()` [S3] [S20]); the other registers probably keep the execve caller's values: inferred from source, untested. `gp` is not set by the kernel (glibc's `_start` loads it, below): a bare `_start` that uses gp-relaxed data crashes, see `abi-calling-convention.md` section 9 "Linker relaxation and gp".

```text
sp ->  +0           argc                      (8 bytes, sp is 16-byte aligned)   [S17]
       +8           argv[0] ... argv[argc-1]  (char*)
       +8+8*argc    NULL                      argv[argc] == NULL                 [S23]
       ...          envp[0] ... envp[n-1]
                    NULL
                    auxv: {a_type, a_val} 16-byte pairs ... {AT_NULL=0, 0}
       above        padding, 16 random bytes (AT_RANDOM), strings (argv, envp, AT_EXECFN)
```

Evidence: `put_user(argc, sp++)`, argv pointers, a 0, envp pointers, a 0, then `copy_to_user(sp, mm->saved_auxv, ...)`; alignment from `STACK_ROUND` (`& ~15`). [S17] `x/6gx $sp` under qemu-user gave `1, &argv[0], 0, &envp[0], ...` [E].

`a0` at entry: a dynamic executable gets "Per the ABI, a0 contains the address of a function to be passed to atexit" (`rtld_fini`) [S21]; for a static / hand-written `_start` `start_thread()` does not set it [S20] and `grep ELF_PLAT_INIT arch/riscv/include/asm/elf.h` finds nothing [E]: ignore it. glibc's `_start` loads `gp` (`lla gp, __global_pointer$` under `.option norelax`), saves `a0` in `a5`, passes `main`, `argc = 0(sp)`, `argv = sp+8`, aligns `sp`, then calls `__libc_start_main@plt`. [S21]

Auxv keys [S18] [S19] (`ELF_PLATFORM` is `NULL` on riscv, so there is no AT_PLATFORM [S17] [S51]): `AT_NULL` 0, `AT_PHDR/PHENT/PHNUM` 3/4/5, `AT_PAGESZ` 6, `AT_BASE` 7, `AT_ENTRY` 9, `AT_HWCAP` 16, `AT_CLKTCK` 17, `AT_SECURE` 23, `AT_RANDOM` 25, `AT_HWCAP2` 26, `AT_EXECFN` 31, `AT_SYSINFO_EHDR` (vDSO) 33, `AT_L1I_CACHESIZE .. AT_L3_CACHEGEOMETRY` 40..47 (riscv), `AT_MINSIGSTKSZ` 51.

## 4. Runnable programs

Build + run (`as`/`ld` from `binutils-riscv64-linux-gnu`); the checker assembles, links and runs each block under `qemu-riscv64-static -cpu max` [E]:

```console
$ riscv64-linux-gnu-as -march=rv64gc -o p.o p.s && riscv64-linux-gnu-ld -o p p.o && qemu-riscv64-static ./p; echo $?
```

### 4.1 Hello world (write + exit_group)

```asm
# check: run exit=0 stdout="Hello, RV64!\n"
        .equ SYS_write, 64
        .equ SYS_exit_group, 94
        .text
        .globl _start
_start:
        li   a0, 1              # fd = stdout
        lla  a1, msg
        li   a2, 13
        li   a7, SYS_write
        ecall
        li   a0, 0              # status
        li   a7, SYS_exit_group
        ecall
        .section .rodata
msg:    .ascii "Hello, RV64!\n"
```

### 4.2 Unknown syscall number returns -ENOSYS

Also the smallest exit-code program. Falling off the end of `_start` runs into whatever follows (`ret` exits 139 [E]): always end with `exit_group`.

```asm
# check: run exit=38
        .text
        .globl _start
_start:
        li   a7, 2000           # no such syscall
        ecall
        neg  a0, a0             # -ENOSYS -> 38
        li   a7, 94             # exit_group
        ecall
```

### 4.3 Read argv (argc at 0(sp), strings via pointers)

Prints every argument on its own line (the NUL is overwritten with `\n`: argv strings are writable stack memory); exit status = argc, or 99 if a `write` returned less than requested (the checker run has argc = 1; stdout holds the temp path so it is not asserted).

```asm
# check: run exit=1
        .equ SYS_write, 64
        .equ SYS_exit_group, 94
        .text
        .globl _start
_start:
        ld   s0, 0(sp)          # argc
        addi s1, sp, 8          # &argv[0]
        mv   s2, s0
1:      beqz s2, 3f
        ld   s3, 0(s1)          # argv[i]
        mv   t0, s3
2:      lbu  t1, 0(t0)          # find the NUL
        addi t0, t0, 1
        bnez t1, 2b
        li   t2, 10
        sb   t2, -1(t0)         # NUL -> '\n'
        sub  a2, t0, s3         # length including '\n'
        mv   a1, s3
        li   a0, 1
        li   a7, SYS_write
        ecall
        bne  a0, a2, bad        # short or failed write
        addi s1, s1, 8
        addi s2, s2, -1
        j    1b
3:      mv   a0, s0             # exit status = argc
        j    4f
bad:    li   a0, 99
4:      li   a7, SYS_exit_group
        ecall
```

`qemu-riscv64-static ./argv foo "bar baz"` printed `./argv`, `foo`, `bar baz` and exited 3 [E]. `s0`/`s1` survive the `ecall`s (section 1).

### 4.4 Walk envp and auxv (AT_HWCAP: is V present?)

The walk skips argv and envp to reach the auxv pairs and scans for a key; swap `AT_HWCAP` for any key in section 3 (`AT_PAGESZ` = 6, `AT_SYSINFO_EHDR` = 33). Exit 1 if the V bit (`'V' - 'A'`, section 5.1) is set.

```asm
# check: run exit=1
        .equ SYS_exit_group, 94
        .equ AT_HWCAP, 16
        .equ HWCAP_V_BIT, 'V' - 'A'
        .text
        .globl _start
_start:
        ld   t0, 0(sp)
        slli t0, t0, 3
        add  t1, sp, t0
        addi t1, t1, 16         # sp + 8 + 8*argc + 8 -> envp[0]
1:      ld   t2, 0(t1)
        addi t1, t1, 8
        bnez t2, 1b             # t1 -> auxv[0]
        li   a0, 0
2:      ld   t2, 0(t1)          # a_type
        beqz t2, 4f             # AT_NULL
        ld   t3, 8(t1)          # a_val
        addi t1, t1, 16
        li   t4, AT_HWCAP
        bne  t2, t4, 2b
        srli t3, t3, HWCAP_V_BIT
        andi a0, t3, 1          # 1 = V present
4:      li   a7, SYS_exit_group
        ecall
```

`-cpu max` -> exit 1, `-cpu rv64` -> exit 0, `-cpu rv64,v=true,vext_spec=v1.0` -> exit 1 [E]. With `AT_PAGESZ` and `srli a0, a0, 10` the same walk exits 4 (4096 under qemu-user); with key 33 the value is the vDSO ELF header address, so it is present [E].

### 4.5 Error handling: failing syscall, partial/EINTR-safe write

`write_all` retries `-EINTR`, continues after short writes and returns `0` or `-errno`. `openat` on a missing path returns `-ENOENT`; the program exits with the errno. The check does not exercise the retry or short-write paths; with `write` stubbed to return `-EINTR` once and then 1 byte, the full text still came out, and removing either the retry or the `a1` advance broke it [E]. (Real error messages go to fd 2; fd 1 is used so the checker can assert the text.)

```asm
# check: run exit=2 stdout="openat failed\n"
        .equ SYS_write, 64
        .equ SYS_openat, 56
        .equ SYS_exit_group, 94
        .equ AT_FDCWD, -100
        .equ EINTR, 4
        .text

# long write_all(int fd /*a0*/, const void *buf /*a1*/, size_t len /*a2*/)
write_all:
        mv   t0, a0
1:      beqz a2, 3f
        mv   a0, t0
        li   a7, SYS_write
        ecall
        li   t1, -EINTR
        beq  a0, t1, 1b         # interrupted, nothing written: retry
        bltz a0, 4f             # other -errno: give up
        add  a1, a1, a0         # short write: advance
        sub  a2, a2, a0
        j    1b
3:      li   a0, 0
4:      ret

        .globl _start
_start:
        li   a0, 1
        lla  a1, msg
        lla  a2, msg_end
        sub  a2, a2, a1
        call write_all
        bnez a0, die
        li   a0, AT_FDCWD
        lla  a1, path
        li   a2, 0              # O_RDONLY
        li   a3, 0
        li   a7, SYS_openat
        ecall
        li   t0, -4095
        bgeu a0, t0, failed     # a0 in [-4095,-1]
        li   a0, 0              # opened: not expected
        j    exit
failed: neg  a0, a0             # errno (ENOENT = 2) is the exit status
        j    exit
die:    neg  a0, a0
exit:   li   a7, SYS_exit_group
        ecall

        .section .rodata
msg:    .ascii "openat failed\n"
msg_end:
path:   .asciz "/nonexistent/file"
```

### 4.6 fork on riscv: `clone(SIGCHLD)` + `wait4`

No `fork` syscall exists (section 2). With `stack = 0` the child gets a COW copy of the stack [S35]. `CLONE_CHILD_SETTID` (0x01000000 [S59]) makes the kernel store the child's tid at `child_tid`, `a4` in the riscv order [S33] [S34]; the child compares it with `gettid()` (178) and exits 99 on mismatch, so the check fails if `a4` were not the `child_tid` slot. That exercises qemu-user's emulation of the order (8.2.2 does not store `parent_tid` for a fork-style clone: a `CLONE_PARENT_SETTID` variant read back 0 [E]); the kernel evidence is [S33] [S34]. `SIGCHLD` = 17 [S58].

```asm
# check: run exit=7 stdout="child\n"
        .equ SYS_write, 64
        .equ SYS_exit_group, 94
        .equ SYS_clone, 220
        .equ SYS_wait4, 260
        .equ SIGCHLD, 17
        .equ SYS_gettid, 178
        .equ CLONE_CHILD_SETTID, 0x01000000
        .text
        .globl _start
_start:
        addi sp, sp, -16
        sw   zero, 8(sp)
        li   a0, SIGCHLD|CLONE_CHILD_SETTID    # flags
        li   a1, 0              # stack = NULL
        li   a2, 0              # parent_tid     (riscv order: flags,stack,ptid,tls,ctid)
        li   a3, 0              # tls
        addi a4, sp, 8          # child_tid
        li   a7, SYS_clone
        ecall
        bltz a0, die
        beqz a0, child
        mv   s0, a0             # child pid
        li   a0, -1             # wait4(-1, &status, 0, NULL)
        mv   a1, sp
        li   a2, 0
        li   a3, 0
        li   a7, SYS_wait4
        ecall
        bltz a0, die
        bne  a0, s0, bad        # reaped the child we forked
        lw   t0, 0(sp)
        srli a0, t0, 8
        andi a0, a0, 0xff       # WEXITSTATUS
        j    exit
child:  lw   s1, 8(sp)          # tid the kernel stored through a4 (CLONE_CHILD_SETTID)
        li   a7, SYS_gettid
        ecall
        bne  a0, s1, bad
        li   a0, 1
        lla  a1, msg
        li   a2, 6
        li   a7, SYS_write
        ecall
        li   a0, 7
        j    exit
bad:    li   a0, 99
        j    exit
die:    neg  a0, a0
exit:   li   a7, SYS_exit_group
        ecall
        .section .rodata
msg:    .ascii "child\n"
```

## 5. Feature detection

Three mechanisms, increasing precision: `AT_HWCAP` (single-letter extensions), `riscv_hwprobe` (Z-extensions, perf, block sizes), `/proc/cpuinfo` (`isa` line = lowest common denominator, informational). [S27] In both cpuinfo `isa` lines "the presence of an extension guarantees only that the hardware has the described capability", absence "does not necessarily mean the hardware does not support that feature". [S27]

### 5.1 AT_HWCAP

Bit `n` = letter `'A'+n`: `COMPAT_HWCAP_ISA_V = 1 << ('V' - 'A')`, likewise I M A F D C B. [S38] For V the kernel doc says to "read `COMPAT_HWCAP_ISA_V` bit of `ELF_HWCAP` in the auxiliary vector". [S7] Program: 4.4.

### 5.2 riscv_hwprobe (syscall 258)

```text
long riscv_hwprobe(struct riscv_hwprobe *pairs, size_t pair_count,
                   size_t cpusetsize, cpu_set_t *cpus, unsigned int flags);   // [S25]
struct riscv_hwprobe { __s64 key; __u64 value; };                            // 16 bytes
```

Rules [S25]:
- Userspace pre-fills `key`; the kernel fills `value`. Unknown key: `key` is cleared to -1 and `value` to 0, **and the call still returns 0** (the syscall's `default:` case, "unknown keys don't fail the whole call" [S55]; the vDSO does the same [S31]): test `key == -1` per pair. qemu-user 8.2.2 agrees: key 9999 came back `-1`, value 0, return 0 [E].
- `cpus = NULL, cpusetsize = 0` means all online CPUs. Value-like keys are valid only if all CPUs in the set agree, otherwise -1; boolean-like keys are the logical AND over the set (so a bit is set only if every CPU in the set has it).
- `flags`: `RISCV_HWPROBE_WHICH_CPUS` (reverse lookup: reduce the CPU set to those matching the pairs); other bits reserved, must be 0.
- "On success 0 is returned, on failure a negative error code is returned." (`-ENOSYS` on kernels without it, by [S2]; `hwprobe.h` is absent at tag v6.3 and present at v6.4 [E], which matches the RISC-V Optimization Guide's "riscv_hwprobe was added in 6.4" (quoted in `vector-and-performance.md` section 13); no kernel changelog was read: `curl -s -o /dev/null -w '%{http_code}' https://raw.githubusercontent.com/torvalds/linux/v6.3/arch/riscv/include/uapi/asm/hwprobe.h` gives 404, `v6.4` gives 200.)
- No man7 page (`riscv_hwprobe(2)` returned 404) [E]; the kernel doc is the reference.

Keys (`asm/hwprobe.h`) [S26]:

| key | n | value |
|---|---|---|
| MVENDORID / MARCHID / MIMPID | 0 / 1 / 2 | CSR values [S25] |
| BASE_BEHAVIOR | 3 | bit0 `IMA` (rv64ima, see doc for fence.i caveat) |
| IMA_EXT_0 | 4 | bitmask below |
| CPUPERF_0 | 5 | deprecated, use MISALIGNED_SCALAR_PERF [S25] |
| ZICBOZ_BLOCK_SIZE | 6 | bytes |
| HIGHEST_VIRT_ADDRESS | 7 | highest usable user VA |
| TIME_CSR_FREQ | 8 | Hz |
| MISALIGNED_SCALAR_PERF | 9 | 0 unknown, 1 emulated, 2 slow, 3 fast, 4 unsupported |
| MISALIGNED_VECTOR_PERF | 10 | 0 unknown, 2 slow, 3 fast, 4 unsupported |
| VENDOR_EXT_THEAD_0 / ZICBOM_BLOCK_SIZE / VENDOR_EXT_SIFIVE_0 / VENDOR_EXT_MIPS_0 / ZICBOP_BLOCK_SIZE | 11 / 12 / 13 / 14 / 15 | |
| IMA_EXT_1 | 16 | bit0 ZICFISS, bit1 ZICCLSM, ... |

IMA_EXT_0 bits (up to ZICOND; bits 36-63 ZIHINTPAUSE .. ZICFILP are in `hwprobe.h`) [S26]: FD 0, C 1, V 2, ZBA 3, ZBB 4, ZBS 5, ZICBOZ 6, ZBC 7, ZBKB 8, ZBKC 9, ZBKX 10, ZKND 11, ZKNE 12, ZKNH 13, ZKSED 14, ZKSH 15, ZKT 16, ZVBB 17, ZVBC 18, ZVKB 19, ZVKG 20, ZVKNED 21, ZVKNHA 22, ZVKNHB 23, ZVKSED 24, ZVKSH 25, ZVKT 26, ZFH 27, ZFHMIN 28, ZIHINTNTL 29, ZVFH 30, ZVFHMIN 31, ZFA 32, ZTSO 33, ZACAS 34, ZICOND 35.
Per-extension meaning: the kernel hwprobe page [S25]. A clear bit can mean the kernel predates that bit rather than "hardware lacks it" (unverified for hwprobe bits; the `/proc/cpuinfo` analogue is documented [S27]): probe a key first, `key == -1` = unknown to this kernel.

Read IMA_EXT_0 and exit with its FD, C, ZBA, ZBB, ZBS bits (mask 0x3b; 255 if hwprobe fails, e.g. `-ENOSYS`, or the key is unknown):

```asm
# check: run exit=59 cpu=rv64
        .equ SYS_exit_group, 94
        .equ SYS_riscv_hwprobe, 258
        .equ KEY_IMA_EXT_0, 4
        .text
        .globl _start
_start:
        addi sp, sp, -16
        li   t0, KEY_IMA_EXT_0
        sd   t0, 0(sp)          # pairs[0].key
        sd   zero, 8(sp)        # pairs[0].value
        mv   a0, sp
        li   a1, 1              # pair_count
        li   a2, 0              # cpusetsize
        li   a3, 0              # cpus = NULL -> all online CPUs
        li   a4, 0              # flags
        li   a7, SYS_riscv_hwprobe
        ecall
        bnez a0, fail
        ld   t1, 0(sp)
        bltz t1, fail           # key came back -1: unknown to this kernel
        ld   a0, 8(sp)
        andi a0, a0, 0x3b       # FD|C|ZBA|ZBB|ZBS: newer emulators and kernels set more bits
        j    out
fail:   li   a0, 255
out:    li   a7, SYS_exit_group
        ecall
```

qemu-user 8.2.2 implements it: low byte 0x3b = 59 for `-cpu rv64` (FD, C, ZBA, ZBB, ZBS; asserted above through the mask), 0x3f = 63 for `-cpu max` and the default (adds V); QEMU 10.2.1 reports low byte 0xfb for `-cpu rv64` (also ZICBOZ and ZBC), which is why the example masks [E]; 3 for `rv64,zba=false,zbb=false,zbs=false` and `sifive-u54` [E].

vDSO fast path: `__vdso_riscv_hwprobe` (version node `LINUX_4.15`) has the syscall's signature, answers from values cached in the vDSO data page for the all-CPUs case or, on homogeneous CPUs, for any mask. It "defer[s] to the syscall" for a CPU mask on heterogeneous CPUs, for flag bits other than `RISCV_HWPROBE_WHICH_CPUS`, and for `WHICH_CPUS` with an empty mask or heterogeneous CPUs; `WHICH_CPUS` with a NULL or zero-size CPU set returns `-EINVAL` from the vDSO itself. [S29] [S31] glibc's table lists it as `HAVE_RISCV_HWPROBE "__vdso_riscv_hwprobe"`. [S6]

### 5.3 Vector length (when V is present)

`vlenb` is CSR 0xC22, "URO" (user read-only), holding VLEN/8 [S53]; `csrr a0, vlenb` runs from user mode under qemu [E]. qemu property syntax: `-cpu rv64,v=true,vlen=256` (`vext_spec=v1.0` silences a "vector version is not specified" warning) [E]:

```asm
# check: run exit=32 cpu=rv64,v=true,vlen=256,vext_spec=v1.0
        .text
        .globl _start
_start:
        csrr a0, vlenb          # VLEN in bytes: 256/8 = 32
        li   a7, 94
        ecall
```

`-cpu rv64` without `v=true`: the same binary dies with SIGILL (shell status 132); `-cpu max` / default -> 16 (VLEN=128); `vlen=512` -> 64 [E].

### 5.4 vDSO

- Mapped into every process ("the kernel automatically maps" it; the man page says "if one exists"); base = `AT_SYSINFO_EHDR` (33) in auxv, never a fixed address. [S28] [S19] qemu-user maps one too (the 4.4 walk with key 33 finds it) [E].
- "A fully formed ELF image": find symbols via `DT_*` dynamic tags (`.hash`, `.gnu.hash`, `.dynsym`, `.dynstr`, `.gnu.version`) [S28] [S29]; "when looking up a symbol in the vDSO, you must always include the version to match the ABI you expect" [S28]. Name on riscv `linux-vdso.so.1`, "do not hardcode it". Calling convention is "standard C calling conventions", not the syscall ABI. [S28] Parsing `Elf64_Ehdr` -> `PT_DYNAMIC` -> `DT_GNU_HASH` in asm: not shown, untested.
- Exported on RV64 (`vdso.lds.S`, version `LINUX_4.15`): `__vdso_rt_sigreturn`, `__vdso_gettimeofday`, `__vdso_clock_gettime`, `__vdso_clock_getres` (these three only with `CONFIG_64BIT` [S56]), `__vdso_getcpu`, `__vdso_flush_icache`, `__vdso_riscv_hwprobe`, `__vdso_getrandom` (only with `CONFIG_VDSO_GETRANDOM`) [S29]; vdso(7) lists only the first six [S28].
- `__vdso_flush_icache(start, end, flags)` is the `riscv_flush_icache` syscall (259) on SMP kernels; uniprocessor kernels run `fence.i` in the vDSO. [S30] `__riscv_flush_icache()` "enforces ordering between stores and instruction cache fetches" [S32]: use it after writing code (JIT). Userspace must not emit `fence.i` by default (pitfall 8; `isa-rv64.md` 9.2).
- vDSO calls do not appear in strace and are invisible to seccomp [S28], except when the function falls back to the real syscall (`__vdso_riscv_hwprobe` with a mask on heterogeneous CPUs, with unknown flag bits, or `WHICH_CPUS` with an empty mask; `__vdso_flush_icache` on SMP), which is visible. [S31] [S60] [S30]

## 6. libc interop

### 6.1 Static, no libc (what sections 4-5 do)

Provide `_start`, never return, end in `exit_group`; no sysroot for `ld`, no `-L` for qemu-user. [E]

### 6.2 Calling libc from asm (you provide `main`)

Let `crt1.o` own `_start` (it calls `__libc_start_main`; do not replicate it by hand, and do not call libc before it, reason unsourced: [S21] shows only that `_start` sets `gp` and calls it; unverified). glibc calls `main (argc, argv, __environ ...)`: `a0=argc, a1=argv, a2=envp` [S57]. Your `main` follows the LP64D psABI [S24] (`abi-calling-convention.md` sections 1-2); variadic callees (`printf`) take FP arguments in integer registers ("Variadic arguments are passed according to the integer calling convention") [S24].

```asm
# check: assemble
        .section .rodata
msg:    .asciz "hello from libc, argc=%d\n"
        .text
        .globl main
        .type main,@function
main:
        addi sp, sp, -16        # keep sp 16-byte aligned across calls
        sd   ra, 8(sp)
        mv   a1, a0             # printf(fmt, argc)
        lla  a0, msg
        call printf             # R_RISCV_CALL_PLT; PLT stub when linked dynamically
        li   a0, 0
        ld   ra, 8(sp)
        addi sp, sp, 16
        ret
        .size main, .-main
```

Link and run without gcc (needs the cross sysroot from section 7; `$R` = its `usr/riscv64-linux-gnu`) [E]:

```console
$ R=/usr/riscv64-linux-gnu    # or $PWD/sysroot/usr/riscv64-linux-gnu after dpkg -x
$ riscv64-linux-gnu-as -march=rv64gc -o hl.o hl.s
$ riscv64-linux-gnu-ld --sysroot=${R%/usr/riscv64-linux-gnu} -dynamic-linker /lib/ld-linux-riscv64-lp64d.so.1 -o hl $R/lib/crt1.o $R/lib/crti.o hl.o -L$R/lib -lc $R/lib/crtn.o
$ qemu-riscv64-static -L $R ./hl a b
hello from libc, argc=3
```

- `--sysroot` is needed because `libc.so` is a linker script with absolute paths (`/usr/riscv64-linux-gnu/lib/libc.so.6`); without it the link fails with `cannot find /usr/riscv64-linux-gnu/lib/libc.so.6` (also `libc_nonshared.a`, `ld-linux-riscv64-lp64d.so.1`) unless the package is installed at that path [E]; that a real install needs no flag follows from the script's contents, untested (no sudo).
- Static libc also works but `libc.a` needs `libgcc.a`/`libgcc_eh.a` (`libgcc-13-dev-riscv64-cross`); without them the link fails with undefined `__ctzdi2`, `__bswapsi2`, `_Unwind_Resume`, `__letf2`, `__unordtf2`, `__gcc_personality_v0` [E]:

```console
$ G=/usr/lib/gcc-cross/riscv64-linux-gnu/13
$ riscv64-linux-gnu-ld -static -o hl_static $R/lib/crt1.o $R/lib/crti.o hl.o --start-group $R/lib/libc.a $G/libgcc.a $G/libgcc_eh.a --end-group $R/lib/crtn.o && qemu-riscv64-static ./hl_static x   # hello from libc, argc=2
```

- With `gcc-riscv64-linux-gnu` installed, `riscv64-linux-gnu-gcc hl.s -o hl` (`-static` for static) does this automatically [E] (gcc 13.3.0; `c-and-inline-asm.md` section 2).

### 6.3 Being called from C

Rules are the psABI's (`abi-calling-convention.md` sections 1-2): args `a0..a7`; integer scalars narrower than 64 bits are widened by the sign of their type to 32 bits, then sign-extended to 64 bits (so `uint32_t` arrives sign-extended from bit 31, `uint8_t`/`uint16_t` zero-extended), result `a0`, callee-saved `s0..s11`/`sp`, `sp` 16-byte aligned at entry, procedures "should not modify the integer registers tp and gp". [S24]

```asm
# check: assemble
        .globl sum_u32
        .type  sum_u32,@function
# uint64_t sum_u32(const uint32_t *p, size_t n)
sum_u32:
        li   a2, 0
1:      beqz a1, 2f
        lwu  t0, 0(a0)          # zero-extend the 32-bit element
        add  a2, a2, t0
        addi a0, a0, 4
        addi a1, a1, -1
        j    1b
2:      mv   a0, a2
        ret
        .size sum_u32, .-sum_u32
```

An asm harness called it with `{0xffffffff, 0x80000000, 5}` and got the correct 64-bit sum (`lwu` zero-extends) [E]; the checker block only assembles it. C side: `uint64_t sum_u32(const uint32_t *p, size_t n);`, build `riscv64-linux-gnu-gcc main.c sum.s -o t && qemu-riscv64-static -L /usr/riscv64-linux-gnu ./t` [E] (gcc 13.3.0, also with `-static`; `c-and-inline-asm.md` section 2).

## 7. Toolchain on Debian / Ubuntu / Mint

**Portability:** every package name and version below is an Ubuntu noble (24.04) / Linux Mint 22 name, checked with `apt-cache policy` / `apt-get download` [E]; package pages [S40]-[S46], [S49], [S50]. Names embed the GCC/binutils version (`libgcc-13-dev-riscv64-cross`, `libbfd-2.42-riscv64.so`), so on any other release (Debian, other Ubuntu, other Mint) they are `unverified`: list the real ones with `apt-cache search riscv64-linux-gnu` [E: on noble it lists `binutils-riscv64-linux-gnu`, `gcc-13-riscv64-linux-gnu`, `cpp-riscv64-linux-gnu`, ...]. Archive component here: `noble/main` for binutils/gcc/libc6 cross packages, `noble/universe` for `qemu-user*` and `gdb-multiarch` [E].

| need | package (noble) | gives |
|---|---|---|
| assembler, linker, objdump, readelf | `binutils-riscv64-linux-gnu` [S44] | `riscv64-linux-gnu-{as,ld,objdump,readelf,nm,strip,...}` |
| C compiler (optional) | `gcc-riscv64-linux-gnu` (meta 13.2; installs `gcc-13-riscv64-linux-gnu` 13.3.0 [E]) [S45] | `riscv64-linux-gnu-gcc` |
| libc headers + crt1.o + libc.a/so | `libc6-dev-riscv64-cross` (2.39) [S40] | `/usr/riscv64-linux-gnu/{include,lib}` |
| runtime libc + `ld-linux-riscv64-lp64d.so.1` for `-L` | `libc6-riscv64-cross` [S46] | `/usr/riscv64-linux-gnu/lib/*.so` |
| static-link helpers | `libgcc-13-dev-riscv64-cross` [S49] | `libgcc.a`, `libgcc_eh.a` |
| qemu, static (self-contained; ships `/usr/lib/binfmt.d/qemu-riscv64.conf`) | `qemu-user-static` [S41] | `qemu-riscv64-static` |
| qemu, dynamic (needs host libs; `Recommends: qemu-user-binfmt`, which `Conflicts: qemu-user-static`) | `qemu-user` [S42], `qemu-user-binfmt` [S50] | `qemu-riscv64` |
| debugger | `gdb-multiarch` [S43] | `gdb-multiarch` |
| everything C | `crossbuild-essential-riscv64` | meta: gcc-riscv64-linux-gnu, g++-riscv64-linux-gnu, dpkg-cross [E] |

One-liner (not run here: no sudo): `sudo apt install binutils-riscv64-linux-gnu gcc-riscv64-linux-gnu libc6-dev-riscv64-cross libc6-riscv64-cross qemu-user-static gdb-multiarch`.

### No-sudo fallback (what this environment uses) [E]

```console
$ mkdir -p ~/rv/debs && cd ~/rv/debs && apt-get download binutils-riscv64-linux-gnu qemu-user-static gdb-multiarch libc6-riscv64-cross libc6-dev-riscv64-cross libgcc-13-dev-riscv64-cross linux-libc-dev-riscv64-cross
$ for d in *.deb; do dpkg -x "$d" ~/rv/root; done
$ export PATH=~/rv/root/usr/bin:$PATH LD_LIBRARY_PATH=~/rv/root/usr/lib/x86_64-linux-gnu
$ R=~/rv/root/usr/riscv64-linux-gnu        # sysroot for qemu -L and ld
```

- `apt-get download` works unprivileged; `dpkg -x` just unpacks. `LD_LIBRARY_PATH` is needed because `as`/`ld` link `libbfd-2.42-riscv64.so`, `libopcodes-2.42-riscv64.so`, `libctf-riscv64.so.0`, shipped inside the binutils deb (without it `ldd` prints "libbfd-2.42-riscv64.so => not found"). `qemu-riscv64-static` is statically linked (`ldd`: "statically linked") [E].
- **`gdb-multiarch` is different: this route only works if the host already has its shared-library dependencies** (readline, ncurses, zlib, ... around 50 libraries); the deb's extracted tree supplies none of them, so a missing one needs `apt` with root (unpacking that library's own deb as above is untested). Check first: `ldd $(command -v gdb-multiarch) | grep 'not found'`; any output line is a missing host library, no output means it will run. Here: no `not found` line, and no library resolved from the extracted tree [E].
- The cross libc/libgcc/kernel-header debs are `_all.deb`, so they download on any host arch [E]. Extracted sysroot: `usr/riscv64-linux-gnu/lib/{crt1.o,crti.o,crtn.o,libc.so,libc.so.6,libc.a,ld-linux-riscv64-lp64d.so.1,...}`; `libgcc.a`/`libgcc_eh.a` in `usr/lib/gcc-cross/riscv64-linux-gnu/13/` [E].
- Not covered by this fallback: `gcc` (needs `gcc-13-riscv64-linux-gnu`, `cpp-*`, `libgcc-s1`, `cc1`; unverified).

### Hosts without these packages: container route [E]

QEMU's user-mode emulation exists only as linux-user and bsd-user [S65]; there is no macOS or Windows build of it, so there `qemu-riscv64` cannot run natively. The skill's `Dockerfile` (Ubuntu 24.04, the packages of the table above including riscv gcc) and `scripts/rv-docker.sh` cover those hosts and any Linux distribution without the apt packages:

```console
$ scripts/rv-docker.sh rv-run.sh -d prog.s                  # first use builds the image (about 1.3 GB on disk, needs network)
$ scripts/rv-docker.sh sh -c 'riscv64-linux-gnu-gcc -O2 -static t.c -o t && qemu-riscv64-static ./t'
$ scripts/rv-docker.sh check_examples.py notes.md
```

- The current directory is mounted at `/work`; files outside it are not visible. On a Linux host with Docker the container runs with the caller's uid and gid (`-u`), so outputs are not left root-owned; assembling, gcc, qemu and gdb all worked as uid 501 gid 20 with no passwd entry [E]. On macOS and Windows, and with podman, no `-u` is passed: the file sharing of the Docker VM maps container root to the desktop user, and a non-root container user has been reported to see the mount as root-owned there (docker/for-mac issues 6243 and 6734; not reproduced here, `unverified`).
- gdb: start `rv-run.sh -g PORT prog.s &` and `gdb-multiarch -batch ...` in the same `rv-docker.sh sh -c '...'` shell; a backtrace and `info registers` at a breakpoint worked this way [E].
- Proven on an x86-64 Linux host with Docker 29.9.3: build, `rv-run.sh` on `.s` and `.S`, a SIGSEGV example (exit 139), gcc, gdb, and all checker blocks (0 failing) [E]. Not run on macOS or on an arm64 host: `unverified` there. What was checked from documentation only: on Apple Silicon the image is the arm64 Ubuntu build, and Ubuntu publishes arm64 builds of the cross packages; the Docker Desktop VM uses 4 KiB pages; Docker Desktop shares `/Users`, `/Volumes`, `/private`, `/tmp` and `/var/folders` by default, so the skill folder and the project must be under one of them; older colima releases mount the home directory read-only. The wrapper was also run under `dash` and `bash --posix`, from a directory with a space in its name, and with `uname -s` faked to `Darwin` [E].
- Newer base: `RV_BASE=ubuntu:26.04 RV_IMAGE=assembly-riscv:2604 scripts/rv-docker.sh build` gives binutils 2.46, QEMU 10.2.1, gdb 17.1, gcc 15.2. Ubuntu 26.04 has no `qemu-user-static` candidate: the emulator is in `qemu-user` and the binary is `qemu-riscv64` [E]. All checker blocks pass there too [E].

## 8. qemu-user

Binary `qemu-riscv64` (pkg `qemu-user`) or `qemu-riscv64-static`; `qemu-riscv64 [options] program [arguments...]`. Options [S48] unless marked [E] (`qemu-riscv64-static -h`, 8.2.2):

| option (env var) | meaning |
|---|---|
| `-cpu model` (`QEMU_CPU`) | "Select CPU model (-cpu help for list and additional feature selection)". 8.2.2 models: `any max rv64 shakti-c sifive-e51 sifive-u54 thead-c906 veyron-v1 x-rv128` [E] |
| `-cpu max` | most permissive model (extensions not enumerated here); observed: V present, vlenb = 16, hwprobe FD C V ZBA ZBB ZBS. The default (no `-cpu`) behaved like `max` [E] |
| `-cpu rv64,v=true,vlen=256,vext_spec=v1.0` | explicit properties; `zba=true,zbb=true,zbs=true` / `=false` also accepted [E] (syntax not on the user-mode page; found by trial) |
| `-L path` (`QEMU_LD_PREFIX`) | ELF interpreter prefix (sysroot), dynamic executables only; default `/usr/gnemul/qemu-riscv64` [E] |
| `-g port` (`QEMU_GDB`) | "Wait gdb connection to a port (e.g., 1234)"; master docs add `,suspend=n`, absent from the v8.2.2 docs: the 8.2.2 binary still waited with `-g 12394,suspend=n` (killed by `timeout 5`, status 124) [S48] [E] |
| `-d item,...` (`QEMU_LOG`), `-D file` | log items (`-d help`); `-d in_asm` prints each translated block (address, encoding, disassembly) [E]; add `-one-insn-per-tb` so the log follows execution order |
| `-strace` (`QEMU_STRACE`) | "Print system calls and arguments similar to the 'strace' program"; a riscv `strace` binary cannot trace guest programs under qemu-user (no ptrace emulation); host `strace -f qemu-riscv64-static ./prog` works but shows host syscalls (`write(1, "Hello, RV64!\n", 13) = 13`) [E] |

`-strace` prints host-style results (`openat(AT_FDCWD,"/nonexistent/file",O_RDONLY) = -1 errno=2 (No such file or directory)`), not the raw `a0 = -2` the guest sees; each real line carries the host pid prefix [E].

### gdb [E]

```console
$ qemu-riscv64-static -g 12345 ./hwg &
$ gdb-multiarch -q -batch -ex 'set architecture riscv:rv64' -ex 'file ./hwg' -ex 'target remote :12345' -ex 'x/2i $pc' -ex 'stepi 4' -ex 'info registers a0 a2 a7 pc' -ex 'continue'
=> 0x100b0 <_start>:	li	a0,1
   0x100b2 <_start+2>:	auipc	a1,0x0
a0             0x1	1
a2             0xd	13
a7             0x0	0
pc             0x100bc	0x100bc <_start+12>
[Inferior 1 (process N) exited normally]
```

Output above is trimmed (gdb also prints the architecture line, the BFD warning, and `0x... in _start ()` lines) [E]. The target is stopped at the first instruction after `target remote`; a breakpoint at the current pc is not hit by `continue` (`break *_start; continue` ran to exit, so did `break _start` on a `-g` build; on a build without `-g`, gdb moved `break _start` to 0x100c0, the `ecall` of 4.1, and that one was hit) [E]. Assemble with `as -g` for source lines. A harmless `BFD: warning: system-supplied DSO ... has a corrupt string table index` appears (qemu's vDSO) [E]. `stepi` over `ecall` works.

### binfmt_misc

Format `:name:type:offset:magic:mask:interpreter:flags` written to `/proc/sys/fs/binfmt_misc/register`; flag `P` keeps argv[0] (without it argv[0] becomes the binary path), `F` opens the interpreter at registration; later entries match first. [S47] Debian's `qemu-user-static` ships a ready entry (`/usr/lib/binfmt.d/qemu-riscv64.conf`, flags `OPF`) [E]; enabling needs root (`systemctl restart systemd-binfmt`, unverified), dynamic executables still need `QEMU_LD_PREFIX=$R`; "run directly" was not tested here.

## 9. Pitfalls

1. **x86/ARM habits**: no `open`, `fork`, `dup2`, `pipe`, `stat`, `poll`, `mkdir`, `unlink`, `rename`, `access`, `time` on riscv64 (section 2). An x86-64 number is not necessarily `-ENOSYS`, it silently runs another riscv call: x86-64 `write` = 1 is riscv `io_destroy`, `open` = 2 `io_submit`, `getpid` = 39 `umount2`, `exit` = 60 `quotactl` [S61] [S9]; `-ENOSYS` only for unassigned numbers or >= `NR_syscalls` [S2].
2. **`a0` is both arg 1 and result; a failed call leaves `-errno` in `a0`**, not -1 (libc converts). Test with `bgeu a0, -4095` for pointer-returning calls, `bltz` only when success cannot have the top bit set [S4]. Keep nothing live in `a1` (section 1 rule).
3. **At `_start` only `sp` is meaningful** (section 3). With default linking a bare `_start` may die with SIGSEGV (139) at gp = 0 when the linker relaxes a data access to `gp` (data inside gp's +-2 KiB window): set `gp` under `.option norelax`, or link with `--no-relax`; details and the `la` caveat in `abi-calling-convention.md` section 9 "Linker relaxation and gp" [E].
4. **qemu-user is not a kernel.** `-cpu` decides which extensions exist (`-cpu rv64` has no V: first vector instruction -> SIGILL, status 132), `riscv_hwprobe` answers come from QEMU's CPU model, its vDSO is QEMU's own, `-strace` prints host errno style, `ecall` does not discard vector state. Test hwprobe/vDSO/vector paths also on real RISC-V Linux (unverified here).
5. **hwprobe returns 0 even if a key is unknown** [S55] [S31]: check `pairs[i].key == -1`; `-ENOSYS` on kernels without the syscall (before 6.4, section 5.2); value-like keys read -1 when harts disagree. [S25]
6. **Stack alignment**: 16 bytes at every call into libc/C ("128-bit boundary upon procedure entry") [S24]. A misaligned `sp` does not necessarily fail fast: `printf` with `sp` 8 mod 16 still printed correctly under qemu-user [E], so "it ran" is no evidence of alignment.
7. **`-march` for `as`**: the checker uses `rv64gcv_zba_zbb_zbs`; a Z-extension instruction missing from `-march` is rejected at assembly time, not at run time. Runtime support is section 5. [E]
8. **JIT / self-modifying code**: write, then `__riscv_flush_icache` / `__vdso_flush_icache` / syscall 259 (5.4); never a bare `fence.i` by default [S63]. Rule, `PR_RISCV_SET_ICACHE_FLUSH_CTX` alternative and bare metal: `isa-rv64.md` 9.2.
9. **Misaligned accesses** work in userspace but may be slow; misaligned vector accesses only if Zicclsm. [S27]

## 10. Further reading

- Syscall availability per arch: https://man7.org/linux/man-pages/man2/syscalls.2.html (HTTP 200 when checked; not read in depth)
- Kernel RISC-V docs (hwprobe, uabi, vector, CMODX pages): https://docs.kernel.org/arch/riscv/index.html; psABI calling convention (source of [S24]): https://raw.githubusercontent.com/riscv-non-isa/riscv-elf-psabi-doc/master/riscv-cc.adoc
