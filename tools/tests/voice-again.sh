#!/bin/bash
# "Say it again" in Voice Mode, on an invisible desktop (:78) with a fake microphone. Run on the phone as the user, beside voice-again.py and poco_voice.py.
# HOME is set before dbus starts, so nothing reaches the real settings (see desktop-hidden.sh).
if [ -z "$T78" ]; then
  cd "$(dirname "$0")"; R=$HOME/.var/app/io.github.qwersyk.Newelle/config; sum() { find "$R/extensions" "$HOME/.config/xfce4" -type f -exec sha256sum {} + | sort | sha256sum; }; B=$(sum)
  rm -rf /tmp/vt; C=/tmp/vt/.var/app/io.github.qwersyk.Newelle/config; mkdir -p -m700 /tmp/vt/run $C/extensions; cp poco_voice.py $C/extensions/; cp voice-again.py /tmp/vt/
  env -u DBUS_SESSION_BUS_ADDRESS T78=1 HOME=/tmp/vt XDG_CONFIG_HOME=/tmp/vt/.config XDG_DATA_HOME=/tmp/vt/.local/share XDG_RUNTIME_DIR=/tmp/vt/run dbus-run-session bash "$PWD/$(basename "$0")" "$1" 2>/tmp/vt.err
  [ "$B" = "$(sum)" ] && echo "OK: the real settings were not touched" || echo "ATTENTION: real settings changed"; rm -rf /tmp/vt; exit
fi
Xtigervnc :78 -SecurityTypes None -localhost -rfbport 5978 -geometry 1280x720 >/dev/null 2>&1 & X=$!; export DISPLAY=:78; sleep 1.5; xfwm4 >/dev/null 2>&1 & sleep 1
run() { flatpak run --nosocket=wayland --nosocket=fallback-x11 --socket=x11 --nosocket=pulseaudio --env=GDK_BACKEND=x11 --env=WITH=$1 --env=SECS=$2 --command=python3 io.github.qwersyk.Newelle - < /tmp/vt/voice-again.py; }
click() { python3 - <<'P'
import ctypes as C, time
X=C.CDLL('libX11.so.6'); T=C.CDLL('libXtst.so.6'); X.XOpenDisplay.restype=C.c_void_p; d=C.c_void_p(X.XOpenDisplay(None))
T.XTestFakeMotionEvent(d,-1,640,665,0); X.XFlush(d); time.sleep(.2); T.XTestFakeButtonEvent(d,1,1,0); X.XFlush(d); time.sleep(.05); T.XTestFakeButtonEvent(d,1,0,0); X.XFlush(d); time.sleep(.2); print('       [CLICK on the bubble]', flush=True)
P
}
shot() { python3 -W ignore -c "import gi; gi.require_version('Gdk','3.0'); from gi.repository import Gdk; Gdk.pixbuf_get_from_window(Gdk.get_default_root_window(),320,420,640,300).savev('$1','png',[],[])"; }
[ "$1" = after ] || { echo "=== Newelle as it is"; run 0 7; }
echo "=== with the add-on"; run 1 31 > >(tee /tmp/vt/log) & P=$!
hint() { for _ in $(seq 150); do [ "$(grep -c 'Click to talk again' /tmp/vt/log 2>/dev/null)" -ge $1 ] && break; kill -0 $P 2>/dev/null || return; sleep .2; done; sleep .3; }
hint 1; shot /tmp/voice-again.png; click; hint 2; click; wait $P; kill $X
