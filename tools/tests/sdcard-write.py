#!/usr/bin/env python3
"""Does writing to the memory card work? usage, as the user on the phone: sdcard-write.py /run/media/USER/NAME [MB]
Writes only new files in a new folder, reads them back from the card (not from memory), then deletes them.
Checksums of 30 existing files are compared before and after."""
import hashlib, os, random, sys, time
M, mb = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 96
T = os.path.join(M, "poco-write-test"); assert os.path.ismount(M) and not os.path.exists(T)
def cold(p, size=None):
    h = hashlib.sha256(); f = os.open(p, os.O_RDONLY); os.posix_fadvise(f, 0, 0, os.POSIX_FADV_DONTNEED)
    while b := os.read(f, 1 << 20): h.update(b)
    os.close(f); return h.hexdigest()
def put(p, b):
    f = os.open(p, os.O_WRONLY | os.O_CREAT | os.O_EXCL); os.write(f, b) == len(b) or sys.exit("short write"); os.fsync(f); os.close(f)
old = [os.path.join(d, n) for d, _, fs in os.walk(M) for n in fs]; old = [p for p in random.Random(1).sample(old, min(300, len(old))) if 0 < os.path.getsize(p) < 3 << 20][:30]
count = sum(len(f) for _, _, f in os.walk(M)); before = {p: cold(p) for p in old}; free = os.statvfs(M).f_bavail
os.mkdir(T); want = {}; t = time.time()
for i in range(mb // 16): b = os.urandom(16 << 20); p = f"{T}/big{i}"; put(p, b); want[p] = hashlib.sha256(b).hexdigest()
w = time.time() - t; t = time.time(); bad = [p for p in want if cold(p) != want[p]]; r = time.time() - t; big = len(want)
for i in range(60): b = os.urandom(random.randint(1, 60000)); p = f"{T}/small {i} മലയാളം.txt"; put(p, b); want[p] = hashlib.sha256(b).hexdigest()
os.rename(f"{T}/big0", f"{T}/renamed"); want[f"{T}/renamed"] = want.pop(f"{T}/big0"); os.sync()
bad += [p for p in want if cold(p) != want[p]]
print(f"big files: {big} x 16 MB, write {big*16/w:.1f} MB/s, read {big*16/r:.1f} MB/s; small files: 60; wrong: {len(bad)}")
for p in want: os.remove(p)
os.rmdir(T); os.sync()
print(f"existing files changed: {sum(cold(p) != before[p] for p in old)} of {len(old)} checked; number of files {count} -> {sum(len(f) for _, _, f in os.walk(M))}; free blocks {free} -> {os.statvfs(M).f_bavail}")
