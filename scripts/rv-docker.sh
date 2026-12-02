#!/bin/sh
# rv-docker.sh: run the RISC-V toolchain inside a container, for hosts without the apt packages (macOS, Windows, other Linux).
# usage: rv-docker.sh build              build the image from the skill's Dockerfile (done automatically on first use)
#        rv-docker.sh CMD [ARGS...]      run CMD in the container; the current directory is mounted at /work
# examples:
#        rv-docker.sh rv-run.sh -d prog.s                          assemble, link, run, print exit=N
#        rv-docker.sh check_examples.py notes.md                   check the asm and c blocks of a markdown file
#        rv-docker.sh sh -c 'riscv64-linux-gnu-as --version'       any toolchain command
#        rv-docker.sh sh                                           interactive shell (gdb: run qemu -g and gdb-multiarch in it)
# Files must be under the current directory: only it is visible in the container. The skill's scripts are on PATH there.
# Environment: RV_DOCKER=docker|podman (default: first one found), RV_IMAGE (default assembly-riscv),
#              RV_DOCKER_ARGS (extra `run` arguments, e.g. "-p 1234:1234"), RV_BASE (base image for build, default ubuntu:24.04).
#              RV_EXTRAS=1 at build time adds qemu-system-riscv64 and the Z80 tools (bare-metal and Z80/x86 example checks).
# Exit status: that of CMD; 127 if no container runtime is found.

here=$(cd "$(dirname "$0")" && pwd) || exit 2
root=$(dirname "$here")
image=${RV_IMAGE:-assembly-riscv}
engine=${RV_DOCKER:-}
if [ -z "$engine" ]; then
    for e in docker podman; do command -v "$e" >/dev/null 2>&1 && { engine=$e; break; }; done
fi
if [ -z "$engine" ] || ! command -v "$engine" >/dev/null 2>&1; then
    echo "rv-docker: neither docker nor podman is on PATH" >&2
    echo "rv-docker: install Docker Desktop (macOS, Windows), OrbStack or colima (macOS), or docker/podman (Linux), then start it" >&2
    exit 127
fi
[ $# -ge 1 ] || { sed -n '2,14p' "$0" >&2; exit 2; }

build() { "$engine" build ${RV_BASE:+--build-arg "BASE=$RV_BASE"} ${RV_EXTRAS:+--build-arg "EXTRAS=$RV_EXTRAS"} -t "$image" "$root"; }
if [ "$1" = build ]; then build; exit $?; fi
if ! "$engine" image inspect "$image" >/dev/null 2>&1; then
    echo "rv-docker: image $image not found, building it (one time, needs network)" >&2
    build >&2 || { echo "rv-docker: build failed; is the $engine daemon running?" >&2; exit 125; }
fi
tty=; [ -t 0 ] && [ -t 1 ] && tty=-t
# Run as the calling user only where that is needed and safe: Docker on a Linux host, where files written by a
# root container would be left root-owned. On macOS and Windows the VM's file sharing already maps them to the
# desktop user (and a non-root container user can find the mount unwritable there); rootless podman maps root too.
user=
case "$(uname -s)-$(basename "$engine")" in
    Linux-docker) user="-u $(id -u):$(id -g)" ;;
esac
# shellcheck disable=SC2086
exec "$engine" run --rm -i $tty $user \
    -v "$PWD":/work -w /work -v "$here":/opt/rv:ro $RV_DOCKER_ARGS "$image" "$@"
