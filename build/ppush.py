#!/usr/bin/env python3
"""Send a file to the phone over the USB serial login. usage: ppush.py LOCAL REMOTE"""
import os, sys, time, select, termios, tty, base64, hashlib
fd = os.open(os.environ.get('PORT', '/dev/ttyACM0'), os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK); tty.setraw(fd)
d = open(sys.argv[1], 'rb').read(); h = hashlib.sha256(d).hexdigest(); b = base64.b64encode(d)
def rd(t):
    o = b''; e = time.time() + t
    while time.time() < e and select.select([fd], [], [], 0.2)[0]:
        try: o += os.read(fd, 65536)
        except BlockingIOError: pass
    return o
def wr(x):
    v = memoryview(x)
    while v:
        select.select([], [fd], [], 5)
        try: v = v[os.write(fd, v[:16384]):]
        except BlockingIOError: time.sleep(0.002)
# wait until a shell really answers: sending the file early leaves the shell stuck in binary data
o = b''; e = time.time() + 30
while b'READY42' not in o:
    if time.time() > e: sys.exit('no shell on the phone, nothing sent')
    wr(b'\x03\necho READY$((40+2))\n'); o = rd(0.6)
wr(b'\x03\n'); rd(0.5); wr(b'stty -echo\n'); rd(0.5); t = time.time()
wr(f"stty raw -echo; echo RDY; head -c {len(d)} > '{sys.argv[2]}'; stty sane -echo\n".encode())
o = b''; e = time.time() + 5
while b'RDY' not in o and time.time() < e: o += rd(0.3)
wr(d); time.sleep(0.3)
wr(f"echo SUM $(sha256sum '{sys.argv[2]}')\n".encode()); o = b''; e = time.time() + 20
while time.time() < e and b'SUM ' not in o: o += rd(1)
ok = h.encode() in o; print(f"{'OK' if ok else 'BAD ' + repr(o[-300:])} {len(d)} bytes in {time.time() - t:.1f}s"); sys.exit(not ok)
