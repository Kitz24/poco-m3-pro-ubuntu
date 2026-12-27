#!/bin/bash
# Build only the battery driver (percentage, current, temperature). usage: make-fuel-gauge.sh OUT.ko   (no flashing needed)
# Reload without losing the percentage: rmmod mt6359_fuel_gauge; insmod OUT.ko start_capacity=NN. The temperature needs make-auxadc.sh's module.
set -euo pipefail
P=$HOME/poco-linux; T=$(mktemp -d); trap 'rm -rf -- "$T"' EXIT; K=$P/camellia
cp $K/drivers/power/supply/mt6359-fuel-gauge.c $T/; echo 'obj-m := mt6359-fuel-gauge.o' > $T/Makefile
make -s -C $K O=$P/out M=$T ARCH=arm64 LLVM=1 modules; llvm-strip --strip-debug -o "$1" $T/mt6359-fuel-gauge.ko; modinfo -F vermagic "$1"
