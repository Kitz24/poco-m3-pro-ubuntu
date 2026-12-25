#!/usr/bin/env python3
"""Adapt the author's 6 GB FT8722 device tree to this 4 GB NT36672C phone."""
import re, subprocess, sys
src, live, out = sys.argv[1:4]
run = lambda *a, **k: subprocess.run(a, check=True, capture_output=True, text=True, **k).stdout
t = run('dtc', '-q', '-I', 'dtb', '-O', 'dts', src)
def sub(pat, new, n=1, flags=0):
    global t
    t, c = re.subn(pat, new, t, count=0, flags=flags)
    assert c == n, (pat, c)
# RAM: 0x40000000..0x13fffffff
sub(r'reg = <0x00 0x40000000 0x01 0x80000000>;', 'reg = <0x00 0x40000000 0x01 0x00>;')
# touch chip
sub(r'compatible = "focaltech,ft8722";', 'compatible = "novatek,nt36672c-ts";')
sub(r'firmware-name = "focaltech_ts_fw_tianma.bin";', 'firmware-name = "nt36672c_tm_01_ts_fw.bin";')
# reserved memory: drop entries beyond RAM, add this phone's own
sub(r'\n\t\tmemory@1bffff000 \{.*?\n\t\t\};\n', '\n', flags=re.S)
extra = ''
for name, base, size in (('md', 0x98000000, 0x01ff0000), ('drdi', 0x99ff0000, 0x000f0000),
                         ('md', 0x9a0e0000, 0x00010000), ('dramc', 0x13ffff000, 0x1000)):
    extra += (f'\n\t\t{name}@{base:x} {{\n\t\t\tno-map;\n\t\t\treg = <{base >> 32:#x} {base & 0xffffffff:#x} 0x0 {size:#x}>;\n\t\t}};\n')
# the author's shifted modem entries overlap ours
for node in ('memory@98000000', 'memory@99fd0000', 'memory@9a0c0000'):
    sub(r'\n\t\t' + node + r' \{.*?\n\t\t\};\n', '\n', flags=re.S)
# crash log: same layout as the stock kernel, so Android can read it back
sub(r'\n\t\tmemory@48090000 \{.*?\n\t\t\};\n', '''
\t\tramoops@48090000 {
\t\t\tcompatible = "ramoops";
\t\t\treg = <0x00 0x48090000 0x00 0xe0000>;
\t\t\trecord-size = <0x1000>;
\t\t\tconsole-size = <0x40000>;
\t\t\tftrace-size = <0x1000>;
\t\t\tpmsg-size = <0x10000>;
\t\t};
''', flags=re.S)
i = t.index('\n\treserved-memory {'); i = t.index('ranges;\n', i) + len('ranges;\n')
t = t[:i] + extra + t[i:]
run('dtc', '-q', '-@', '-I', 'dts', '-O', 'dtb', '-o', out, input=t)
