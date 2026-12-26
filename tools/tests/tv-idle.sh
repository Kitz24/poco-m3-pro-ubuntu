#!/bin/bash
# Is somebody using the TV desktop? Run on the phone before any test that clicks or types there.
P=$(pgrep -u krishna -x xfce4-panel | head -1); mapfile -d "" -t E < /proc/$P/environ
env -i "${E[@]}" python3 -W ignore -c '
import gi,time; gi.require_version("Gdk","3.0"); from gi.repository import Gdk
p=Gdk.Display.get_default().get_default_seat().get_pointer(); s={tuple(p.get_position()[1:]) for _ in range(40) if not time.sleep(.2)}
print("idle" if len(s)==1 else "BUSY",s if len(s)<4 else len(s))'
