#!/bin/bash
# Boot a camellia-format image in QEMU the way LK does: unpack the header-v2
# image, gunzip the kernel to 0x40080000, put the ramdisk at 0x51100000, jump.
# Only the device tree differs (QEMU's own), so this checks the shim, kernel,
# initramfs and image format, not the phone's hardware.
set -euo pipefail
P=$HOME/poco-linux; T=$(mktemp -d); trap 'rm -rf -- "$T"' EXIT
RAMDISK=${1:-$P/build/test-initramfs.gz}; SECS=${SECS:-40}; CMDS=${CMDS:-uname -a}
M="virt,gic-version=3"; CPU=cortex-a76
qemu-system-aarch64 -M $M,dumpdtb="$T/virt.dtb" -cpu $CPU -smp 4 -m 3072 -display none >/dev/null 2>&1
python3 "$P/build/make-boot.py" --stock "$HOME/phone-backup-2026-12-25/partitions/boot_a.img" \
  --image "$P/out/arch/arm64/boot/Image" --dtb "$T/virt.dtb" --ramdisk "$RAMDISK" \
  --bootargs "console=ttyAMA0 loglevel=6 panic=5" --out "$T/boot.img"
unpack_bootimg --boot_img "$T/boot.img" --out "$T/u" >/dev/null
gunzip -c "$T/u/kernel" > "$T/payload"
cmp "$T/u/dtb" <(unpack_bootimg --boot_img "$HOME/phone-backup-2026-12-25/partitions/boot_a.img" --out "$T/s" >/dev/null; cat "$T/s/dtb") && echo "stock dtb section: identical"
timeout "$SECS" qemu-system-aarch64 -M $M -cpu $CPU -smp 4 -m 3072 -nographic -no-reboot \
  -kernel "$T/payload" -device loader,file="$T/u/ramdisk",addr=0x51100000,force-raw=on 2>&1 | tee "$T/log" > "$P/build/qemu.log"; cat "$T/log" | grep -aE "Linux version|Machine model|Memory:|initramfs|init reached|poco\]|panic|Kernel offset|Oops|BUG|apparmor|AppArmor" || true
grep -aq "init reached" "$T/log" && echo "PASS: reached our init" || { echo "FAIL"; tail -30 "$T/log"; exit 1; }
