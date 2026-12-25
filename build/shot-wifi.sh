#!/bin/bash
# Screenshot of the phone over Wi-Fi. usage: POCO_PIN=... shot-wifi.sh OUT.png
set -e; D=$(dirname "$0")
"$D/pssh" 'u=$(loginctl list-sessions --no-legend | awk "\$4==\"seat0\"{print \$2; exit}"); n=$(id -nu $u); rm -f /tmp/s.png; sudo -u $n env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus gdbus call --session --dest org.gnome.Shell.Screenshot --object-path /org/gnome/Shell/Screenshot --method org.gnome.Shell.Screenshot.Screenshot false false /tmp/s.png >/dev/null; sleep .5; echo B64; base64 -w0 /tmp/s.png' | sed -n '/^B64$/,$p' | sed 1d | base64 -d > "$1"; file "$1"
