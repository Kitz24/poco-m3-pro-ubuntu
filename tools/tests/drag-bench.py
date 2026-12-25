#!/usr/bin/env python3
"""Same steady finger drag under different speed settings, twice, alternating. Root, on the unlocked phone.
usage: drag-bench.py NAME=governor:littleMin:bigMin ...   (kHz)"""
import sys,time,re,math,os,subprocess as sp
sys.argv,ARGS=[sys.argv[0],'0','none'],sys.argv[1:]
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'us.py')).read() if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)),'us.py')) else open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'ui-stress.py')).read()
exec(src[:src.index("log=lambda")])
C='/sys/devices/system/cpu/cpufreq/policy%d/'; TR='/sys/kernel/tracing/'
def w_(f,v): open(f,'w').write(str(v))
def rd(f): return open(f).read().strip()
old={p:(rd(C%p+'scaling_governor'),rd(C%p+'scaling_min_freq')) for p in (0,6)}
def setp(g,l,b):
    for p,m in ((0,l),(6,b)): w_(C%p+'scaling_governor',g); w_(C%p+'scaling_min_freq',m)
def drag(secs):
    global tid; tid+=1; t0=time.time(); first=True
    while time.time()-t0<secs:
        y=int(1300-650*math.sin((time.time()-t0)*4)); 
        if first: e(3,0x2f,0); e(3,0x39,tid); e(1,0x14a,1)
        e(3,0x35,540); e(3,0x36,y); e(3,0,540); e(3,1,y); e(0,0,0); first=False; time.sleep(1/90)
    e(3,0x39,-1); e(1,0x14a,0); e(0,0,0)
A=app('nautilus','--new-window','/usr/bin'); time.sleep(6)
w_(TR+'tracing_on',0); w_(TR+'set_graph_function','drm_sysfb_plane_helper_atomic_update'); w_(TR+'max_graph_depth',1); w_(TR+'current_tracer','function_graph'); w_(TR+'trace_clock','mono'); 
open(TR+'trace_options','w').write('funcgraph-abstime')
R={}
try:
    for rnd in (0,1):
        for a in (ARGS if rnd==0 else ARGS[::-1]):
            n,c=a.split('='); setp(*c.split(':')); time.sleep(1); drag(.6); w_(TR+'trace',''); w_(TR+'tracing_on',1); drag(3.5); w_(TR+'tracing_on',0)
            L=re.findall(r'^\s*([\d.]+) \|.*?([\d.]+) us',rd(TR+'trace'),re.M); s=[float(x) for x,_ in L]; g=sorted((b-a)*1000 for a,b in zip(s,s[1:])); d=sorted(float(x)/1000 for _,x in L)
            if len(g)<5: print(n,'too few frames',len(g)); continue
            print(f'{n:10s} {len(s)/3.5:5.1f} fps  gap median {g[len(g)//2]:5.1f}  worst 5% {g[int(len(g)*.95)]:5.1f} ms   copy median {d[len(d)//2]:4.1f} worst 5% {d[int(len(d)*.95)]:4.1f} ms',flush=True)
finally:
    w_(TR+'current_tracer','nop'); w_(TR+'set_graph_function',''); w_(TR+'tracing_on',1)
    for p in (0,6): w_(C%p+'scaling_governor',old[p][0]); w_(C%p+'scaling_min_freq',old[p][1])
sp.run(['pkill','-u','krishna','-x','nautilus']); io(0x5502)
