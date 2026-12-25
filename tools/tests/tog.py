import sys,time,random,glob
P='/sys/devices/system/cpu/cpufreq/'
def rd(p): return open(p).read().strip()
def wr(p,v):
    with open(p,'w') as f: f.write(str(v))
which,secs=sys.argv[1],float(sys.argv[2])
other='policy6' if which=='policy0' else 'policy0'
pin={'policy0':1812000,'policy6':725000}[other]
def lock(p,f):
    a,b=P+p+'/scaling_min_freq',P+p+'/scaling_max_freq'
    if f>int(rd(b)): wr(b,f); wr(a,f)
    else: wr(a,f); wr(b,f)
lock(other,pin); fs=[int(x) for x in rd(P+which+'/scaling_available_frequencies').split()]
if len(sys.argv)>3: fs=[f for f in fs if f<=int(sys.argv[3])]
t0=t1=time.time(); n=0; random.seed(1)
while time.time()-t0<secs:
    f=random.choice(fs); lock(which,f); n+=1
    if time.time()-t1>1:
        t1=time.time(); print(f'{which} {t1-t0:.0f}s changes {n} temp',max(int(rd(z)) for z in glob.glob('/sys/class/thermal/thermal_zone*/temp')),flush=True)
print(which,'DONE',n,'changes')
