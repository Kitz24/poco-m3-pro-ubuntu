#!/usr/bin/env python3
"""Look for this phone's private values in the files git would publish. Needs the private originals in stock/ to compare with.
usage: check-private.py [FILE...]   (default: all tracked and staged files). POCO_PASSWORD, if set, is searched for too."""
import os, re, subprocess, sys, gzip, mmap
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(R)
pat = {}
def add(k, *v): pat.setdefault(k, set()).update(x for x in v if x and len(x) >= 5)
def rd(p):
    try: return open(p, 'rb').read()
    except OSError: print('note: no', p, '- not checked against it'); return b''
bt, wf, dts = rd('stock/nvdata/BT_Addr')[:6], rd('stock/nvdata/WIFI'), rd('stock/live.dts')
for m in (bt, bt[::-1], wf[4:10]):
    if len(set(m)) > 2: add('radio address', m, m.hex().encode(), m.hex(':').encode(), m.hex(':').upper().encode())
if len(set(wf[256:320])) > 8: add('radio data', wf[256:320])
for k, r in (('serial', rb'serialno = "(\w+)"'), ('chip id', rb'androidboot\.(?:cpuid|chipid)=0x(\w{16})')):
    for v in re.findall(r, dts): add(k, v, *([bytes.fromhex(v.decode())] if k == 'chip id' else []))
add('password', os.environ.get('POCO_PASSWORD', '').encode())
add('token', b'ghp_' + b'', b'github_pat_'); add('private key', b'-----BEGIN OPENSSH ' + b'PRIVATE KEY')
files = sys.argv[1:] or subprocess.run(['git', 'ls-files', '-z'], stdout=subprocess.PIPE, check=True).stdout.decode().split('\0')[:-1]
bad = 0
for f in files:
    if not os.path.isfile(f) or not os.path.getsize(f) or f == 'tools/check-private.py': continue
    with open(f, 'rb') as h: d = mmap.mmap(h.fileno(), 0, access=mmap.ACCESS_READ)
    views = [d]
    if d[:2] == b'\x1f\x8b' and len(d) < 100 << 20:
        try: views.append(gzip.decompress(d))
        except (OSError, EOFError): pass
    hit = sorted({k for k, vs in pat.items() for v in vs for x in views if x.find(v) >= 0})
    if hit: bad += 1; print('FOUND', f, hit)
print(f'{len(files)} files checked for {", ".join(pat)}: {"PROBLEMS " + str(bad) if bad else "clean"}'); sys.exit(bool(bad))
