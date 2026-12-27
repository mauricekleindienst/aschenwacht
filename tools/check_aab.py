"""What the Play Store would refuse: python3 tools/check_aab.py <file.aab>"""
import struct, sys, zipfile
z = zipfile.ZipFile(sys.argv[1]); bad = []
m = z.read('base/manifest/AndroidManifest.xml') # protobuf: the words stand in it as they are
for word in [b'REQUEST_INSTALL_PACKAGES', b'permission.INTERNET']:
    if word in m: bad.append('forbidden: ' + word.decode())
i = m.find(b'targetSdkVersion'); level = m[i + 16:i + 24]
if b'36' not in level: bad.append('target is not Android 16: %r' % level)
if b'debuggable' in m: bad.append('debuggable')
libs = [n for n in z.namelist() if n.endswith('.so')]
if not any('arm64-v8a' in n for n in libs): bad.append('no 64 bit')
for n in libs:
    if '64' not in n: continue
    d = z.read(n); off, = struct.unpack_from('<Q', d, 32); size, count = struct.unpack_from('<HH', d, 54) # 16 KB pages
    for k in range(count):
        kind, = struct.unpack_from('<I', d, off + k * size); align, = struct.unpack_from('<Q', d, off + k * size + 48)
        if kind == 1 and align < 16384: bad.append('%s is aligned to %d' % (n, align)); break
if not any(n.startswith('META-INF/') and n.endswith(('.RSA', '.EC', '.DSA')) for n in z.namelist()): bad.append('not signed')
for n in z.namelist():
    if n.startswith('META-INF/') and n.endswith('.RSA') and b'Android Debug' in z.read(n): bad.append('signed with a debug key')
size = sum(i.compress_size for i in z.infolist()) / 1048576
if size > 200: bad.append('%d MB, more than 200' % size)
print('AAB ' + ('ok: %d MB, %d libraries' % (size, len(libs)) if not bad else 'FEHLER: ' + '; '.join(bad))); sys.exit(bool(bad))
