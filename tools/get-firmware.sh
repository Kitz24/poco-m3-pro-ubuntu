#!/bin/bash
# Get the phone's firmware from Xiaomi's official MIUI package; it is not ours to publish. Fills stock/firmware and checks every file.
# usage: tools/get-firmware.sh [PACKAGE.tgz]    without a file it downloads 4.8 GB. Needs about 12 GB free in dl/, and: curl tar simg2img lpunpack debugfs
set -euo pipefail
R=$(cd "$(dirname "$(realpath "$0")")/.." && pwd); N=camellia_in_global_images_V14.0.6.0.TKSINXM_20230922.0000.00_13.0_in_940393ef3c.tgz
URL=https://cdnorg.d.miui.com/V14.0.6.0.TKSINXM/$N      # same file: https://bn.d.miui.com/V14.0.6.0.TKSINXM/$N
for c in curl tar simg2img lpunpack debugfs; do command -v $c >/dev/null || { echo "missing program: $c (Arch: android-tools e2fsprogs; Debian/Ubuntu: android-sdk-libsparse-utils android-sdk-platform-tools e2fsprogs)"; exit 1; }; done
mkdir -p "$R/dl" "$R/stock/firmware"; F=${1:-$R/dl/$N}; [ -f "$F" ] || curl -fL -C - -o "$F" "$URL"
W=$(mktemp -d "$R/dl/fw.XXXXXX"); trap 'rm -rf "$W"' EXIT
echo "unpacking the system image, takes some minutes"; tar -xzf "$F" -C "$W" --wildcards --strip-components=2 '*/images/super.img'
simg2img "$W/super.img" "$W/raw.img" 2>/dev/null || mv "$W/super.img" "$W/raw.img"; rm -f "$W/super.img"
lpunpack -p vendor_a "$W/raw.img" "$W" || lpunpack -p vendor "$W/raw.img" "$W"; rm -f "$W/raw.img"
V=$(ls "$W"/vendor*.img | head -1); mkdir "$W/out"; debugfs -R "rdump /firmware $W/out" "$V" >/dev/null 2>&1 || true
[ -n "$(ls -A "$W/out/firmware" 2>/dev/null)" ] || { echo "no firmware folder in $V: $(file -b "$V")"; exit 1; }
bad=0; while read -r sum name; do f=$(find "$W/out/firmware" -name "$name" -type f | head -1)
  if [ -n "$f" ] && echo "$sum  $f" | sha256sum -c --status; then install -m644 "$f" "$R/stock/firmware/$name"; else echo "missing or different: $name"; bad=$((bad+1)); fi
done < "$R/stock/firmware.sha256"; echo "$(wc -l < "$R/stock/firmware.sha256") files wanted, $bad problems"; [ $bad = 0 ]
