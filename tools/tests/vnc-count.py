"""Pictures per second the TV desktop really sends, counted with a kernel probe on jpeg-cap.so (hardly any load). Root, on the phone, while a video plays.
usage: vnc-count.py OFFSET   (address of jpeg_start_compress in jpeg-cap.so, from llvm-nm -D; 0x820 in the installed one)"""
import re,time,statistics as S,sys,subprocess
T='/sys/kernel/tracing/'; off=sys.argv[1]; D=8
import os
def w(f,s,m='w'):
    d=os.open(T+f,os.O_WRONLY|(os.O_APPEND if m=='a' else os.O_TRUNC)); os.write(d,s.encode() or b'\n'); os.close(d)
subprocess.run('mountpoint -q /sys/kernel/tracing || mount -t tracefs t /sys/kernel/tracing',shell=True)
def link():
    o=subprocess.run(['ss','-tin','state','established','( sport = :5900 )'],capture_output=True,text=True).stdout; return int(re.search(r'bytes_sent:(\d+)',o)[1])
pid=subprocess.run(['pgrep','-u','krishna','-f','^Xtigervnc :5 '],capture_output=True,text=True).stdout.split()[0]
def cpu(): f=open(f'/proc/{pid}/stat').read().rsplit(')',1)[1].split(); return int(f[11])+int(f[12])
os.path.isdir(T+'events/poco/jp') or w('uprobe_events',f'p:poco/jp /usr/lib/poco/jpeg-cap.so:{off}\n','a')
try:
    w('trace',''); w('events/poco/jp/enable','1')
    for r in range(2):
        w('trace',''); b=link(); c=cpu(); t=time.time(); time.sleep(D); d=time.time()-t; b=link()-b; c=cpu()-c
        s=[float(m[1]) for m in re.finditer(r' (\d+\.\d+): jp:',open(T+'trace').read())]
        g=[[s[0]]]
        for x,y in zip(s,s[1:]):
            if y-x>.007: g.append([])
            g[-1].append(y)
        st=[x[0] for x in g]; q=sorted(1e3*(y-x) for x,y in zip(st,st[1:]))
        print(f'{len(g)/d:.1f} pictures/s, {b/d/len(g)*d/1e3:.0f} kB each, {b*8e-6/d:.1f} Mbit/s, server {c/d:.0f}% of a core; {len(s)/len(g):.0f} parts each; time between two: middle {S.median(q):.0f} ms, slowest tenth {q[int(len(q)*.9)]:.0f}, longest {q[-1]:.0f}',flush=True)
finally:
    w('events/poco/jp/enable','0'); w('uprobe_events','-:poco/jp\n','a')
