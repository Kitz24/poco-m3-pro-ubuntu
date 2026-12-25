#!/usr/bin/env python3
"""Log in to the phone's VNC server like a viewer and save one picture. usage: VNC_USER=.. VNC_PASS=.. vnc-check.py HOST OUT.png"""
import socket,ssl,struct,os,sys,zlib,time
def session(host,user,pw,shot=None):
    s=socket.create_connection((host,5900),8); s.settimeout(15)
    def rx(n):
        b=b''
        while len(b)<n:
            d=s.recv(n-len(b))
            if not d: raise EOFError('server closed')
            b+=d
        return b
    v=rx(12); s.sendall(v); types=list(rx(rx(1)[0]))
    if 19 not in types: return f'no VeNCrypt, offers {types}'
    s.sendall(b'\x13'); rx(2); s.sendall(b'\0\2'); assert rx(1)==b'\0'
    sub=struct.unpack(f'>{(n:=rx(1)[0])}I',rx(4*n)); s.sendall(struct.pack('>I',262)); assert rx(1)==b'\1','subtype refused'
    c=ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT); c.check_hostname=False; c.verify_mode=ssl.CERT_NONE; s=c.wrap_socket(s)
    s.sendall(struct.pack('>II',len(user),len(pw))+user.encode()+pw.encode())
    if struct.unpack('>I',rx(4))[0]: return f'REFUSED (offers {types}, encrypted {sub})'
    s.sendall(b'\1'); w,h=struct.unpack('>HH',rx(4)); rx(16); name=rx(struct.unpack('>I',rx(4))[0]).decode()
    if shot:
        s.sendall(struct.pack('>B3xBBBBHHHBBB3x',0,32,24,0,1,255,255,255,0,8,16)+struct.pack('>BxHi',2,1,0)+struct.pack('>BBHHHH',3,0,0,0,w,h))
        img=bytearray(w*h*4); rects=0; t=time.time()
        # the first answer can be a grey placeholder: keep asking until the second one
        while rects<2 and time.time()-t<40:
            try: k=rx(1)[0]
            except TimeoutError: break
            if k==2: continue
            if k==3: rx(3); rx(struct.unpack('>I',rx(4))[0]); continue
            assert k==0,k; rx(1)
            for _ in range(struct.unpack('>H',rx(2))[0]):
                x,y,rw,rh,e=struct.unpack('>HHHHi',rx(12)); assert e==0,e; d=rx(rw*rh*4); rects+=1
                for r in range(rh): img[((y+r)*w+x)*4:((y+r)*w+x+rw)*4]=d[r*rw*4:(r+1)*rw*4]
            s.sendall(struct.pack('>BBHHHH',3,1,0,0,w,h)); s.settimeout(4)
        print('pieces received:',rects)
        raw=b''.join(b'\0'+bytes(b for i in range(w) for b in img[(y*w+i)*4:(y*w+i)*4+3]) for y in range(h))
        ch=lambda t,d: struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
        open(shot,'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))+ch(b'IDAT',zlib.compress(raw))+ch(b'IEND',b''))
    return f'OK {w}x{h} "{name}" (offers {types}, encrypted {sub})'
if __name__=='__main__':
    H=sys.argv[1]; U,P=os.environ['VNC_USER'],os.environ['VNC_PASS']
    print('wrong password:',session(H,U,P+'x')); print('right password:',session(H,U,P,sys.argv[2]))
