import sys, lzma, zlib, re

p = sys.argv[1]
f = open(p, 'rb')
base = 0x11C00          # NSIS data start (from 7z: Offset = 72704)
f.seek(base)
hdr = f.read(0x40)
print('header:', hdr[:0x20].hex(' '))
flags = int.from_bytes(hdr[0:4], 'little')
print('dword0  = 0x%08X' % flags)
print('magic   = 0x%08X (0xDEADBEEF?)' % int.from_bytes(hdr[4:8], 'little'))
print('sig     = %r' % hdr[8:20])
print('dword@14= 0x%08X' % int.from_bytes(hdr[0x14:0x18], 'little'))
print('dword@18= 0x%08X' % int.from_bytes(hdr[0x18:0x1C], 'little'))
print('lzma props byte @0x20 = 0x%02X  dict = 0x%08X' % (hdr[0x20], int.from_bytes(hdr[0x21:0x25], 'little')))

f.seek(base + 0x25)
blob = f.read(48 << 20)
print('blob bytes =', len(blob))

def report(tag, out):
    print('--- %s -> %d bytes' % (tag, len(out)))
    if not out:
        return
    hits = [m.start() for m in re.finditer(rb'fcsdll', out, re.I)]
    print('    fcsdll hits:', len(hits), hits[:10])
    print('    first 300 bytes: %r' % out[:300])

# A) raw LZMA1, most common props
for ds in (8 << 20, 1 << 20, 16 << 20, 32 << 20, 4 << 20, 64 << 20, 1 << 24):
    try:
        d = lzma.LZMADecompressor(format=lzma.FORMAT_RAW, filters=[
            {'id': lzma.FILTER_LZMA1, 'dict_size': ds, 'lc': 3, 'lp': 0, 'pb': 2}])
        out = d.decompress(blob)
        report('LZMA1 raw dict=0x%X' % ds, out)
        if out:
            open('nsis_block0.bin', 'wb').write(out)
            break
    except Exception as e:
        print('LZMA1 raw dict=0x%X failed: %s' % (ds, e))

# B) raw deflate from a few offsets
for off in (0x00, 0x04, 0x05):
    for wbits, name in ((-15, 'raw-deflate'), (15, 'zlib')):
        try:
            o = zlib.decompressobj(wbits)
            out = o.decompress(blob[off:off + (16 << 20)])
            report('%s @+0x%X' % (name, off), out)
        except Exception as e:
            print('%s @+0x%X failed: %s' % (name, off, e))
