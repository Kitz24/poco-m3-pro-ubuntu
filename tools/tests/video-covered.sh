#!/bin/bash
# Does video-check see a video behind the chat and the terminal, and are the windows back afterwards? Does show wait? Invisible desktop (:79), run on the phone as the user, beside video-check and show.
if [ -z "$T79" ]; then
  export V=$(cd "$(dirname "$0")" && pwd) RT=/run/user/$(id -u); rm -rf /tmp/vc; mkdir -p -m700 /tmp/vc/run
  env -u DBUS_SESSION_BUS_ADDRESS T79=1 HOME=/tmp/vc XDG_CONFIG_HOME=/tmp/vc/.config XDG_CACHE_HOME=/tmp/vc/.cache XDG_RUNTIME_DIR=/tmp/vc/run dbus-run-session bash "$V/$(basename "$0")" 2>/dev/null; rm -rf /tmp/vc; exit
fi
Xtigervnc :79 -SecurityTypes None -localhost -rfbport 5979 -geometry 1280x720 >/dev/null 2>&1 & X=$!; export DISPLAY=:79 GDK_BACKEND=x11; sleep 1.2; xfwm4 & sleep 1
win() { python3 -W ignore - "$@" <<'P' &
import sys, gi; gi.require_version('Gtk','3.0'); from gi.repository import Gtk, GLib, Gdk
import os, time; AD = float(os.environ.get('AD', 0)); T0 = time.time(); name, x, y, w, h, fps = sys.argv[1], *map(int, sys.argv[2:]); GLib.set_prgname(name); Gdk.set_program_class(name)
a = Gtk.Window(title=name); d = Gtk.DrawingArea(); a.add(d); a.set_default_size(w, h); a.move(x, y); n = [0]
def draw(_, c):
    n[0] += 1; c.set_source_rgb(n[0]%7/7, n[0]%11/11, n[0]%5/5); c.paint()
    if AD and time.time()-T0 < AD: c.set_source_rgb(1, .8, 0); c.rectangle(60, 650, 300, 3); c.fill()
d.connect('draw', draw); fps and GLib.timeout_add(1000//fps, lambda: d.queue_draw() or True); a.show_all(); Gtk.main()
P
sleep .8; }
order() { for i in $(xprop -root _NET_CLIENT_LIST_STACKING | grep -o '0x[0-9a-f]*'); do xprop -id $i WM_CLASS | cut -d'"' -f4; done | paste -sd' '; }
[ "$PART" = show ] || {
echo "=== no browser"; python3 -W ignore "$V/video-check" | sed -n 2p
touch $XDG_RUNTIME_DIR/poco-play -d '18 seconds ago'; AD=${AD:-16} win Opera 0 0 1280 700 25; win Newelle 0 0 640 700 0; win Term 640 0 640 700 0
echo "=== covered video"; B=$(order); python3 -W ignore "$V/video-check"; echo "before: $B"; echo "after:  $(order)"
}
cat > /tmp/vc/s.sh <<'S'
t() { S=$SECONDS; bash "$V/show" "$@" | tail -2 | paste -sd' '; echo "   took $((SECONDS-S)) s"; }
echo "=== two at the same time: the second waits"; bash "$V/show" 'sleep 5; echo first done' >/tmp/vc/1 & sleep 1.5; t 'echo second done'; tail -2 /tmp/vc/1 | paste -sd' '
echo "=== the first one gave up waiting, its command still runs"; timeout 1.5 bash "$V/show" 'sleep 6; echo third done' >/dev/null; t --last; timeout 1 bash "$V/show" 'sleep 4; echo x' >/dev/null; t 'echo fourth done'
S
[ "$PART" = video ] || bash /tmp/vc/s.sh; kill $X
