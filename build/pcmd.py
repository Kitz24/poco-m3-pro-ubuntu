#!/usr/bin/env python3
"""Run a shell command on the phone over the USB serial login. usage: pcmd.py 'cmd' [seconds]"""
import os, sys, time, select, termios, tty, uuid
port = os.environ.get('PORT', '/dev/ttyACM0'); lim = float(sys.argv[2]) if len(sys.argv) > 2 else 15
fd = os.open(port, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK); tty.setraw(fd)
def rd(t):
    b = b''; end = time.time() + t
    while time.time() < end:
        if select.select([fd], [], [], 0.1)[0]:
            try: b += os.read(fd, 65536)
            except BlockingIOError: pass
        elif b and t < 1: break
    return b
os.write(fd, b'\x03\n'); rd(0.6)
u = uuid.uuid4().hex[:8]
os.write(fd, b'stty -echo cols 200\n'); rd(0.4)
os.write(fd, (f"echo S{u}; ( {sys.argv[1]}\n) 2>&1; echo E{u}:$?\n").encode())
b = b''; end = time.time() + lim
while time.time() < end and f'E{u}:'.encode() not in b.split(f'S{u}'.encode())[-1]: b += rd(0.3)
t = b.decode(errors='replace').replace('\r', '')
t = t.split(f'S{u}\n', 1)[-1]; out, _, rc = t.partition(f'E{u}:')
print(out.rstrip()); 
if not rc: print('[timeout]')
