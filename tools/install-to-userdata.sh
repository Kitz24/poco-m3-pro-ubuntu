#!/bin/sh
# Writes the checked Ubuntu image to userdata, and nowhere else. usage: install.sh IMG_SHA256 IMG_BYTES
set -eu
SHA=$1; N=$2
D=; for u in /sys/class/block/*/uevent; do grep -q '^PARTNAME=userdata$' "$u" && D=$(sed -n 's/^DEVNAME=//p' "$u"); done
B=/sys/class/block/$D
[ "$D" = sdc59 ] && [ "$(cat $B/start)" = 22872064 ] && [ "$(cat $B/size)" = 102055872 ] || { echo "WRONG TARGET $D, nothing written"; exit 1; }
grep -q "/dev/$D" /proc/mounts && { echo "target is mounted, nothing written"; exit 1; }
got=$(gunzip -c /ubuntu.img.gz | sha256sum | cut -d' ' -f1)
[ "$got" = "$SHA" ] || { echo "image damaged ($got), nothing written"; exit 1; }
echo "image verified, erasing and writing /dev/$D"
blkdiscard /dev/$D 2>&1 || echo "discard not supported, continuing"
gunzip -c /ubuntu.img.gz | dd of=/dev/$D bs=1M iflag=fullblock conv=fsync 2>&1 || exit 1
sync; echo 3 > /proc/sys/vm/drop_caches
back=$(dd if=/dev/$D bs=1M count=$((N/1048576)) 2>/dev/null | sha256sum | cut -d' ' -f1)
[ "$back" = "$SHA" ] && echo "INSTALL-OK read back matches" || { echo "READBACK MISMATCH $back"; exit 1; }
