#!/bin/bash
# Tests /usr/lib/poco/windows (or $WIN) on an invisible desktop :78 with one good and several broken programs. Run on the phone as the user.
W=${WIN:-/usr/lib/poco/windows}; T=$(mktemp -d ~/.cache/wc.XXXX); export DISPLAY=:78 POCO_TEST=1 XDG_CURRENT_DESKTOP=; unset WAYLAND_DISPLAY
Xtigervnc :78 -SecurityTypes None -localhost -rfbport 5978 -geometry 1280x720 >/dev/null 2>&1 & X=$!; sleep 1.5; xfwm4 >/dev/null 2>&1 & M=$!; sleep 1
P="$HOME/.wine/drive_c/Program Files/WinRAR"
python3 - "$P" "$T" <<'Y'
import sys; b=open(sys.argv[1]+"/WinRAR.exe","rb").read(); i=b.lower().find(b"comctl32.dll"); assert i>0
open(sys.argv[2]+"/missing.exe","wb").write(b[:i]+b"mfc999xx.dll"+b[i+12:])
h=bytearray(512); h[:2]=b"MZ"; h[60]=128; h[128:130]=b"NE"; open(sys.argv[2]+"/old.exe","wb").write(h)
open(sys.argv[2]+"/page.exe","w").write("<html>Not found</html>")
Y
for f in "winrar.exe" "$T/missing.exe" "$T/old.exe" "$T/page.exe" "nosuchprogram"; do echo "##### $(basename "$f")"; timeout 45 $W check "$f" 2>&1 | cut -c1-190; [ "$f" = winrar.exe ] && $W stop winrar; done
echo "##### status"; $W status | cut -c1-150; kill $M $X; rm -rf "$T"
