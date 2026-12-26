#!/bin/bash
# Test /usr/lib/poco/desktop on an invisible second desktop (:77). Copy it to the phone and run it there as the user: bash desktop-hidden.sh
# HOME must be set BEFORE dbus starts: the settings service (xfconfd) gets its environment from dbus. On 2026-12-26 it was set after that,
# the test wrote into the user's real settings, and the bars broke at the next change.
if [ -z "$T77" ]; then
  R=$HOME/.config/xfce4; sum() { find "$R" -type f -exec sha256sum {} + | sort | sha256sum; }; B=$(sum); rm -rf /tmp/dt; mkdir -p -m700 /tmp/dt/run
  env -u DBUS_SESSION_BUS_ADDRESS -u XDG_DATA_HOME -u XDG_CACHE_HOME T77=1 HOME=/tmp/dt XDG_CONFIG_HOME=/tmp/dt/.config XDG_CURRENT_DESKTOP=XFCE XDG_CONFIG_DIRS=/usr/share/poco/xdg:/etc/xdg GDK_BACKEND=x11 XDG_RUNTIME_DIR=/tmp/dt/run LANG=C.UTF-8 dbus-run-session bash "$0"
  [ "$B" = "$(sum)" ] && echo "OK: the real settings were not touched" || echo "ATTENTION: the real settings changed during the test"; exit
fi
cd $HOME
Xtigervnc :77 -SecurityTypes None -localhost -rfbport 5977 -geometry 1280x720 >/dev/null 2>&1 & X=$!
export DISPLAY=:77; sleep 1.5
(xfwm4 & xfce4-panel & xfsettingsd --no-daemon & ) >/dev/null 2>&1; sleep 5
(mousepad & xfce4-terminal --disable-server --title Zwei --geometry 80x20 & ) >/dev/null 2>&1; sleep 4
D() { echo "\$ $*"; /usr/lib/poco/desktop "$@" 2>&1 | grep -vE "^(theme|mouse|wallpaper|changes|autostart|Done. Now)" | cut -c1-200; }
G() { wmctrl -lG | awk '$2!="-1"' | cut -c1-90; }
T() { python3 -c "
import re,sys; s=open('/usr/lib/poco/desktop').read(); exec(s[:s.index('def look(')]); [print('  ', r[1:]) for r in rects()]"; }
D window mousepad left; D window Zwei right; sleep .4; T; D dock top; sleep .6; T; D dock bottom; sleep .6; T; D window mousepad max; sleep .5; D dock top; sleep .6; T
echo "settings service writes to: $(tr '\0' '\n' < /proc/$(pgrep -n -x xfconfd)/environ | grep ^HOME=)"
/usr/lib/poco/panel-button mousepad; N=$(xfconf-query -c xfce4-panel -p /panels/panel-2/plugin-ids | tail -1); xfconf-query -c xfce4-panel -p /plugins/plugin-$N/items -r
bash "${DOCTOR:-/usr/lib/poco/doctor}" desktop | grep -i button; xfconf-query -c xfce4-panel -p /plugins/plugin-$N/items | tail -1; bash "${DOCTOR:-/usr/lib/poco/doctor}" desktop | grep -i button
D look Zwei | tail -4; cp $HOME/.var/app/*/data/screens/*.png /tmp/dt.png
wmctrl -c mousepad; xfce4-panel --quit >/dev/null 2>&1; kill $X
