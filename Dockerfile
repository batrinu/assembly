# Toolchain image for the assembly-riscv skill: the same Ubuntu 24.04 packages the references were checked with.
# Releases after 24.04 ship qemu-riscv64 in `qemu-user` (no `qemu-user-static` candidate on 26.04), hence the fallback.
# For macOS, Windows and Linux distributions without these apt packages. Build and use it through scripts/rv-docker.sh.
ARG BASE=ubuntu:24.04
FROM ${BASE}
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      binutils-riscv64-linux-gnu gdb-multiarch python3 cpp ca-certificates \
 && (DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends qemu-user-static \
     || DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends qemu-user) \
 && rm -rf /var/lib/apt/lists/*
# Optional C side (references/c-and-inline-asm.md). Kept in its own layer so the image still builds where it is missing.
RUN apt-get update \
 && (DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      gcc-riscv64-linux-gnu libc6-dev-riscv64-cross \
     || echo "assembly-riscv: riscv gcc not installed; C blocks will be skipped") \
 && rm -rf /var/lib/apt/lists/*
# Optional Z80 tools for references/from-other-isas.md (scripts/check_foreign.py skips its blocks without them).
RUN apt-get update \
 && (DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends z80asm sdcc-ucsim \
     || echo "assembly-riscv: Z80 tools not installed; z80 blocks will be skipped") \
 && rm -rf /var/lib/apt/lists/*
# Optional full-system emulator for the bare-metal blocks of references/privileged-and-bare-metal.md.
RUN apt-get update \
 && (DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends qemu-system-misc \
     || echo "assembly-riscv: qemu-system not installed; system blocks will be skipped") \
 && rm -rf /var/lib/apt/lists/*
ENV PATH=/opt/rv:$PATH HOME=/tmp
WORKDIR /work
