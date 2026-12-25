#!/usr/bin/env python3
"""Assemble a header-v2 boot.img for the POCO M3 Pro (camellia).

LK gets the stock boot image's own dtb section and command line, so its fixups
see the tree they expect. The kernel payload is:
  0x40080000  shim (arm64 Image header, then: x0 = our DTB, jump to kernel)
  0x40081000  our DTB, with /chosen initrd addresses matching the ramdisk
  0x40200000  mainline Image (2 MiB aligned, text_offset 0)
"""
import argparse, gzip, struct, subprocess, tempfile, os
a = argparse.ArgumentParser()
for n in ('stock', 'image', 'dtb', 'ramdisk', 'out'): a.add_argument('--' + n, required=True)
a.add_argument('--bootargs', required=True); a = a.parse_args()
LOAD, KERNEL, RAMDISK, PAGE = 0x40080000, 0x40200000, 0x51100000, 2048
RESERVED = 0x44000000            # first reserved region above the kernel
DTB_OFF = 0x1000
stock = open(a.stock, 'rb').read()
assert stock[:8] == b'ANDROID!'
ks, ka, rs, ra, ss, sa, ta, ps, hv, osv = struct.unpack('<10I', stock[8:48])
assert (ka, ra, ps, hv) == (LOAD, RAMDISK, PAGE, 2), 'unexpected stock layout'
pages = lambda n: (n + ps - 1) // ps * ps
rdtbo = struct.unpack('<I', stock[1632:1636])[0]
ds, = struct.unpack('<I', stock[1648:1652]); da, = struct.unpack('<Q', stock[1652:1660])
off = ps + pages(ks) + pages(rs) + pages(ss) + pages(rdtbo)
stock_dtb = stock[off:off + ds]
assert stock_dtb[:4] in (b'\xd7\xb7\xab\x1e', b'\xd0\x0d\xfe\xed'), stock_dtb[:4]
cmdline = (stock[64:576].split(b'\0')[0] + stock[608:1632].split(b'\0')[0]).decode()

ramdisk = open(a.ramdisk, 'rb').read()
img = open(a.image, 'rb').read()
assert img[0x38:0x3c] == b'ARMd'
text_offset, image_size, flags = struct.unpack('<QQQ', img[8:32])
assert text_offset == 0 and KERNEL + image_size < RESERVED, hex(image_size)

with tempfile.TemporaryDirectory() as t:
    d = os.path.join(t, 'p.dtb'); open(d, 'wb').write(open(a.dtb, 'rb').read())
    put = lambda *v: subprocess.run(['fdtput', *v], check=True)
    put('-t', 'x', d, '/chosen', 'linux,initrd-start', '0', hex(RAMDISK)[2:])
    put('-t', 'x', d, '/chosen', 'linux,initrd-end', '0', hex(RAMDISK + len(ramdisk))[2:])
    put('-t', 's', d, '/chosen', 'bootargs', a.bootargs)
    dtb = open(d, 'rb').read()

pad = KERNEL - LOAD
assert DTB_OFF + len(dtb) <= pad
def adr(rd, frm, to):
    o = to - frm; assert -(1 << 20) <= o < 1 << 20
    return 0x10000000 | (o & 3) << 29 | (o >> 2 & 0x7ffff) << 5 | rd
b = lambda frm, to: 0x14000000 | ((to - frm) >> 2 & 0x3ffffff)
# code0 branches over the header; code at 0x40: adr x0, dtb; x1-x3 = 0; b kernel
shim = bytearray(struct.pack('<IIQQQQQQII', b(0, 0x40), 0, LOAD - 0x40000000, pad + image_size,
                             flags, 0, 0, 0, 0x644d5241, 0))
code = [adr(0, 0x40, DTB_OFF), 0xd2800001, 0xd2800002, 0xd2800003]
code.append(b(0x40 + 4 * len(code), pad))
shim += struct.pack('<%dI' % len(code), *code)
payload = shim.ljust(DTB_OFF, b'\0') + dtb
payload = bytes(payload.ljust(pad, b'\0')) + img
kernel = gzip.compress(payload, 9, mtime=0)

with tempfile.TemporaryDirectory() as t:
    p = {}
    for n, v in (('kernel', kernel), ('ramdisk', ramdisk), ('dtb', stock_dtb)):
        p[n] = os.path.join(t, n); open(p[n], 'wb').write(v)
    ver, pl = osv >> 11, osv & 0x7ff
    subprocess.run(['mkbootimg', '--header_version', '2', '--pagesize', str(PAGE), '--base', '0x40000000',
        '--kernel_offset', '0x80000', '--ramdisk_offset', hex(RAMDISK - 0x40000000),
        '--second_offset', hex(sa - 0x40000000), '--tags_offset', hex(ta - 0x40000000),
        '--dtb_offset', hex(da - 0x40000000), '--cmdline', cmdline,
        '--os_version', f'{ver >> 14}.{ver >> 7 & 127}.{ver & 127}',
        '--os_patch_level', f'{(pl >> 4) + 2000}-{pl & 15:02d}',
        '--kernel', p['kernel'], '--ramdisk', p['ramdisk'], '--dtb', p['dtb'], '-o', a.out], check=True)
size = os.path.getsize(a.out)
# This phone chains AVB to the boot partition, so LK needs a footer. Reuse the
# stock signature block the way Magisk does: the hash no longer matches, which
# an unlocked (orange) bootloader accepts, but the structure must be there.
magic, major, minor, _, vo, vs = struct.unpack('>4sIIQQQ', stock[-64:-28])
assert magic == b'AVBf' and stock[vo:vo + 4] == b'AVB0'
body = open(a.out, 'rb').read()
body += bytes(-len(body) % 4096)
footer = struct.pack('>4sIIQQQ', magic, major, minor, len(body), len(body), vs).ljust(64, b'\0')
full = body + stock[vo:vo + vs]
assert len(full) + 64 <= len(stock), 'larger than the boot partition'
open(a.out, 'wb').write(full.ljust(len(stock) - 64, b'\0') + footer)
print(f'{a.out}: {size / 1e6:.1f} MB of {len(stock) / 1e6:.0f}, kernel {len(img) / 1e6:.1f} MB '
      f'(to {KERNEL + image_size:#x}), dtb {len(dtb)}, ramdisk {len(ramdisk) / 1e6:.1f} MB')
