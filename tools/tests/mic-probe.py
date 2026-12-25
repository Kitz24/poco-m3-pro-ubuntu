#!/usr/bin/env python3
"""On the phone, as root (the built-in speaker must be the default output): which microphone input hears the phone's own speaker? Plays a 1 kHz tone, records every input 1.6 s
in memory only, prints loudness and how much of it is the tone. Mixer settings are put back at the end."""
import array,math,os,subprocess,sys,tempfile,time,wave
A=lambda n,v: subprocess.run(['amixer','-q','-c0','cset',f"name='{n}'",str(v)],capture_output=True).returncode==0
USER=['sudo','-u','krishna','env','XDG_RUNTIME_DIR=/run/user/1000']
def tone(path,f=1000,sec=1.9,vol=.25):
    w=wave.open(path,'wb'); w.setparams((1,2,48000,0,'NONE','')); w.writeframes(array.array('h',[int(vol*32767*math.sin(2*math.pi*f*i/48000)) for i in range(int(48000*sec))]).tobytes()); w.close(); os.chmod(path,0o644)
def level(x): m=sum(x)/len(x); return math.sqrt(sum((v-m)**2 for v in x)/len(x)),m
def goertzel(x,f,r=48000):
    k=2*math.cos(2*math.pi*f/r); a=b=0.
    for v in x: a,b=v+k*a-b,a
    return math.sqrt(max(0,a*a+b*b-k*a*b))*math.sqrt(2)/len(x)
def rec(sec=1.6):
    p=subprocess.run(['timeout','6','arecord','-q','-D','hw:0,3','-f','S16_LE','-r','48000','-c','2','-t','raw','-d','1'],capture_output=True)
    if p.returncode or not p.stdout: return None,p.stderr.decode().strip()[:160]
    d=array.array('h'); d.frombytes(p.stdout[:len(p.stdout)//4*4]); return (d[0::2][-36000:],d[1::2][-36000:]),''
base=[('UL1_CH1 ADDA_UL_CH1',1),('UL1_CH2 ADDA_UL_CH2',1),('ADC_L_Mux','Left Preamplifier'),('ADC_R_Mux','Right Preamplifier'),('MISO0_MUX','UL1_CH1'),('MISO1_MUX','UL1_CH2'),('PGA1 Volume',3),('PGA2 Volume',3)]
state=tempfile.mktemp(); subprocess.run(['alsactl','-f',state,'store','0'])
t='/tmp/tone.wav'; tone(t)
try:
    for n,v in base:
        if not A(n,v): print('cannot set',n)
    M='/sys/module/snd_soc_mt6359/parameters/mic_type'
    kinds=[int(v) for v in sys.argv[1:]] or [None]
    for k in kinds:
        if k is not None: open(M,'w').write(f'{k},{k},{k}')
        for l,r in (('AIN0','AIN2'),('AIN1','AIN3')):
            A('PGA_L_Mux',l); A('PGA_R_Mux',r); res=[]
            for snd in (False,True):
                p=subprocess.Popen(USER+['timeout','6','pw-play',t]) if snd else None
                if snd: time.sleep(.4)
                c,err=rec()
                if p: p.wait()
                if c is None: print(k,l,r,'recording failed:',err); break
                res.append([(level(x),goertzel(x,1000)) for x in c])
            if len(res)==2:
                for i,n in enumerate((l,r)):
                    (q,m),g=res[0][i]; (q2,m2),g2=res[1][i]
                    print(f"mode {k} {n}: quiet {q:7.1f} | with tone {q2:7.1f} | 1 kHz part {g:6.1f} -> {g2:7.1f} | offset {m:7.1f}{'   <-- hears it' if g2>5*max(g,1) else ''}",flush=True)
finally:
    subprocess.run(['alsactl','-f',state,'restore','0'],capture_output=True); os.unlink(state); os.unlink(t)
