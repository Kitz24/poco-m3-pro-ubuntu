#!/bin/bash
# Get everything that is not stored on the main branch. Expects the repo at ~/poco-linux. Safe to re-run.
set -euo pipefail
cd "$HOME/poco-linux"
URL=$(git remote get-url origin)
# our kernel (branch "kernel" of this repo: upstream snapshot + our commit)
[ -d camellia ] || git clone --depth 2 --single-branch -b kernel "$URL" camellia
at() { [ -d "$1" ] || git clone --filter=blob:none --no-checkout --depth 1 --revision="$3" "$2" "$1"; }
# reference projects, at the commits used here
at a22x https://github.com/Dodaskot/a22x-mainline 96badf1a348b351f4f808be258217e4bf56cc37e; git -C a22x checkout -q
if [ ! -f stock/src/include/linux/mfd/ktd3136.h ]; then      # Xiaomi's GPL kernel: only the parts we read
    at stock/src https://github.com/cristidclxvi/android_kernel_xiaomi_camellia f43ae03a7f3848957ad20210871b3fd5f0f3ee55
    git -C stock/src sparse-checkout set --no-cone /drivers/misc/mediatek/base/power/cpufreq_v1/src/mach/mt6833/ \
        /drivers/input/touchscreen/mediatek/NT36672C/ /sound/soc/mediatek/aw87559/ /drivers/misc/mediatek/leds/ktd3136_bl.c /include/linux/mfd/ktd3136.h
    git -C stock/src checkout -q
fi
get() { mkdir -p "$(dirname "$1")"; [ -f "$1" ] || curl -fL -o "$1" "$2"; echo "$3  $1" | sha256sum -c; }
get dl/alpine-minirootfs-3.23.8-aarch64.tar.gz https://dl-cdn.alpinelinux.org/alpine/v3.23/releases/aarch64/alpine-minirootfs-3.23.8-aarch64.tar.gz 3f1bd6811370264cc363bb991ff15ac67621b239ea6e25ff2eb22af3d0641473
get rootfs/ubuntu-base-26.04.1-base-arm64.tar.gz https://cdimage.ubuntu.com/ubuntu-base/releases/26.04/release/ubuntu-base-26.04.1-base-arm64.tar.gz 5a1906794ced63a71a8119c3f211ef5f0bbe0a243001b4bbd41fdf80c5b219fd
