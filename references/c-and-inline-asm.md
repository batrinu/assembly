# C side of RISC-V assembly: cross compiler, mixing files, inline asm, intrinsics (RV64, Linux)

Markers: `[Sn]` = sourced, quote in `sources/c.sources.md`. `[E]` = proven by running the toolchain (riscv64-linux-gnu-gcc 13.3.0 from Ubuntu 24.04 `gcc-riscv64-linux-gnu`, binutils 2.42, QEMU 8.2.2 user mode; command shown or the adjacent `c` block, which the checker compiles and runs). `[E-clang]` = also built with Ubuntu clang 18.1.3 (`clang --target=riscv64-linux-gnu -O2 -static`) and run. `unverified` = no source, no test.
Scope: what a C or C++ programmer needs to call, embed or read RISC-V assembly. Calling-convention rules live in `abi-calling-convention.md`; compiler idioms in `debugging-and-reading.md` section 8; RVV semantics in `vector-and-performance.md`.

Contents: 1 Compiler and defaults | 2 Mixing C and assembly files | 3 Inline asm syntax | 4 RISC-V constraints and clobbers | 5 Worked examples | 6 RVV intrinsics | 7 Pitfalls

## 1. Compiler and defaults

- Package: `gcc-riscv64-linux-gnu` plus `libc6-dev-riscv64-cross` (Ubuntu 24.04 names; `linux-userspace.md` section 7). The no-sudo `dpkg -x` route does not cover gcc (same section); the Docker route does (`SKILL.md` section 2).
- Defaults of this build: `-march=rv64imafdc_zicsr_zifencei` (= rv64gc), `-mabi=lp64d` [E] (`riscv64-linux-gnu-gcc -Q --help=target`). No B, no V unless `-march` says so. This differs from `as` alone, whose default is rv64g without C (`assembler-gas-llvm.md` section 8).
- Feature-test macros [E] (`echo | riscv64-linux-gnu-gcc -dM -E -`): `__riscv`, `__riscv_xlen 64`, `__riscv_flen 64`, `__riscv_float_abi_double`, `__riscv_compressed`, `__riscv_mul`, `__riscv_atomic`. With `-march=rv64gcv_zba_zbb` also `__riscv_v 1000000`, `__riscv_vector`, `__riscv_v_intrinsic 11000`, `__riscv_zba`, `__riscv_zbb` [E]. Use them in `#if`, never a guess about the target.
- Build and run [E]: `riscv64-linux-gnu-gcc -O2 -static prog.c -o prog && qemu-riscv64-static ./prog`. A dynamic binary needs the target libraries: `qemu-riscv64-static -L /usr/riscv64-linux-gnu ./prog` [E].
- See what the compiler emitted: `riscv64-linux-gnu-gcc -O2 -S -fno-asynchronous-unwind-tables -fno-unwind-tables -o - f.c`. Both flags are needed to drop the `.cfi_*` lines on this Ubuntu gcc (the first alone leaves them) [E]. `-S` shows pseudos (`la a0,x` for an extern, `lla`, `lw a0,.LANCHOR0`); `%hi/%lo` appear only with `-fno-pie`, because this gcc is built with `--enable-default-pie` (default macro `__riscv_cmodel_medany`, `__riscv_cmodel_medlow` with `-fno-pie`) [E]. The linked truth is `objdump -dr -M no-aliases` (`debugging-and-reading.md` section 8).

## 2. Mixing C and assembly files

- `riscv64-linux-gnu-gcc -O2 -static main.c func.s -o t` assembles and links both [E] (the `sum_u32` function of `linux-userspace.md` 6.3, called from C with `{0xffffffff, 0x80000000, 5}`, returned 0x180000004).
- The driver also links assembly that calls libc: `riscv64-linux-gnu-gcc hl.s -o hl` (dynamic, run with `-L /usr/riscv64-linux-gnu`) and `-static` both work for the `printf` example of `linux-userspace.md` 6.2 [E]. No hand-written `ld` line is needed when gcc is installed.
- A `.S` file given to the driver goes through the C preprocessor with the target's macros and headers, so `#include <asm/unistd.h>` gives `__NR_write`, `__NR_exit_group` and `#if __riscv_xlen != 64` works [E] (`gcc -nostdlib -static m.S` with its own `_start`, exit status 7). `scripts/rv-run.sh` instead uses the host `cpp -undef`, which has no target macros or headers (`assembler-gas-llvm.md` section 12).
- A whole function can be written in a C file with a file-scope `asm("...")`: extended asm must be inside a function, so file scope takes basic asm [S3] [E] [E-clang] (example 5.3).
- `__attribute__((naked))` exists for RISC-V: no prologue or epilogue is generated, and only basic asm is supported in the body [S8] [E] [E-clang]. The body must end with its own `ret`.

## 3. Inline asm syntax (GCC extended asm)

```text
__asm__ [volatile] ( "template" : outputs [ : inputs [ : clobbers ] ] );
operand:  [ [name] ] "constraint" (c_expression)        referenced as %0, %1, ... or %[name]
```

- Shape and operand syntax [S1] [S5]. Use `__asm__` instead of `asm` in code built with `-std=c..` or `-ansi` [S1].
- GCC may delete an asm whose outputs are unused, and may move one out of a loop when its inputs do not change; `volatile` stops both. An asm with no outputs is implicitly volatile [S11]. Measured at -O2 [E]: `__asm__("csrw fcsr, %0" :: "r"(v))` is kept without `volatile`; `__asm__("csrrw %0, fcsr, zero" : "=r"(x))` with `x` unused is deleted. A syscall or a CSR access with an output therefore needs `volatile`; on a no-output asm it is harmless.
- Outputs start with `=` (written only) or `+` (read and written) [S5]. With `=` the old value is not available to the template.
- Add `&` to an output that a multi-instruction template writes before it has read every input, or GCC may put it in the same register as an input [S5]. A single instruction that reads its sources before it writes `rd` does not need it: `amoswap` uses "the original value in _rs2_" [S12], and example 5.2 with `"=r"(old)` ran correctly as `amoswap.w.aqrl a5,a5,(a2)` (gcc) and `a0,a1,(a0)` (clang) [E] [E-clang]. The `&` in 5.2 is harmless.
- GCC does not parse the template: it substitutes operands and passes the text to `as` [S2]. Errors therefore come from the assembler, with its messages (`assembler-gas-llvm.md` section 10), and `-S` accepts a template that `as` rejects: `__asm__("bogus a0")` compiles with `-S` and fails with `Error: unrecognized opcode` only when assembled [E].
- Several `asm` statements are not guaranteed to stay adjacent; instructions that must be consecutive go in one statement [S4].

## 4. RISC-V constraints and clobbers

| Constraint | Meaning | Printed as |
|---|---|---|
| `r` | general register [S9] | `a5` |
| `f` | floating-point register [S9] | `fa5` |
| `I` | 12-bit signed immediate [S9]; out of range is `error: impossible constraint in 'asm'` [E] | `-2048`..`2047` |
| `J` | integer zero [S9] | `0` |
| `K` | 5-bit unsigned immediate, for CSR instructions [S9] | `0`..`31` |
| `A` | an address held in a general register [S9]; use with a memory operand `(*p)` | `0(aN)` [E] |
| `S` | absolute symbolic address [S9]. With this gcc's default PIE it worked only for a symbol defined in the file; an extern variable or function gave `impossible constraint in 'asm'` unless `-fno-pie`; with `-fPIC` only a `static` one worked. Clang 18 accepted all [E] [E-clang] | symbol |
| `vr`, `vd`, `vm` | vector register; excluding v0; only v0 [S9] | `vN` |

- A specific register is chosen with a local register variable: `register long a7 __asm__("a7") = n;` and then `"r"(a7)`. This is the only supported use of local register variables [S7]. RISC-V has no per-register constraint letters in this list [S9].
- Clobbers are register names plus the special `"memory"` and `"cc"`. A clobber may not overlap an input or output operand [S6]. `"memory"` says the asm reads or writes memory not listed in its operands [S6].
- `"t0", "ra"` in the clobber list work: with `"ra"` clobbered GCC saves `ra` in the prologue and restores it in the epilogue (`sd ra,8(sp)` / `ld ra,8(sp)`) [E]. `"fs0"` and `"v1"` are accepted; `"fs0"` makes GCC save it (`fsd fs0,8(sp)`) [E].
- `"cc"` names a flags register [S6]; RISC-V has none (`isa-rv64.md` section 4). GCC 13 accepts `"cc"` on RISC-V [E]; it is harmless and not needed.
- `"sp"` in a clobber list is deprecated (`warning: listing the stack pointer register 'sp' in a clobber list is deprecated`) [E]. Do not move `sp` in inline asm.

## 5. Worked examples

### 5.1 Raw Linux syscall without libc wrappers

```c
// check: run exit=0 stdout="hi\n"
static long sys3(long n, long a, long b, long c)
{
    register long a7 __asm__("a7") = n;       /* no function call between these lines and the asm */
    register long a0 __asm__("a0") = a;
    register long a1 __asm__("a1") = b;
    register long a2 __asm__("a2") = c;
    __asm__ volatile ("ecall" : "+r"(a0) : "r"(a7), "r"(a1), "r"(a2) : "memory");
    return a0;                                 /* result, or -errno in [-4095, -1] */
}
int main(void)
{
    long n = sys3(64, 1, (long)"hi\n", 3);     /* write(1, "hi\n", 3) */
    long e = sys3(64, -1, (long)"x", 1);       /* bad fd: -EBADF = -9; errno is not touched */
    return (n == 3 && e == -9) ? 0 : 1;
}
```

Syscall numbers and the error convention: `linux-userspace.md` sections 1-2. `objdump -d` shows `li a7,64` ... `ecall` inlined into `main` [E] [E-clang].

### 5.2 Atomic swap, a CSR read, and one instruction from an extension the file is not built for

```c
// check: run exit=0
#include <stdint.h>
static inline int32_t swap_w(int32_t *p, int32_t v)
{
    int32_t old;                               /* '&' not required for one amoswap; harmless */
    __asm__ volatile ("amoswap.w.aqrl %0, %2, %1" : "=&r"(old), "+A"(*p) : "r"(v));
    return old;
}
static inline unsigned long read_fcsr(void)
{
    unsigned long v;
    __asm__ volatile ("frcsr %0" : "=r"(v));
    return v;
}
static inline unsigned long ctz_zbb(unsigned long x)
{
    unsigned long r;                           /* file is rv64gc; enable Zbb for this instruction only */
    __asm__ (".option push\n\t.option arch, +zbb\n\tctz %0, %1\n\t.option pop" : "=r"(r) : "r"(x));
    return r;
}
int main(void)
{
    int32_t cell = 5;
    if (swap_w(&cell, 9) != 5 || cell != 9) return 1;
    if (read_fcsr() != 0) return 2;
    if (ctz_zbb(0x50) != 4) return 3;
    return 0;
}
```

With gcc the disassembly has `amoswap.w.aqrl a5,a2,(a1)`, `frcsr a5` and `ctz a5,a5` [E]. The clang build uses other registers, and GNU objdump shows its `ctz` as `.insn 4, 0x60151513`: clang emits only a plain `$x.0` mapping symbol for `.option arch`, while gcc emits one ending in `_zbb1p0` [E-clang]. `.option arch, +zbb` only makes the assembler accept the instruction: the CPU must still have Zbb, or the program dies with SIGILL (exit 132). QEMU 8.2.2 `-cpu max` and also `-cpu rv64` have Zbb (exit 0); `-cpu rv64,zbb=false` gives exit 132 [E].

### 5.3 A function written in assembly inside a C file

```c
// check: run exit=0
__asm__(".globl twice\n\t.type twice, @function\ntwice:\n\tslli a0, a0, 1\n\tret\n\t.size twice, .-twice");
long twice(long);
__attribute__((naked)) long add3(long a, long b, long c)
{
    __asm__("add a0, a0, a1\n\tadd a0, a0, a2\n\tret");
}
int main(void) { return (twice(21) == 42 && add3(1, 2, 4) == 7) ? 0 : 1; }
```

## 6. RVV intrinsics

- Header `riscv_vector.h` declares them; GCC 13 implements version 0.11 of the intrinsics specification [S10] (`__riscv_v_intrinsic` is 11000 [E]). Without `v` in `-march` the include fails: `#error "Vector intrinsics require the vector extension."` [E].
- Naming, policy suffixes (`_tu`, `_m`, ...) and what `vl` means: `vector-and-performance.md` sections 4 and 16.

```c
// check: run exit=0 march=rv64gcv
#include <riscv_vector.h>
#include <stddef.h>
static void saxpy(size_t n, float a, const float *x, float *y)   /* y[i] += a * x[i] */
{
    for (size_t vl; n > 0; n -= vl, x += vl, y += vl) {
        vl = __riscv_vsetvl_e32m1(n);                             /* elements this round */
        vfloat32m1_t vx = __riscv_vle32_v_f32m1(x, vl);
        vfloat32m1_t vy = __riscv_vle32_v_f32m1(y, vl);
        __riscv_vse32_v_f32m1(y, __riscv_vfmacc_vf_f32m1(vy, a, vx, vl), vl);
    }
}
int main(void)
{
    static float x[37], y[37];
    for (int i = 0; i < 37; i++) { x[i] = (float)i; y[i] = 1.0f; }
    saxpy(37, 2.0f, x, y);
    for (int i = 0; i < 37; i++) if (y[i] != 2.0f * (float)i + 1.0f) return 1;
    return 0;
}
```

Run it at several vector lengths: `-cpu max` (VLEN 128), `-cpu rv64,v=true,vlen=256,vext_spec=v1.0` and `vlen=1024` all exit 0; `-cpu rv64` (no V) dies with SIGILL, exit 132 [E] [E-clang].

## 7. Pitfalls

| Pitfall | What happens | Fix |
|---|---|---|
| A function call (or anything that may become one) between a `register ... __asm__("a0")` assignment and the asm | the register "can be call-clobbered by subsequent code, including function calls" [S7] | assign the register variables last, compute arguments into plain locals first |
| Output without `&`, written by an earlier instruction of the template before a later one reads an input | GCC may share one register for both [S5] | `"=&r"` |
| Missing `volatile` on an asm with outputs (syscall, `csrr`) | deleted when the outputs are unused [S11] [E], or moved out of a loop [S11] | `__asm__ volatile` |
| Memory touched through a pointer operand but no `"memory"` clobber or `A`/`m` operand | compiler may keep stale values in registers [S6] | add `"memory"` or pass the object as an operand |
| `ret`, or a changed `sp`, inside ordinary inline asm | skips the compiler's epilogue | only in `naked` functions (basic asm only [S8]) |
| Instruction from an extension not in `-march` | assembler error ``unrecognized opcode `ctz a5,a5', extension `zbb' required`` [E] | add it to `-march`, or `.option push` / `.option arch, +ext` / `.option pop` [E] |
| `rdcycle` / `rdinstret` in inline asm copied from a tutorial | SIGILL in Linux userspace by default (`isa-rv64.md` 9.1) | `rdtime`, or `perf` |
| Syscall result compared with -1 and `errno` read | raw `ecall` returns -errno in `a0`; `errno` belongs to libc (`linux-userspace.md` section 1) | test `(unsigned long)r >= -4095UL` |
| Inline asm that uses `v` registers without naming them as clobbers | vector registers are caller-saved, the compiler may hold live values there (`vector-and-performance.md` section 8) | list them (`"v1"`), or let GCC pick with `"=vr"(v)` operands (a `vsetivli` + `vmv.v.i` statement with a `vr` output ran correctly [E]) |
| Inline asm that executes `vsetvli`/`vsetivli` without `"vl", "vtype"` clobbers | GCC 13 may keep using the old `vl`/`vtype`: in the test below it did not set them again, SIGILL (exit 132) [E]; clang 18 set them again [E-clang] | list `"vl", "vtype"` (GCC accepts them) |
| Assuming clang behaves the same | the five `c` examples in this file built and ran with clang 18.1.3 (5.2's disassembly differs, see 5.2) [E-clang]; anything else is `unverified` for clang | test with the user's compiler |

The `vsetivli` row, tested with GCC 13.3. The `"v24"` clobber is not needed by this asm; it is the case where GCC dropped the second `vsetivli`. With no clobber list at all, GCC did set `vl` again [E]. Do not rely on either: list `"vl", "vtype"`.

```c
// check: run exit=0 march=rv64gcv
#include <riscv_vector.h>
int main(void)
{
    int o[4] = {0};
    vint32m1_t v = __riscv_vmv_v_x_i32m1(3, 4);              /* GCC sets vl=4, e32 */
    __asm__ volatile ("vsetivli zero, 1, e8, m1, ta, ma" ::: "v24", "vl", "vtype");
    __riscv_vse32_v_i32m1(o, v, 4);                          /* GCC must set vl=4, e32 again */
    return o[0] + o[1] + o[2] + o[3] == 12 ? 0 : 1;
}
```

Without `"vl", "vtype"` (this block saved as `vs.c`) [E]:

```console
$ sed 's/, "vl", "vtype"//' vs.c > bad.c
$ riscv64-linux-gnu-gcc -O2 -march=rv64gcv -S -o - bad.c | grep -E "vset|vse32"
	vsetivli	zero,4,e32,m1,ta,ma
	vsetivli zero, 1, e8, m1, ta, ma
	vse32.v	v25,0(a4)
$ riscv64-linux-gnu-gcc -O2 -march=rv64gcv -static bad.c -o bad; qemu-riscv64-static -cpu max ./bad; echo $?
bash: line 1: 13860 Illegal instruction     qemu-riscv64-static -cpu max ./bad
132
```
