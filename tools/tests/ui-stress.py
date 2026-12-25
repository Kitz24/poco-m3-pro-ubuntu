#!/usr/bin/env python3
"""Scroll and switch apps with a virtual finger and count graphics hangs. Root, on the unlocked phone. usage: ui-stress.py [SECONDS]"""
import fcntl,struct,os,sys,time,subprocess as sp,random,glob
U=os.open('/dev/uinput',os.O_WRONLY|os.O_NONBLOCK); io=lambda n,v=0: fcntl.ioctl(U,n,v)
io(0x40045564,1); io(0x40045564,3); io(0x40045565,0x14a); io(0x4004556e,1)
for a in (0,1,0x2f,0x35,0x36,0x39): io(0x40045567,a)
mx=[0]*64; mx[0]=mx[0x35]=1079; mx[1]=mx[0x36]=2399; mx[0x2f]=1; mx[0x39]=65535
os.write(U,struct.pack('80sHHHHi',b'poco-test-touch',3,1,1,1,0)+struct.pack('64i',*mx)+bytes(4*64*3)); io(0x5501); time.sleep(1.5)
def e(t,c,v): os.write(U,struct.pack('llHHi',0,0,t,c,v))
tid=0
def swipe(x0,y0,x1,y1,dur=.18):
    global tid; tid+=1; n=max(2,int(dur*90))
    for i in range(n+1):
        x=int(x0+(x1-x0)*i/n); y=int(y0+(y1-y0)*i/n)
        if i==0: e(3,0x2f,0); e(3,0x39,tid); e(1,0x14a,1)
        e(3,0x35,x); e(3,0x36,y); e(3,0,x); e(3,1,y); e(0,0,0); time.sleep(dur/n)
    e(3,0x39,-1); e(1,0x14a,0); e(0,0,0)
W=[f for f in os.listdir('/run/user/1000') if f.startswith('wayland-') and not f.endswith('.lock')][0]
def app(*c): return sp.Popen(['sudo','-u','krishna','env','XDG_RUNTIME_DIR=/run/user/1000','DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus','WAYLAND_DISPLAY='+W,*c],stdout=sp.DEVNULL,stderr=sp.DEVNULL)
log=lambda: sp.run(['dmesg'],stdout=sp.PIPE).stdout.decode()
c=lambda t:(t.count('gpu sched timeout'),sum('panfrost' in l and 'fault' in l.lower() for l in t.split('\n')))
a=c(log()); T=float(sys.argv[1]) if len(sys.argv)>1 else 45; t0=time.time(); random.seed(1); n=0
A=sys.argv[2].split(',') if len(sys.argv)>2 else ['phosh-mobile-settings','gnome-control-center','nautilus']
P=[app(x) for x in A]; time.sleep(5)
TR='/sys/kernel/tracing/'
def tw(f,v): open(TR+f,'w').write(v)
tr=os.path.exists(TR+'max_graph_depth')
if tr: tw('tracing_on','0'); tw('current_tracer','nop'); tw('set_graph_function','drm_sysfb_plane_helper_atomic_update'); tw('max_graph_depth','1'); tw('current_tracer','function_graph'); tw('buffer_size_kb','2048'); tw('trace',''); tw('tracing_on','1')
while time.time()-t0<T:
    k=n%12; n+=1
    if k<5: swipe(540,1700,540,700,.15)
    elif k<9: swipe(540,800,540,1800,.15)
    elif k==9: swipe(540,5,540,1500,.25)      # top menu down
    elif k==10: swipe(540,1700,540,60,.2)     # and up again
    else: swipe(540,2395,540,1000,.25)        # app overview
    time.sleep(random.choice((.05,.3,.7)))
if tr:
    import re; tw('tracing_on','0'); d=sorted(float(m) for m in re.findall(r'([\d.]+) us',open(TR+'trace').read())); tw('current_tracer','nop'); tw('set_graph_function','')
    if d: print(f'copy to screen: {len(d)} frames, {len(d)/(time.time()-t0):.0f}/s, typical {d[len(d)//2]/1000:.1f} ms, slowest 5% {d[int(len(d)*.95)]/1000:.1f} ms')
for n_ in A: sp.run(['pkill','-u','krishna','-f','^(/usr/bin/)?'+n_])
b=c(log()); print(f'{n} gestures in {time.time()-t0:.0f} s: hangs {b[0]-a[0]}, faults {b[1]-a[1]}, hottest {max(int(open(z).read()) for z in glob.glob("/sys/class/thermal/thermal_zone*/temp"))/1000:.0f} C'); io(0x5502)
