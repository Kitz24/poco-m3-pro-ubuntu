#!/usr/bin/env python3
"""On the phone: check that a second viewer on port 5900 replaces the first. Reads the stored password, prints no secrets."""
import os,socket,ssl,struct,subprocess,sys,time
def des(key,data,dec=False):
    return subprocess.run(['openssl','enc','-des-ecb','-provider','legacy','-provider','default','-K',key.hex(),'-nopad']+(['-d'] if dec else []),input=data,capture_output=True,check=True).stdout
rev=lambda b: bytes(int(f'{x:08b}'[::-1],2) for x in b)
pw=des(bytes.fromhex('e84ad660c4721ae0'),open(os.path.expanduser('~/.config/wayvnc/passwd'),'rb').read()[:8],True)
def rx(s,n):
    b=b''
    while len(b)<n:
        d=s.recv(n-len(b))
        if not d: raise EOFError
        b+=d
    return b
def login():
    s=socket.create_connection(('127.0.0.1',5900),8); s.settimeout(8)
    s.sendall(rx(s,12)); assert 19 in rx(s,rx(s,1)[0]); s.sendall(b'\x13'); rx(s,2); s.sendall(b'\0\2'); rx(s,1)
    rx(s,4*rx(s,1)[0]); s.sendall(struct.pack('>I',258)); assert rx(s,1)==b'\1'
    c=ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT); c.check_hostname=False; c.verify_mode=ssl.CERT_NONE; c.maximum_version=ssl.TLSVersion.TLSv1_2; c.set_ciphers('aNULL:@SECLEVEL=0'); s=c.wrap_socket(s)
    s.sendall(des(rev(pw),rx(s,16))); assert rx(s,4)==b'\0\0\0\0','password refused'
    s.sendall(b'\1'); rx(s,20); rx(s,struct.unpack('>I',rx(s,4))[0]); return s      # 1 = "share with the others", as TV apps ask
def alive(s):
    s.settimeout(1.5); end=time.time()+4      # read leftovers too: a closed connection ends with b'' or an error
    try:
        s.sendall(struct.pack('>BBHHHH',3,0,0,0,8,8))
        while time.time()<end:
            if not s.recv(65536): return False
        return True
    except (socket.timeout,TimeoutError): return True
    except OSError: return False
if '192.168' in subprocess.run(['ss','-tnH','state','established','sport = :5900'],capture_output=True,text=True).stdout: sys.exit('a viewer is connected, not testing')
a=login(); x=alive(a); b=login(); time.sleep(1); r=(x,alive(a),alive(b)); print('first alone:',r[0],'| first after the second came:',r[1],'| second:',r[2]); print('OK' if r==(True,False,True) else 'FAILED')
