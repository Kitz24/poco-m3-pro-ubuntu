#!/usr/bin/env python3
"""Boot the real Ubuntu image in QEMU through our boot image and log in. usage: test-ubuntu-qemu.py SECS 'commands'"""
import subprocess as sp,tempfile,os,sys,time,select,re,shutil
PW=os.environ['POCO_PASSWORD']; P=os.path.expanduser('~/poco-linux'); T=tempfile.mkdtemp(dir=P+'/build',prefix='qt.')
M=['-M','virt,gic-version=3','-cpu','cortex-a76','-smp','6','-m','3584']
try:
    disk=T+'/d.img'; img=P+'/build/ubuntu.img'; sz=os.path.getsize(img)
    sp.run(['truncate','-s',str(sz+8*2**20+2*2**30),disk],check=True)
    sp.run(['sfdisk','-q',disk],input=f'label: gpt\nstart=2048, size={sz//512+2*2**21}, name=userdata\n'.encode(),check=True)
    sp.run(['dd','if='+img,'of='+disk,'bs=1M','seek=1','conv=notrunc,sparse','status=none'],check=True)
    sp.run(['qemu-system-aarch64','-M',M[1]+',dumpdtb='+T+'/v.dtb',*M[2:],'-display','none'],stderr=sp.DEVNULL)
    B=os.path.expanduser('~/phone-backup-2026-12-25/partitions/boot_a.img')
    sp.run(['python3',P+'/build/make-boot.py','--stock',B,'--image',P+'/out/arch/arm64/boot/Image','--dtb',T+'/v.dtb','--ramdisk',P+'/build/test-initramfs3.gz','--bootargs','console=ttyAMA0 loglevel=4 panic=5','--out',T+'/b.img'],check=True,stdout=sp.DEVNULL)
    sp.run(['unpack_bootimg','--boot_img',T+'/b.img','--out',T+'/u'],check=True,stdout=sp.DEVNULL)
    open(T+'/k','wb').write(sp.run(['gunzip','-c',T+'/u/kernel'],stdout=sp.PIPE,check=True).stdout)
    q=sp.Popen(['qemu-system-aarch64',*M,'-accel','tcg,thread=multi','-nographic','-no-reboot','-kernel',T+'/k','-device',f'loader,file={T}/u/ramdisk,addr=0x51100000,force-raw=on',
      '-drive',f'file={disk},format=raw,if=none,id=d,cache=unsafe','-device','virtio-blk-device,drive=d','-netdev','user,id=n','-device','virtio-net-device,netdev=n'],stdin=sp.PIPE,stdout=sp.PIPE,stderr=sp.STDOUT)
    os.set_blocking(q.stdout.fileno(),False); t0=time.time(); buf=b''; st=0; end=t0+float(sys.argv[1])
    while time.time()<end and q.poll() is None:
        select.select([q.stdout],[],[],.5); d=q.stdout.read()
        if d: buf+=d
        if st==0 and b'login:' in buf[-300:]: print(f'login prompt after {time.time()-t0:.0f} s'); q.stdin.write(b'krishna\n'); q.stdin.flush(); st=1
        elif st==1 and b'assword:' in buf[-60:]: q.stdin.write((PW+'\n').encode()); q.stdin.flush(); st=2; mark=len(buf)
        elif st==2 and re.search(rb'\$ ?(\x1b\[[?\d]*[a-z])*$',buf[mark:][-40:]): q.stdin.write(("sudo -S -p '' bash -c '"+sys.argv[2]+"; echo ALL-DO''NE' <<< '"+PW+"'\n").encode()); q.stdin.flush(); st=3; mark=len(buf)
        elif st==3 and b'ALL-DONE' in buf[mark:]: break
    q.kill(); open(P+'/build/qemu-ubuntu.log','wb').write(buf); s=re.sub(r'\x1b[\[\]][0-9;?]*[a-zA-Z]|\r','',buf.decode(errors='replace'))
    print('state',st,'after',int(time.time()-t0),'s'); print(s[-6500:] if st==3 else s[-3500:])
finally: shutil.rmtree(T)
