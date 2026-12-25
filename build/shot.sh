#!/bin/bash
# Screenshot of the phone to OUT.png over USB. usage: shot.sh OUT.png
R=$(python3 $HOME/poco-linux/build/ucmd.py 'rm -f /tmp/s.png; u=$(loginctl list-sessions --no-legend | awk "\$4==\"seat0\"{print \$2; exit}"); n=$(id -nu $u); chmod 1777 /tmp; sudo -u $n env XDG_RUNTIME_DIR=/run/user/$u DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$u/bus gdbus call --session --dest org.gnome.Shell.Screenshot --object-path /org/gnome/Shell/Screenshot --method org.gnome.Shell.Screenshot.Screenshot false false /tmp/s.png; sleep 1; ls -l /tmp/s.png; echo B64BEGIN; base64 -w 0 /tmp/s.png; echo; echo B64END' 40)
echo "$R" | sed '/^B64BEGIN/,/^B64END/d' | cut -c1-300
echo "$R" | sed -n '/^B64BEGIN/,/^B64END/p' | sed '1d;$d' | tr -d '\n ' | base64 -d > "$1"; file "$1"
