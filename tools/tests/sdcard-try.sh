#!/bin/bash
# First test of the memory card slot, as root on the phone, with a card inserted. Nothing is made permanent: a restart undoes it.
# Only reads from the card. Each step is written to disk first, so the last line shows where a freeze happened.
# Do not read /sys/kernel/debug (clk_summary, pinctrl, gpio) around this: on 2026-12-26 the charging chip died and storage errors followed.
D=${1:-/var/lib/poco/sdcard}; L=$D/try.log; : > $L
s() { echo "$(date +%T) $*" | tee -a $L; sync -f $L; }
r() { for x in /sys/class/regulator/*; do case $(cat $x/name) in sd_*) echo "  $(cat $x/name) $(cat $x/state) $(cat $x/microvolts)";; esac; done | tee -a $L; }
T=$(date +%s)
s "1 slot description"; insmod $D/camellia-sdcard.ko || exit 1; sleep 1
s "2 card power"; insmod $D/camellia-sd-power.ko || exit 1; sleep 1; r
s "3 card driver"; insmod $D/mtk-sd.ko || exit 1; sleep 4; r
s "4 result"; ls /sys/bus/mmc/devices | tee -a $L; lsblk -o NAME,SIZE,FSTYPE,LABEL | grep mmc | tee -a $L
b=$(ls /dev/mmcblk? 2>/dev/null | head -1)
[ -n "$b" ] && { s "5 reading 64 MB from $b"; dd if=$b of=/dev/null bs=1M count=64 iflag=direct 2>&1 | tail -1 | tee -a $L; }
journalctl -k --since "@$T" --no-pager -o cat | grep -vE "wlan|memory leak" | tail -40 | tee -a $L; s done
