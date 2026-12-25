#!/bin/bash
# usage: make-initramfs.sh OUT   (packs as root-owned without needing root)
set -euo pipefail
P=$HOME/poco-linux; T=$(mktemp -d); trap 'rm -rf -- "$T"' EXIT
mkdir "$T/root"; tar -xzf "$P/dl/alpine-minirootfs-3.23.8-aarch64.tar.gz" -C "$T/root"
install -m755 "$P/build/init" "$T/root/init"
install -Dm644 "$P/stock/firmware/nt36672c_tm_01_ts_fw.bin" "$T/root/lib/firmware/nt36672c_tm_01_ts_fw.bin"
mkdir -p "$T/root/dev"
cc -O2 -o "$T/gen" "$P/camellia/usr/gen_init_cpio.c"
printf 'nod /dev/console 0600 0 0 c 5 1\nnod /dev/null 0666 0 0 c 1 3\n' > "$T/dev.list"
bash "$P/camellia/usr/gen_initramfs.sh" -h >/dev/null 2>&1 || true
( cd "$T/root" && find . -mindepth 1 -printf '%P\0' | sort -z | cpio --null -o -H newc -R 0:0 --quiet ) > "$T/a.cpio"
"$T/gen" "$T/dev.list" > "$T/b.cpio"
cat "$T/a.cpio" "$T/b.cpio" | gzip -9n > "$1"; ls -l "$1"
