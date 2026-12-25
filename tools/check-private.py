#!/usr/bin/env python3
"""Look for this phone's private values in the files git would publish. Needs the private originals in stock/ to compare with.
usage: check-private.py [FILE...]   (default: all tracked and staged files). POCO_PASSWORD, if set, is searched for too."""
import gzip, multiprocessing, os, re, subprocess, sys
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
add('ssh key', (rd('rootfs/ssh-key.pub').split() + [b'', b''])[1])
add('token', b'ghp_' + b'', b'github_pat_'); add('private key', b'PRIVATE KEY-----\nb3Blbn' + b'NzaC1rZXk')   # a real key, not the header text inside ssh programs
files = sys.argv[1:] or subprocess.run(['git', 'ls-files', '-z'], stdout=subprocess.PIPE, check=True).stdout.decode().split('\0')[:-1]
CH, OV = 32 << 20, 256
def chunks(f):
    """(file, offset) for the parts that hold data; holes in sparse images are skipped"""
    n = os.path.getsize(f); fd = os.open(f, os.O_RDONLY); o = 0
    try:
        while o < n:
            try: o = os.lseek(fd, o, os.SEEK_DATA)
            except OSError: break
            yield f, o; o += CH
    finally: os.close(fd)
def look(a):
    f, o = a
    with open(f, 'rb') as h: h.seek(o); d = h.read(CH + OV); z = d[:2] == b'\x1f\x8b' and not o and os.path.getsize(f) < 100 << 20
    views = [d]
    if z:
        try: views.append(gzip.decompress(open(f, 'rb').read()))
        except (OSError, EOFError): pass
    return f, {k for k, vs in pat.items() for v in vs if any(v in x for x in views)}
if __name__ == '__main__':
    todo = [c for f in files if os.path.isfile(f) and os.path.getsize(f) and f != 'tools/check-private.py' for c in chunks(f)]; hits = {}
    with multiprocessing.get_context('fork').Pool(4) as p:
        for f, k in p.imap_unordered(look, todo, 4):
            if k: hits.setdefault(f, set()).update(k)
    for f in sorted(hits): print('FOUND', f, sorted(hits[f]))
    print(f'{len(files)} files checked for {", ".join(pat)}: {"PROBLEMS " + str(len(hits)) if hits else "clean"}'); sys.exit(bool(hits))
