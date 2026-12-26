#!/bin/bash
# Does a maximized window keep its size when the keyboard comes up? Invisible desktop :77, run on the phone as the user. Picture: /run/user/1000/l.png
if [ -z "$TK" ]; then T=$(mktemp -d ~/.cache/kbl.XXXX); mkdir -m700 $T/run; env -u DBUS_SESSION_BUS_ADDRESS -u WAYLAND_DISPLAY TK=1 HOME=$T XDG_CONFIG_HOME=$T/.config XDG_RUNTIME_DIR=$T/run GDK_BACKEND=x11 GVFS_DISABLE_FUSE=1 GSETTINGS_BACKEND=keyfile nice dbus-run-session -- bash "$0" 2>/dev/null; cp $T/l.png /run/user/1000/; for m in $(awk '$2 ~ /kbl\./ {print $2}' /proc/mounts); do fusermount3 -u $m; done; rm -rf $T; exit; fi
cd $HOME; Xtigervnc :77 -SecurityTypes None -localhost -rfbport 5977 -geometry 1280x720 >/dev/null & X=$!; export DISPLAY=:77; sleep 1.5; xfwm4 & sleep 1; gsettings set org.gnome.desktop.interface toolkit-accessibility true; gsettings get org.onboard.window docking-shrink-workarea
/usr/lib/poco/keyboard-auto & K=$!; sleep 6
python3 -c "
import gi; gi.require_version('Gtk','3.0'); from gi.repository import Gtk
w=Gtk.Window(title='Test'); b=Gtk.Box(orientation=1); q=Gtk.Button(label='top button'); t=Gtk.TextView(); e=Gtk.Entry(); b.pack_start(q,0,0,0); b.pack_start(t,1,1,0); b.pack_end(e,0,0,0); w.add(b); w.maximize(); w.show_all(); q.grab_focus(); e.connect('changed',lambda *_:0); Gtk.main()" & P=$!; sleep 3
G() { echo "$1: $(wmctrl -lG | awk '/Test/{print $5"x"$6" at "$3","$4}') workarea $(xprop -root _NET_WORKAREA | cut -d= -f2 | cut -d, -f1-4)"; }
C() { python3 -c "
import ctypes as c,time,sys
X=c.CDLL('libX11.so.6');T=c.CDLL('libXtst.so.6');X.XOpenDisplay.restype=c.c_void_p;d=c.c_void_p(X.XOpenDisplay(None))
T.XTestFakeMotionEvent(d,-1,$1,$2,0);X.XFlush(d);time.sleep(.2)
for v in (1,0):T.XTestFakeButtonEvent(d,1,v,0);X.XFlush(d);time.sleep(.05)
X.XStringToKeysym.restype=c.c_ulong
for n in '$3':
  k=X.XKeysymToKeycode(d,c.c_ulong(X.XStringToKeysym(n.encode())))
  for v in (1,0):T.XTestFakeKeyEvent(d,k,v,0);X.XFlush(d);time.sleep(.03)"; }
G "keyboard hidden"; C 600 705 hello; sleep 2; G "typing in the field at the very bottom"
python3 -W ignore -c "
import gi; gi.require_version('Gdk','3.0'); from gi.repository import Gdk; Gdk.pixbuf_get_from_window(Gdk.get_default_root_window(),0,0,1280,720).savev('$HOME/l.png','png',[],[])"
C 600 40; sleep 2; G "after clicking the button at the top"; kill $P $K $X
