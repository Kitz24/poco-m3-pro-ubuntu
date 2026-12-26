#!/bin/bash
# Build only the charger driver. usage: make-charger.sh OUT.ko   (no flashing needed)
set -euo pipefail
P=$HOME/poco-linux; T=$(mktemp -d); trap 'rm -rf -- "$T"' EXIT; K=$P/camellia
cp $K/drivers/power/supply/mt6360_charger.c $T/; echo 'obj-m := mt6360_charger.o' > $T/Makefile
make -s -C $K O=$P/out M=$T ARCH=arm64 LLVM=1 modules; llvm-strip --strip-debug -o "$1" $T/mt6360_charger.ko; modinfo -F vermagic "$1"
