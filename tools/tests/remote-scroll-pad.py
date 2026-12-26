"""Root: a virtual controller like Sunshine's (hat only), presses down 2 s, up 1 s, right once. For remote-scroll.sh"""
import os, struct, time
R = bytes.fromhex('05010905a1010939150025073500463b016514750495018142 6500 05091901290c150025017501950c8102c0'.replace(' ', ''))
f = os.open('/dev/uhid', os.O_RDWR); s = lambda b, n: b.ljust(n, b'\0')
os.write(f, struct.pack('<I', 11)+s(b'Sunshine test pad', 128)+s(b'libvirtualhid/uhid/test', 64)+s(b'', 64)+struct.pack('<HHIIII', len(R), 3, 0x1209, 1, 1, 0)+s(R, 4096))
put = lambda h: os.write(f, struct.pack('<IH', 12, 2)+s(bytes([h, 0]), 4096)); time.sleep(4)
for h, t in ((4, 2), (8, 1.5), (0, 1), (8, 1.5), (2, .1), (8, 1)): put(h); time.sleep(t)
