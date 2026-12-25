#!/usr/bin/env python3
"""Run a root command on installed Ubuntu over the USB serial login. usage: ucmd.py 'cmd' [seconds]  (password from $POCO_PIN)"""
import os,sys,time,select,tty,re,uuid,base64
pin=os.environ.get('POCO_PIN') or sys.exit('set POCO_PIN to the password'); lim=float(sys.argv[2]) if len(sys.argv)>2 else 20
fd=os.open('/dev/ttyACM0',os.O_RDWR|os.O_NOCTTY|os.O_NONBLOCK); tty.setraw(fd)
def rd(pat,s):
    o=b''; e=time.time()+s
    while time.time()<e:
        if select.select([fd],[],[],.1)[0]:
            try:o+=os.read(fd,65536)
            except BlockingIOError: pass
        if re.search(pat,o): break
    return o
w=lambda s: os.write(fd,s.encode())
w('\n'); o=rd(rb'login: *$|\$ (\x1b[^ ]*)?$',4)
if b'login:' in o[-80:]:
    w('krishna\n'); rd(rb'assword:',8); w(pin+'\n'); o=rd(rb'\$ (\x1b[^ ]*)?$',15)
    if b'incorrect' in o: sys.exit('login refused')
u=uuid.uuid4().hex[:8]; b=base64.b64encode(sys.argv[1].encode()).decode()
w(f" unset HISTFILE; stty -echo; echo {b} | base64 -d > /tmp/.c; echo {pin} | sudo -S -p '' bash /tmp/.c 2>&1; echo E{u[:4]}''{u[4:]}:$?\n")
o=rd(f'E{u}:\\d+'.encode(),lim).decode(errors='replace')
s=re.sub(r'\x1b\][^\x07\x1b]*(\x07|\x1b\\)|\x1b\[[0-9;?]*[a-zA-Z]|\x1bP[^\x1b]*\x1b\\|\r','',o); s=s.split('stty -echo;')[-1]
print(re.sub(r'^.*?\n','',s,count=1) if 'base64 -d' in s[:4000].split('\n')[0] else s); f'E{u}' in o or print('[timeout]')
