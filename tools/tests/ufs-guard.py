#!/usr/bin/env python3
"""Restart the phone at the first storage link error. Root, in the background during power or clock experiments."""
import glob,os,subprocess,time
F=glob.glob('/sys/kernel/debug/ufshcd/*/stats')[0]
def n(): return sum(int(l.rsplit(':',1)[1]) for l in open(F) if l.startswith(('PHY Adapter','Data Link','Host Resets')))
a=n()
while True:
    if n()>a:
        open('/dev/kmsg','w').write('<2>ufs-guard: storage link errors, restarting\n'); subprocess.Popen(['systemctl','reboot']); time.sleep(12); open('/proc/sysrq-trigger','w').write('b')
    time.sleep(.25)
