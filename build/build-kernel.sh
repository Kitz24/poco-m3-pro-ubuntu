#!/bin/bash
# Kernel, Wi-Fi/Bluetooth/graphics modules, and the staged module tree build/modroot. Needs clang, lld, llvm.
set -euo pipefail
P=$HOME/poco-linux; O=$P/out; J=${J:-$(nproc)}; export ARCH=arm64 LLVM=1
cd $P/camellia; mkdir -p $O; [ -f $O/.config ] || cp $P/config-poco $O/.config
make -s O=$O olddefconfig; make O=$O -j$J Image modules
( cd camellia-connectivity/conn && KSRC=$P/camellia KOUT=$O ./build.sh )       # must be rebuilt for every kernel build
[ -f $P/build/poco4.dtb ] || $P/build/make-dtbs.sh
rm -rf $P/build/gpu3 $P/build/wb3
# this script's very last step copies PMIC modules we take from the kernel tree instead, so it may end with an error
( cd camellia && bash ./build_camellia_gpu.sh $O $P/build/poco4.dtb $P/build/gpu-check.dtb $P/build/gpu3 $P/build/wb3 ) || true
[ -f $P/build/gpu3/camellia-gpu-overlay.ko ] || { echo "graphics loader did not build"; exit 1; }
K=$(cat $O/include/config/kernel.release); M=$P/build/modroot; [ -e $M ] && mv $M $M.old.$(date +%s); mkdir -p $M
make -s -j$J O=$O INSTALL_MOD_PATH=$M INSTALL_MOD_STRIP=1 modules_install
X=$M/lib/modules/$K/extra; mkdir -p $X; cp camellia-connectivity/conn/out/*.ko $P/build/gpu3/camellia-gpu-overlay.ko $X/
for m in $P/build/gpu3/{clk-mt6833-mfgcfg,gpu-sched,panfrost}.ko; do find $M/lib/modules/$K/kernel -name "$(basename $m)" | grep -q . || cp $m $X/; done
$P/build/make-sdcard.sh $X; llvm-strip --strip-debug $X/*.ko; rm -f $M/lib/modules/$K/{build,source}; depmod -b $M $K
for m in $(grep -oE '\b(mtk-pmic-wrap|mt6397|mt6359-regulator|btif|wmt_drv|wmt_chrdev_wifi|wlan_6833_axi|btmtk_stp|camellia-gpu-overlay|panfrost|mt6360_charger|mt6359-auxadc|mt6359-fuel-gauge|mtk-pmic-keys|rtc-mt6397|snd-soc-mt6359|aw87559-camellia|mt6833-mt6359)\b' <(cat $P/rootfs/overlay/usr/lib/poco/{hw,radio}-start) | sort -u); do
    modprobe -d $M -S $K -n --show-depends $m >/dev/null || { echo "MISSING $m"; exit 1; }; done
echo "kernel $K ready"
