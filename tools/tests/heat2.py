import os,time,glob,multiprocessing as mp
P='/sys/devices/system/cpu/cpufreq/'
rd=lambda p:open(p).read().strip()
def wr(p,v): open(p,'w').write(str(v))
def work(n=400000):
    x=0
    for i in range(n): x+=i*i&7
def bench(c):
    os.sched_setaffinity(0,{c}); work(100000); t=time.perf_counter(); work(); return (time.perf_counter()-t)*1000
for p,c,fs in (('policy0',0,(500000,1032000,2000000)),('policy6',6,(725000,1274000,1995000))):
    for f in fs:
        wr(P+p+'/scaling_max_freq',f); time.sleep(.1); wr(P+p+'/scaling_min_freq',rd(P+p+'/cpuinfo_min_freq')); 
        ms=bench(c); print(f'cpu{c} limit {f//1000} MHz: {ms:.0f} ms, speed x time {ms*f/1e6:.0f}',flush=True)
    wr(P+p+'/scaling_max_freq',rd(P+p+'/cpuinfo_max_freq'))
os.sched_setaffinity(0,set(range(8)))
def burn(c,e):
    os.sched_setaffinity(0,{c})
    while time.time()<e: work(50000)
e=time.time()+25; ps=[mp.get_context('fork').Process(target=burn,args=(c,e)) for c in range(8)]; [p.start() for p in ps]
z=sorted(glob.glob('/sys/class/thermal/thermal_zone*'))
while time.time()<e:
    time.sleep(3); T={rd(d+'/type'):int(rd(d+'/temp'))//1000 for d in z}; print('load',int(25-(e-time.time())),'s',rd(P+'policy0/scaling_cur_freq'),rd(P+'policy6/scaling_cur_freq'),T,flush=True)
    if max(T.values())>95: print('TOO HOT'); [p.kill() for p in ps]; break
[p.join() for p in ps]; time.sleep(5); print('5 s later',{rd(d+'/type'):int(rd(d+'/temp'))//1000 for d in z}); print('WATCH-END')
