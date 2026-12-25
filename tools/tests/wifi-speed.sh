#!/bin/bash
# Phone -> computer speed over Wi-Fi, 8 s, no disk and no encryption. usage: POCO_PIN=... wifi-speed.sh
D=$(cd "$(dirname "$0")/../../build" && pwd); IP=${POCO_IP:-192.168.1.38}
"$D/pssh" 'iw dev wlan0 link | grep -E "freq|signal|tx bit"; iw dev wlan0 info | grep channel; timeout 14 python3 -c "
import socket,time
s=socket.create_server((\"\",5999)); s.settimeout(8); c,_=s.accept(); t=time.time(); b=bytes(65536)
while time.time()-t<8: c.sendall(b)
"' & sleep 3; python3 -c "
import socket,time
s=socket.create_connection(('$IP',5999),6); t=time.time(); n=0
while (d:=s.recv(1<<18)): n+=len(d)
print(f'{n*8/1e6/(time.time()-t):.0f} Mbit/s')"; wait
