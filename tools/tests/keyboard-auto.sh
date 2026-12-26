#!/bin/bash
# Does the on-screen keyboard come up by itself in text fields? Invisible desktop :76 with its own settings. Run on the phone as the user.
# usage: keyboard-auto.sh [extra opera options]
if [ -z "$T76" ]; then T=$(mktemp -d ~/.cache/kbd.XXXX); mkdir -m700 $T/run
  env -u DBUS_SESSION_BUS_ADDRESS -u XDG_DATA_HOME -u XDG_CACHE_HOME -u WAYLAND_DISPLAY T76=1 HOME=$T XDG_CONFIG_HOME=$T/.config XDG_RUNTIME_DIR=$T/run XDG_CURRENT_DESKTOP=XFCE GDK_BACKEND=x11 LANG=C.UTF-8 \
    QT_ACCESSIBILITY=1 GSETTINGS_BACKEND=keyfile dbus-run-session -- bash "$0" "$@" 2>/dev/null; cp $T/*.png /run/user/$(id -u)/ 2>/dev/null; rm -rf $T; exit; fi
cd $HOME; exec 2>/dev/null; Xtigervnc :76 -SecurityTypes None -localhost -rfbport 5976 -geometry 1280x720 >/dev/null & X=$!; export DISPLAY=:76; sleep 1.5; xfwm4 & sleep 1
gsettings set org.gnome.desktop.interface toolkit-accessibility true; gsettings set org.onboard.auto-show enabled true; gsettings set org.onboard start-minimized true
${AUTO:-/usr/lib/poco/keyboard-auto} & sleep 6
cat > p.html <<'H'
<title>Test</title><body style="margin:0;font:30px sans-serif"><p style="height:60px">plain text, no field</p><input style="position:absolute;left:100px;top:200px;width:500px;height:50px"></body>
H
cat > c.py <<'P'
import ctypes as c, sys, time
X=c.CDLL('libX11.so.6'); T=c.CDLL('libXtst.so.6'); X.XOpenDisplay.restype=c.c_void_p; d=c.c_void_p(X.XOpenDisplay(None))
T.XTestFakeMotionEvent(d,-1,int(sys.argv[1]),int(sys.argv[2]),0); X.XFlush(d); time.sleep(.2)
for v in (1,0): T.XTestFakeButtonEvent(d,1,v,0); X.XFlush(d); time.sleep(.05)
X.XCloseDisplay(d)
P
vis() { gdbus call --session --dest org.onboard.Onboard --object-path /org/onboard/Onboard/Keyboard --method org.freedesktop.DBus.Properties.Get org.onboard.Onboard.Keyboard Visible | grep -oE "true|false"; }
echo "at the start: keyboard visible = $(vis)"
W() { for _ in $(seq 40); do wmctrl -l | grep -q "$1" && break; sleep .5; done; sleep ${2:-2}; }
if [ -z "$SHORT" ]; then
${BROWSER_CMD:-opera} --no-first-run --user-data-dir=$HOME/o --window-position=0,0 --window-size=1280,720 "$@" "file://$HOME/p.html" & O=$!; W "Test - ${BROWSER_NAME:-Opera}" 5
python3 c.py 900 420; sleep 1.5; echo "Opera, click beside the field: $(vis)"
for y in 330 360 390 300; do python3 c.py 300 $y; sleep 1.5; [ "$(vis)" = true ] && break; done; echo "Opera, click into the field (y=$y): $(vis)"
import -window root o.png 2>/dev/null || python3 -W ignore -c "
import gi; gi.require_version('Gdk','3.0'); from gi.repository import Gdk; w=Gdk.get_default_root_window(); Gdk.pixbuf_get_from_window(w,0,0,1280,720).savev('$HOME/o.png','png',[],[])"
python3 c.py 900 200; sleep 2; echo "Opera, click beside it again: $(vis)"; python3 c.py 500 64; sleep 1.5; echo "Opera, address bar: $(vis)"; python3 c.py 900 200; sleep 2; echo "Opera, page again: $(vis)"; kill $O; sleep 1.5
fi
cat > g.py <<'P'
import gi, sys; gi.require_version('Gtk','4.0'); from gi.repository import Gtk, GLib
a=Gtk.Application()
def f(a):
    w=Gtk.ApplicationWindow(application=a,title='Vier',default_width=800,default_height=300); b=Gtk.Box(orientation=1); q=Gtk.Button(label='button',vexpand=True); t=Gtk.TextView(vexpand=True); b.append(q); b.append(t); w.set_child(b); w.present(); q.grab_focus()
    q.connect('clicked',lambda *_:print('   (button got the click)',flush=True))
a.connect('activate',f); a.run()
P
python3 g.py & G=$!; W Vier 2; echo "GTK4 app (like the AI chat), button focused: $(vis)"
P() { eval $(wmctrl -lG | awk '/Vier/{print "x="$3" y="$4" w="$5" h="$6}'); python3 c.py $((x+w/2)) $((y+h*$1/100)); sleep ${2:-1.8}; }
P 85; echo "GTK4 app, click into the text: $(vis)"; P 45; echo "GTK4 app, click the button: $(vis)"; P 85 3; echo "text again: $(vis)"; kill $G; sleep 3; echo "app closed: $(vis)"
xfce4-terminal --disable-server >/dev/null & Y=$!; sleep 4; echo "terminal open: $(vis)"; kill $Y; sleep 3; echo "terminal closed: $(vis)"
ps -o rss=,args= -C python3 -C onboard | grep "bin/onboard" | awk '{print "keyboard memory: "int($1/1024)" MB"}' | head -1; kill $X
