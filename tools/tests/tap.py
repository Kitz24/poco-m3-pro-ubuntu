# tap at screen pixels (portrait) through a virtual touchscreen: tap.py x y [x y ...]
import fcntl,struct,os,sys,time
U=os.open('/dev/uinput',os.O_WRONLY|os.O_NONBLOCK); io=lambda n,v=0: fcntl.ioctl(U,n,v)
EV,KEY,ABS=0x40045564,0x40045565,0x40045567; io(EV,1); io(EV,3); io(KEY,0x14a); io(0x4004556e,1)
for a in (0,1,0x2f,0x35,0x36,0x39): io(ABS,a)
mx=[0]*64; mx[0]=mx[0x35]=1079; mx[1]=mx[0x36]=2399; mx[0x2f]=1; mx[0x39]=65535
os.write(U,struct.pack('80sHHHHi',b'poco-test-touch',3,1,1,1,0)+struct.pack('64i',*mx)+bytes(4*64*3)); io(0x5501); time.sleep(1.5)
e=lambda t,c,v: os.write(U,struct.pack('llHHi',0,0,t,c,v))
p=list(map(int,sys.argv[1:]))
for i in range(0,len(p),2):
    x,y=p[i:i+2]
    for c,v in ((0x2f,0),(0x39,i+1),(0x35,x),(0x36,y)): e(3,c,v)
    e(1,0x14a,1); e(3,0,x); e(3,1,y); e(0,0,0); time.sleep(.08); e(3,0x39,-1); e(1,0x14a,0); e(0,0,0); time.sleep(.6)
time.sleep(.5); io(0x5502)
