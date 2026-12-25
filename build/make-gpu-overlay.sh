#!/bin/bash
# Build only the module with the graphics clocks and voltages. usage: make-gpu-overlay.sh OUT.ko   (no flashing needed)
set -euo pipefail
P=$HOME/poco-linux; T=$(mktemp -d); trap 'rm -rf -- "$T"' EXIT; K=$P/camellia
cpp -nostdinc -undef -x assembler-with-cpp -I $K/include $K/camellia/camellia-gpu-late.dts | dtc -q -@ -I dts -O dtb -o $T/gpu.dtbo
fdtoverlay -i $P/build/poco4.dtb -o $T/check.dtb $T/gpu.dtbo
cp $K/camellia/camellia-gpu-overlay.c $T/; echo 'obj-m := camellia-gpu-overlay.o' > $T/Makefile
( echo 'static const unsigned char gpu_dtbo[] = {'; python3 -Ic 'import sys; print(",".join(map(str,open(sys.argv[1],"rb").read())))' $T/gpu.dtbo; echo '};' ) > $T/gpu-dtbo.h
make -s -C $K O=$P/out M=$T ARCH=arm64 LLVM=1 modules; llvm-strip --strip-debug -o "$1" $T/camellia-gpu-overlay.ko; modinfo -F vermagic "$1"
dtc -q -I dtb -O dts $T/check.dtb | grep -E "opp-(390|700)000000 \{" -A3
