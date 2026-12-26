#!/bin/bash
# The bar over the on-screen keyboard: does it show what is typed? Invisible desktop. usage: keyboard-preview.sh DISPLAYNR browser-command|gtk
if [ -z "$TKP" ]; then T=$(mktemp -d ~/.cache/kbp.XXXX); mkdir -m700 $T/run
  env -u DBUS_SESSION_BUS_ADDRESS -u XDG_DATA_HOME -u XDG_CACHE_HOME -u WAYLAND_DISPLAY TKP=1 HOME=$T XDG_CONFIG_HOME=$T/.config XDG_RUNTIME_DIR=$T/run XDG_CURRENT_DESKTOP=XFCE GDK_BACKEND=x11 LANG=C.UTF-8 \
    GVFS_DISABLE_FUSE=1 QT_ACCESSIBILITY=1 GSETTINGS_BACKEND=keyfile dbus-run-session -- bash "$0" "$@" 2>/dev/null; cp $T/p$1.png /run/user/$(id -u)/ 2>/dev/null; rm -rf $T 2>/dev/null; exit; fi
N=$1; cd $HOME; Xtigervnc :$N -SecurityTypes None -localhost -rfbport 59$N -geometry 1280x720 >/dev/null & X=$!; export DISPLAY=:$N; sleep 1.5; xfwm4 & sleep 1
gsettings set org.gnome.desktop.interface toolkit-accessibility true; gsettings set org.onboard.auto-show enabled true; gsettings set org.onboard start-minimized true
python3 -u ${AUTO:-/usr/lib/poco/keyboard-auto} -v > bar.log 2>&1 & K=$!; sleep 6
echo '<title>Test</title><body style="margin:0;font:30px sans-serif"><input style="position:absolute;left:100px;top:100px;width:500px;height:50px"><input type=password style="position:absolute;left:100px;top:200px;width:500px;height:50px">' > p.html
cat > k.py <<'P'
import ctypes as c, sys, time
X=c.CDLL('libX11.so.6'); T=c.CDLL('libXtst.so.6'); X.XOpenDisplay.restype=c.c_void_p; X.XStringToKeysym.restype=c.c_ulong; d=c.c_void_p(X.XOpenDisplay(None))
def key(n): k=X.XKeysymToKeycode(d,c.c_ulong(X.XStringToKeysym(n.encode()))); [(T.XTestFakeKeyEvent(d,k,v,0),X.XFlush(d),time.sleep(.03)) for v in (1,0)]
if sys.argv[1]=='click':
    T.XTestFakeMotionEvent(d,-1,int(sys.argv[2]),int(sys.argv[3]),0); X.XFlush(d); time.sleep(.2); [(T.XTestFakeButtonEvent(d,1,v,0),X.XFlush(d),time.sleep(.05)) for v in (1,0)]
elif sys.argv[1]=='key': key(sys.argv[2])
else: [key({' ':'space'}.get(x,x)) for x in sys.argv[2]]
P
B() { echo "$1: $(grep "^bar:" bar.log | tail -1)"; }
if [ "$2" = gtk ]; then
  python3 -c "
import gi; gi.require_version('Gtk','4.0'); from gi.repository import Gtk
a=Gtk.Application(); a.connect('activate',lambda a:(w:=Gtk.ApplicationWindow(application=a,title='Test',default_width=900,default_height=300),b:=Gtk.Box(orientation=1),b.append(t:=Gtk.TextView(vexpand=True)),b.append(Gtk.Button(label='x',vexpand=True)),w.set_child(b),t.grab_focus(),w.present())); a.run()" & P=$!; Y1=250; Y2=
else $2 --no-first-run --user-data-dir=$HOME/o --window-position=0,0 --window-size=1280,720 "file://$HOME/p.html" & P=$!; Y1="240 220 250"; Y2=335; fi
for _ in $(seq 40); do wmctrl -l | grep -q Test && break; sleep .5; done; sleep 4; wmctrl -r Test -b add,maximized_vert,maximized_horz; sleep 1
for y in $Y1; do python3 k.py click 300 $y; sleep 1.5; grep -q "bar: (" bar.log && break; done; B "field clicked"
[ "$2" = gtk ] && { gdbus call --session --dest org.onboard.Onboard --object-path /org/onboard/Onboard/Keyboard --method org.onboard.Onboard.Keyboard.Show >/dev/null; sleep 1.5; }      # like the keyboard button in the bar
python3 k.py type "hello tv remote"; sleep 1; B "typed"; python3 k.py key Left; python3 k.py key BackSpace; sleep 1; B "one left, one deleted"
python3 -W ignore -c "
import gi; gi.require_version('Gdk','3.0'); from gi.repository import Gdk; w=Gdk.get_default_root_window(); Gdk.pixbuf_get_from_window(w,0,0,1280,720).savev('$HOME/p$N.png','png',[],[])"
python3 k.py key End; python3 k.py type "$(printf 'a long sentence goes on %.0s' 1 2 3 4 5)"; sleep 1.5; B "long text" | cut -c1-60
if [ -n "$Y2" ]; then python3 k.py click 300 $Y2; sleep 1.5; python3 k.py type secret; sleep 1; B "password field"; python3 k.py click 900 200; sleep 2; B "beside the fields"; python3 k.py click 500 ${3:-82}; sleep 1.5; python3 k.py type abc; sleep 1; B "address bar" | cut -c1-100; fi
grep -A3 Traceback bar.log; [ "$2" = gtk ] && { python3 k.py click 600 430; sleep 1.5; B "button above the keyboard clicked"; python3 k.py click 600 100; sleep 1.5; B "field again"; } ; [ "$2" = gtk ] && grep -E "^(focus|keyboard|window|bar)" bar.log | uniq | head -14; kill $P; sleep 2.5; B "app closed"; ps -o rss=,cputimes= -p $K | awk '{print "memory "int($1/1024)" MB, processor "$2" s"}'; kill $K $X
