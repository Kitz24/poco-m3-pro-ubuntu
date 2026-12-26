#!/bin/bash
# remote-scroll on an invisible desktop :74, as the user; start remote-scroll-pad.py as root about 5 s later
T=$(mktemp -d ~/.cache/rs.XXXX); cd $T; Xtigervnc :74 -SecurityTypes None -localhost -rfbport 5974 -geometry 1280x720 >/dev/null 2>&1 & X=$!; export DISPLAY=:74 GDK_BACKEND=x11; unset WAYLAND_DISPLAY; sleep 1.5
python3 - 2>/dev/null <<'P' & G=$!
import gi,time; gi.require_version('Gtk','3.0'); from gi.repository import Gtk
w=Gtk.Window(type=Gtk.WindowType.POPUP); w.resize(1280,720); s=Gtk.ScrolledWindow(); t=Gtk.TextView(); t.get_buffer().set_text('line\n'*2000); s.add(t); w.add(s); w.show_all()
o=[0]; f=lambda a:(print(f'{time.time()%100:.1f} position {a.get_value():.0f}',flush=True) if time.time()-o[0]>.4 else 0, o.__setitem__(0,time.time()) if time.time()-o[0]>.4 else 0); s.get_vadjustment().connect('value-changed',f); Gtk.main()
P
python3 ${SCROLL:-/usr/lib/poco/remote-scroll} -v & R=$!; sleep ${1:-22}; ps -o cputimes=,rss= -p $R | awk '{print "processor "$1" s, memory "int($2/1024)" MB"}'; kill $R $G $X; rm -r $T
