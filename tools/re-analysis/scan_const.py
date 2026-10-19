import sys, os

path = sys.argv[1]
size = os.path.getsize(path)
print('file size =', size)

raw_pats = {
    'K1_doc  3D 78 97 E9 A1 55': bytes.fromhex('3D7897E9A155'),
    'K1_alt  3D 78 97 E9 A1 57': bytes.fromhex('3D7897E9A157'),
    'tail    97 E9 A1':          bytes.fromhex('97E9A1'),
    'K2_doc  55 3D 78 97 E9 A1': bytes.fromhex('553D7897E9A1'),
    'K2_alt  57 3D 78 97 E9 A1': bytes.fromhex('573D7897E9A1'),
    'ascii fcsdll':              b'fcsdll',
    'ascii getProductKey':       b'getProductKey',
    'ascii checkSmarTESTKey':    b'checkSmarTESTKey',
    'ascii checkMAC':            b'checkMAC',
    'ascii hexIP':               b'hexIP',
    'ascii fmt %02X%02X':        b'%02X%02X-%02X%02X-%02X%02X',
    'ascii fmt %02x':            b'%02x%02x-%02x%02x-%02x%02x',
    'ascii inner_setup':         b'inner_setup',
    'ascii SmarTESTKey':         b'SmarTESTKey',
    'ascii ProductKey':          b'ProductKey',
}

hits = {k: [] for k in raw_pats}
CH = 8 << 20
OVER = 64
with open(path, 'rb') as f:
    off = 0
    prev = b''
    while True:
        buf = f.read(CH)
        if not buf:
            break
        blk = prev + buf
        base = off - len(prev)
        for name, pat in raw_pats.items():
            if len(hits[name]) >= 20:
                continue
            start = 0
            while True:
                i = blk.find(pat, start)
                if i < 0:
                    break
                hits[name].append(base + i)
                start = i + 1
                if len(hits[name]) >= 20:
                    break
        prev = blk[-OVER:]
        off += len(buf)

for name in raw_pats:
    hs = hits[name]
    print('%-30s %d hit(s) %s' % (name, len(hs), ' '.join(hex(h) for h in hs[:20])))
