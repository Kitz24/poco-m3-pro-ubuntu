#!/bin/bash
# Build only the power chip's sensor driver (battery temperature among others). usage: make-auxadc.sh OUT.ko   (no flashing needed)
set -euo pipefail
P=$HOME/poco-linux; T=$(mktemp -d); trap 'rm -rf -- "$T"' EXIT; K=$P/camellia
cp $K/drivers/iio/adc/mt6359-auxadc.c $T/; echo 'obj-m := mt6359-auxadc.o' > $T/Makefile
make -s -C $K O=$P/out M=$T ARCH=arm64 LLVM=1 modules; llvm-strip --strip-debug -o "$1" $T/mt6359-auxadc.ko; modinfo -F vermagic "$1"
