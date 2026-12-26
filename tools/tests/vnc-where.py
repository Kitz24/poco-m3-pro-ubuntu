#!/usr/bin/python3
"""Where does the time of each picture go: phone, Wi-Fi or TV app? Run as root on the phone while a video is visible. usage: vnc-where.py VIEWER_IP [SECONDS]
The stream is encrypted, so only times and sizes: a picture = data to the viewer between two messages from it; the viewer asks again when it is done."""
import re, statistics as S, subprocess, sys
ip = sys.argv[1]; T = int(sys.argv[2]) if len(sys.argv) > 2 else 8; ev = []
p = subprocess.run(['timeout', str(T), 'tcpdump', '-tt', '-n', '-S', '-l', '-i', 'wlan0', '-B', '16384', '-s', '100', f'host {ip} and tcp port 5900'], capture_output=True, text=True)
for l in p.stdout.splitlines():
    m = re.match(r'([\d.]+) IP (\S+) > ', l)
    if not m: continue
    q = re.search(r'seq (\d+):(\d+)', l); a = re.search(r' ack (\d+)', l)
    ev.append((float(m[1]), not m[2].startswith(ip+'.'), int(q[2]) if q else None, int(q[2])-int(q[1]) if q else 0, int(a[1]) if a else None))
R = []; i = 0; ask = [k for k, e in enumerate(ev) if not e[1] and e[3]]
for i, j in zip(ask, ask[1:]):
    o = [e for e in ev[i:j] if e[1] and e[3]]; size = sum(e[3] for e in o)
    if size < 15000: continue
    k = next((e[0] for e in ev[i:] if not e[1] and e[4] and 0 <= e[4]-o[-1][2] < 1 << 30), None)
    if k: R.append((1e3*(o[0][0]-ev[i][0]), 1e3*(k-o[0][0]), 1e3*(ev[j][0]-k), 1e3*(ev[j][0]-ev[i][0]), size/1e3))
print(f'{len(ev)} packets, {len(ask)/T:.0f} messages/s from the TV, {len(R)/T:.1f} big pictures/s')
if R:
    for n, c in zip(('phone: until it starts sending (ms)', 'Wi-Fi: until the TV has all of it (ms)', 'TV app: until it asks again (ms)', 'whole round (ms)', 'size (kB)'), zip(*R)): q = sorted(c); print(f'  {n:<40} middle {S.median(c):6.1f}  average {S.mean(c):6.1f}  slowest tenth {q[int(len(q)*.9)]:6.1f}')
