#!/bin/sh
# rv-run.sh: assemble + link + run one RV64 .s or .S file (own _start, raw Linux syscalls) under qemu-user.
# usage: rv-run.sh [-m MARCH] [-c CPU] [-d] [-R] [-k] [-g PORT] prog.s|prog.S [program args...]
#   -m MARCH  as -march (default rv64gcv_zba_zbb_zbs)
#   -c CPU    qemu -cpu model or property list (default max)
#   -d        print `objdump -dr -M no-aliases` of the linked binary before running
#   -R        link with ld --no-relax (no gp-relative rewrites)
#   -k        keep the build directory and print its path
#   -g PORT   qemu waits for gdb on PORT; prints the gdb-multiarch command to use (implies -k)
# A .S file goes through the host C preprocessor first (cpp, else gcc -E; -x assembler-with-cpp -undef).
# Prints "exit=N" and exits with N. N > 128 is 128+signal only if the guest was killed; a plain exit status is 8 bits and can be > 128 too.
# Build failures exit 125 (cpp or as) or 126 (ld), missing tools 127, so they cannot be mistaken for a small program status.

march=rv64gcv_zba_zbb_zbs cpu=max dump=0 norelax=0 keep=0 port= pp=
usage() { sed -n '2,13p' "$0" >&2; exit 2; }
while getopts m:c:dRkg:h opt; do
    case $opt in
        m) march=$OPTARG ;;
        c) cpu=$OPTARG ;;
        d) dump=1 ;;
        R) norelax=1 ;;
        k) keep=1 ;;
        g) port=$OPTARG; keep=1 ;;
        *) usage ;;
    esac
done
shift $((OPTIND - 1))
[ $# -ge 1 ] || usage
src=$1; shift
[ -r "$src" ] || { echo "rv-run: cannot read $src" >&2; exit 2; }

missing=
for t in riscv64-linux-gnu-as riscv64-linux-gnu-ld riscv64-linux-gnu-objdump; do
    command -v "$t" >/dev/null 2>&1 || missing="$missing $t"
done
qemu=$(command -v qemu-riscv64-static 2>/dev/null || command -v qemu-riscv64 2>/dev/null)
[ -n "$qemu" ] || missing="$missing qemu-riscv64-static|qemu-riscv64"
if [ -n "$port" ] && ! command -v gdb-multiarch >/dev/null 2>&1; then missing="$missing gdb-multiarch"; fi
if [ -n "$missing" ]; then
    echo "rv-run: not on PATH:$missing" >&2
    echo "rv-run: install: sudo apt install binutils-riscv64-linux-gnu qemu-user-static gdb-multiarch" >&2
    echo "rv-run: no sudo: apt-get download those packages, dpkg -x each .deb into a dir, add its usr/bin to PATH and usr/lib/x86_64-linux-gnu to LD_LIBRARY_PATH" >&2
    exit 127
fi
case $src in
    *.S) if command -v cpp >/dev/null 2>&1; then pp=cpp
         elif command -v gcc >/dev/null 2>&1; then pp="gcc -E"
         else
             echo "rv-run: $src is a .S file and needs the C preprocessor, but neither cpp nor gcc is on PATH" >&2
             echo "rv-run: install: sudo apt install cpp  (or preprocess elsewhere: cpp -P -x assembler-with-cpp $src > x.s, then run x.s)" >&2
             exit 127
         fi ;;
esac

dir=$(mktemp -d "${TMPDIR:-/tmp}/rv-run.XXXXXX") || exit 2
if [ $keep = 1 ]; then trap "echo \"rv-run: build dir kept; remove it with: rm -rf '$dir'\" >&2" EXIT
else trap 'rm -rf "$dir"' EXIT; fi
base=$(basename "$src"); base=${base%.[sS]}
obj=$dir/$base.o exe=$dir/$base asrc=$src
if [ -n "$pp" ]; then
    asrc=$dir/$base.pp.s
    $pp -x assembler-with-cpp -undef "$src" -o "$asrc" || { echo "rv-run: cpp failed" >&2; exit 125; }
fi
riscv64-linux-gnu-as -g -march="$march" -o "$obj" "$asrc" || { echo "rv-run: as failed" >&2; exit 125; }
if [ $norelax = 1 ]; then riscv64-linux-gnu-ld --no-relax -o "$exe" "$obj" || { echo "rv-run: ld failed" >&2; exit 126; }
else riscv64-linux-gnu-ld -o "$exe" "$obj" || { echo "rv-run: ld failed" >&2; exit 126; }; fi
[ $dump = 1 ] && riscv64-linux-gnu-objdump -dr -M no-aliases "$exe"
[ $keep = 1 ] && echo "rv-run: build dir $dir" >&2

if [ -n "$port" ]; then
    echo "rv-run: waiting for gdb; in another terminal run:" >&2
    echo "  gdb-multiarch -q -ex 'set architecture riscv:rv64' -ex 'file $exe' -ex 'target remote :$port'" >&2
    "$qemu" -cpu "$cpu" -g "$port" "$exe" "$@"
else
    "$qemu" -cpu "$cpu" "$exe" "$@"
fi
rc=$?
if [ $rc -gt 128 ] && [ $rc -le 192 ]; then echo "exit=$rc (signal $((rc - 128)) if the guest was killed, else a plain exit status)"; else echo "exit=$rc"; fi
exit $rc
