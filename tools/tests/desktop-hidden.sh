#!/bin/bash
# Test /usr/lib/poco/desktop on an invisible second desktop (:77), run on the phone as the user: dbus-run-session bash desktop-hidden.sh
export HOME=/tmp/dt XDG_CURRENT_DESKTOP=XFCE XDG_CONFIG_DIRS=/usr/share/poco/xdg:/etc/xdg GDK_BACKEND=x11 XDG_RUNTIME_DIR=/tmp/dt/run LANG=C.UTF-8; mkdir -p -m700 $HOME/run; cd $HOME
Xtigervnc :77 -SecurityTypes None -localhost -rfbport 5977 -geometry 1280x720 >/dev/null 2>&1 & X=$!
export DISPLAY=:77; sleep 1.5
(xfwm4 & xfce4-panel & xfsettingsd --no-daemon & ) >/dev/null 2>&1; sleep 5
(mousepad & xfce4-terminal --disable-server --title Zwei --geometry 80x20 & ) >/dev/null 2>&1; sleep 4
D() { echo "\$ $*"; /usr/lib/poco/desktop "$@" 2>&1 | grep -vE "^(theme|mouse|wallpaper|changes|autostart|Done. Now)" | cut -c1-200; }
G() { wmctrl -lG | awk '$2!="-1"' | cut -c1-90; }
T() { python3 -c "
import re,sys; s=open('/usr/lib/poco/desktop').read(); exec(s[:s.index('def look(')]); [print('  ', r[1:]) for r in rects()]"; }
D window mousepad left; D window Zwei right; sleep .4; T; D dock top; sleep .6; T; D dock bottom; sleep .6; T; D window mousepad max; sleep .5; D dock top; sleep .6; T
D look Zwei | tail -4; cp $HOME/.var/app/*/data/screens/*.png /tmp/dt.png
wmctrl -c mousepad; xfce4-panel --quit >/dev/null 2>&1; kill $X
