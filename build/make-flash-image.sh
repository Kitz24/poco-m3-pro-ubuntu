#!/bin/bash
# Assemble the boot image to flash. usage: make-flash-image.sh OUT.img   (STOCK=... to point at your own stock boot.img)
set -euo pipefail
cd "$HOME/poco-linux/build"; STOCK=${STOCK:-$HOME/phone-backup-2026-12-25/partitions/boot_a.img}
[ -f test-initramfs3.gz ] || ./make-initramfs.sh test-initramfs3.gz
python3 make-boot.py --stock "$STOCK" --image ../out/arch/arm64/boot/Image --dtb "${DTB:-poco4.dtb}" --ramdisk test-initramfs3.gz \
  --bootargs "console=tty0 loglevel=7 ignore_loglevel clk_ignore_unused pd_ignore_unused regulator_ignore_unused initramfs_async=0 maxcpus=8 panic=0 fbcon=font:TER16x32" --out "$1"
sha256sum "$1"
