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
# Extras, off by default because they roughly double the image: the full-system emulator for the bare-metal blocks
# of references/privileged-and-bare-metal.md, and Z80 + native binutils for references/from-other-isas.md.
# Build with them: RV_EXTRAS=1 scripts/rv-docker.sh build. Without them those blocks are reported as SKIP.
ARG EXTRAS=0
RUN if [ "$EXTRAS" = 1 ]; then apt-get update \
 && for p in "qemu-system-riscv qemu-system-misc" "z80asm" "sdcc-ucsim" "binutils"; do \
      ok=0; for c in $p; do \
        if [ $ok = 0 ] && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends $c; then ok=1; fi; \
      done; [ $ok = 1 ] || echo "assembly-riscv: none of [$p] could be installed; its blocks will be skipped"; \
    done \
 && rm -rf /var/lib/apt/lists/*; fi
ENV PATH=/opt/rv:$PATH HOME=/tmp
WORKDIR /work
