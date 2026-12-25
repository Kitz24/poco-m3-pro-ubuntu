#!/bin/bash
# Build the phone's device tree from the base project's sources. usage: make-dtbs.sh [OUT.dtb]   (default poco4.dtb)
set -euo pipefail
cd "$HOME/poco-linux/build"; OUT=$(realpath -m "${1:-poco4.dtb}"); C=../camellia; T=$(mktemp -d); trap 'rm -rf -- "$T"' EXIT
ovl() { cpp -nostdinc -undef -x assembler-with-cpp -I $C/include "$1" | dtc -q -@ -I dts -O dtb -o "$2"; }
# 1. the base author's tree with buttons, rotation sensor and speaker bus, then our touch/backlight and 4 GB memory layout
dtc -q -I dts -O dtb $C/camellia/camellia-deepin-power4.dts -o $T/theirs.dtb
bash $C/camellia/build_camellia_speaker_dtb.sh $T/theirs.dtb $T/stage1.dtb --keys --rotation >/dev/null
dtc -q -@ -I dts -O dtb -o $T/parts.dtbo camellia-poco-parts.dts; fdtoverlay -i $T/stage1.dtb -o $T/stage2.dtb $T/parts.dtbo
python3 make-dtb.py $T/stage2.dtb - $T/poco.dtb
# 2. our speaker amp, graphics supply, temperature sensors
dtc -q -@ -I dts -O dtb -o $T/amp.dtbo live/ovl/amp.dts; dtc -q -@ -I dts -O dtb -o $T/gpu.dtbo $C/camellia/camellia-gpu-supply.dts; ovl poco-thermal.dts $T/th.dtbo
fdtoverlay -i $T/poco.dtb -o $T/base3.dtb $T/amp.dtbo $T/gpu.dtbo $T/th.dtbo; fdtput -r $T/base3.dtb /soc/i2c@11f00000/amplifier@34
# 3. names and handles the power overlay refers to
R=/soc/pwrap@10026000/pmic/regulators
C26=$(dtc -q -I dtb -O dts $T/base3.dtb | python3 -I -c "
import sys,re
path=[]
for l in sys.stdin:
    m=re.match(r'\s*(?:\w+: )*([\w,.@+-]+|/) \{',l)
    if m: path.append(m[1])
    elif re.match(r'\s*\};',l): path.pop()
    elif 'clock-output-names = \"clk26m\"' in l: print('/'+'/'.join(path[1:]))")
n=0x7000
name() { fdtput -t s $T/base3.dtb /__symbols__ "$1" "$2"; fdtget $T/base3.dtb "$2" phandle >/dev/null 2>&1 || { fdtput -t x $T/base3.dtb "$2" phandle "$(printf %x $n)"; n=$((n+1)); }; }
name poco_clk26m "$C26"; name poco_vproc2 $R/buck_vproc2; name poco_vgpu11 $R/buck_vgpu11; name poco_vsram1 $R/ldo_vsram_proc1; name poco_vsram2 $R/ldo_vsram_proc2
i=0; for c in 0 1 2 3 4 5 100 101; do name poco_cpu$i /cpus/cpu@$c; i=$((i+1)); done
# 4. speed tables, cooling, always-on supplies, clock, power-off, rotation
python3 make-power-dts.py | sed '/delete-node/d' > $T/power.dts; ovl $T/power.dts $T/power.dtbo; fdtoverlay -i $T/base3.dtb -o "$OUT" $T/power.dtbo
for z in little0 little1 big0 big1 gpu0 gpu1 soc wifi; do fdtput -r "$OUT" /thermal-zones/$z-thermal/trips/trip-hot; done
ls -l "$OUT"
