#!/usr/bin/env python3
"""On the phone, as root: how many pictures/s does the VNC viewer ask for and get? usage: vnc-frames.py VIEWER_IP [SECONDS]
A picture = a burst of data to the viewer after a request from it (the stream is encrypted, so sizes and times only)."""
import subprocess,sys
ip=sys.argv[1]; sec=int(sys.argv[2]) if len(sys.argv)>2 else 8
o=subprocess.run(['timeout',str(sec+1),'tcpdump','-ttnlqi','wlan0','-B','8192','-s','80',f'host {ip} and tcp port 5900'],capture_output=True,text=True).stdout
E=[]
for l in o.splitlines():
    f=l.split()
    if len(f)>6 and f[1]=='IP' and f[-1].isdigit() and int(f[-1]): E.append((float(f[0]),f[2].startswith(ip),int(f[-1])))
if not E: sys.exit('no traffic')
T=E[-1][0]-E[0][0]; frames=[]; req=None; wait=[]
for t,up,n in E:
    if up: req=t if req is None else req
    elif not frames or req is not None or t-frames[-1][1]>.012:
        if req is not None: wait.append(t-req)
        frames.append([t,t,n]); req=None
    else: frames[-1][1]=t; frames[-1][2]+=n
big=[f for f in frames if f[2]>1500]; g=sorted(b[0]-a[0] for a,b in zip(big,big[1:])); q=lambda v,p: v[int(len(v)*p)]*1000 if v else 0
up=sum(e[1] for e in E); idle=sorted(b[0]-a[1] for a,b in zip(big,big[1:]))
print(f"{T:.1f} s: messages from viewer {up/T:.1f}/s, pictures sent {len(big)/T:.1f}/s, {sum(f[2] for f in big)*8/T/1e6:.1f} Mbit/s, {sum(f[2] for f in big)/max(1,len(big))/1000:.0f} kB each")
print(f"time between pictures: median {q(g,.5):.0f} ms, 90% {q(g,.9):.0f} ms, worst {g[-1]*1000 if g else 0:.0f} ms; request -> answer median {q(sorted(wait),.5):.0f} ms; quiet between pictures median {q(idle,.5):.0f} ms")
