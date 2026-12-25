#!/bin/sh
# print state 5x/s; kernel log follows on the same line stream
mkdir -p /wifi
r() { for d in /sys/class/regulator/*; do [ "$(cat $d/name 2>/dev/null)" = "$1" ] && echo $d/microvolts; done; }
cd /wifi; for m in mtk-pmic-wrap mfd-core mt6397 mt6359-regulator; do insmod $m.ko; done
A=$(r vproc2); B=$(r vgpu11); C=$(r vsram_proc2); D=$(r vsram_proc1); P=/sys/devices/system/cpu/cpufreq
dmesg -c > /dev/null; i=0
while [ $i -lt ${1:-200} ]; do i=$((i+1)); read u x < /proc/uptime
echo "$u L $(cat $P/policy0/scaling_cur_freq) B $(cat $P/policy6/scaling_cur_freq) CCI $(cat /sys/class/devfreq/cci/cur_freq 2>/dev/null) V $(cat $A $B $C $D | tr '\n' ' ') T $(cat /sys/class/thermal/thermal_zone*/temp | tr '\n' ' ')"
dmesg -c; sleep 0.2; done; echo WATCH-END
