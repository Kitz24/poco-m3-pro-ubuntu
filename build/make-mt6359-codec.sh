#!/bin/bash
# Build only the sound chip driver, with the microphone wiring as a module option. usage: make-mt6359-codec.sh OUT.ko   (no flashing needed)
# mic_type=A,B,C for inputs AIN0, AIN1, AIN2/3: 1 ACC, 2 DMIC, 3 DCC, 4 DCC ECM differential, 5 DCC ECM single, -1 device tree
set -euo pipefail
P=$HOME/poco-linux; T=$(mktemp -d); trap 'rm -rf -- "$T"' EXIT; K=$P/camellia
cp $K/sound/soc/codecs/mt6359.[ch] $T/
echo 'obj-m := snd-soc-mt6359.o
snd-soc-mt6359-y := mt6359.o' > $T/Makefile
make -s -C $K O=$P/out M=$T ARCH=arm64 LLVM=1 modules; llvm-strip --strip-debug -o "$1" $T/snd-soc-mt6359.ko; modinfo -F vermagic "$1"; modinfo -F parm "$1"
