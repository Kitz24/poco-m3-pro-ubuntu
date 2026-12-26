#!/bin/bash
# Build the memory card slot: description, card-only power driver, card driver. usage: make-sdcard.sh OUTDIR   (no flashing needed)
set -euo pipefail
P=$HOME/poco-linux; cp $P/patches/sdcard/* $P/camellia/camellia/; mkdir -p "$1"; D=$(realpath "$1"); T=$(mktemp -d); trap 'rm -rf -- "$T"' EXIT; K=$P/camellia
for n in sdcard sdcard-off; do cpp -nostdinc -undef -x assembler-with-cpp -I $K/include $K/camellia/camellia-$n.dts | dtc -q -@ -I dts -O dtb -o $T/$n.dtbo; done
fdtoverlay -i $P/build/poco4.dtb -o $T/check.dtb $T/sdcard-off.dtbo $T/sdcard.dtbo
for n in sdcard sdcard-off; do echo "static const unsigned char ${n//-/_}_dtbo[] __aligned(8) = {"; python3 -Ic 'import sys; print(",".join(map(str,open(sys.argv[1],"rb").read())))' $T/$n.dtbo; echo '};'; done > $T/sdcard-dtbo.h
cp $K/camellia/camellia-sdcard.c $T/; cp $K/drivers/mmc/host/{cqhci-core.c,cqhci.h,cqhci-crypto.h,mmc_hsq.c,mmc_hsq.h} $T/
cp $K/drivers/mmc/host/mtk-sd.c $T/mtk-sd-main.c; cp $K/drivers/regulator/mt6360-regulator.c $T/camellia-sd-power.c
# The same chip also feeds the memory (VDRAM1, VDRAM2, VMDDR). Keep only the two card supplies, so nothing else can be switched.
python3 -I - $T/camellia-sd-power.c <<'Y'
import re,sys
p=sys.argv[1]; s=open(p).read()
a=s.index('static const struct mt6360_regulator_desc mt6360_regulator_descs[]'); b=s.index('};',a)
e=re.split(r'(?=\tMT6360_REGULATOR_DESC\()',s[a:b]); k=[x for x in e[1:] if '"ldo3"' in x or '"ldo5"' in x]; assert len(e)==9 and len(k)==2
open(p,'w').write(s[:a]+e[0]+''.join(k)+s[b:])
Y
# No aliases: at start udev would otherwise load them before the corrected description, with the wrong addresses.
sed -i "/^MODULE_DEVICE_TABLE/d" $T/mtk-sd-main.c $T/camellia-sd-power.c
printf 'obj-m := camellia-sdcard.o camellia-sd-power.o camellia-sd.o\ncamellia-sd-y := mtk-sd-main.o cqhci-core.o mmc_hsq.o\nccflags-y += -Wno-unused-const-variable\n' > $T/Makefile
make -s -C $K O=$P/out M=$T ARCH=arm64 LLVM=1 modules
for m in camellia-sdcard camellia-sd-power camellia-sd; do llvm-strip --strip-debug -o "$D/$m.ko" $T/$m.ko; echo "$m $(modinfo -F vermagic "$D/$m.ko")"; done
strings "$D/camellia-sd-power.ko" | grep -xE "LDO[0-9]|BUCK[0-9]" | sort -u | paste -sd' '
