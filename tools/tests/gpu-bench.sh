#!/bin/bash
# Run as root on the phone, logged in and unlocked: frames per second and graphics hangs. usage: gpu-bench.sh
u=1000; W=$(ls /run/user/$u | grep -E '^wayland-[0-9]+$' | head -1); n() { dmesg | grep -c "gpu sched timeout"; }; f() { dmesg | grep -ciE "panfrost.*fault"; }
a=$(n); fa=$(f); t=$(date +%s)
sudo -u krishna env XDG_RUNTIME_DIR=/run/user/$u WAYLAND_DISPLAY=$W timeout 55 glmark2-es2-wayland --fullscreen -b build:duration=8 -b texture:duration=8 -b desktop:effect=blur:duration=8 -b shading:shading=phong:duration=8 -b terrain:duration=8 2>&1 | grep -E "FPS|Score|GL_RENDERER|rror" | cut -c1-110
echo "hangs $(( $(n)-a )) faults $(( $(f)-fa )) in $(( $(date +%s)-t )) s; $(cat /sys/class/thermal/thermal_zone*/temp | sort -n | tail -1) mC max"
