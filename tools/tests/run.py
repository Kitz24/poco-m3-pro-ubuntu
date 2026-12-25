import os,sys,time,tty
fd=os.open('/dev/ttyACM0',os.O_RDWR|os.O_NOCTTY); tty.setraw(fd); os.set_blocking(fd,False)
os.write(fd,(sys.argv[1]+'\n').encode()); out=open(sys.argv[2],'wb'); t=time.time(); b=b''
while time.time()-t<float(sys.argv[3]):
    try: d=os.read(fd,65536)
    except BlockingIOError: time.sleep(.02); continue
    except OSError as e: b+=f'\n[{time.time()-t:.1f}s] USB GONE {e}\n'.encode(); break
    if not d: b+=f'\n[{time.time()-t:.1f}s] USB EOF\n'.encode(); break
    b+=d; out.write(d); out.flush()
    if b'WATCH-END\r' in b: break
print(b.decode(errors='replace')[-4500:])
