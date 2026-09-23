import os, sys, re

roots = sys.argv[1:]
pats = {
    'K1_doc 3D7897E9A155': bytes.fromhex('3D7897E9A155'),
    'K1_alt 3D7897E9A157': bytes.fromhex('3D7897E9A157'),
    'K2_doc 553D7897E9A1': bytes.fromhex('553D7897E9A1'),
    'K2_alt 573D7897E9A1': bytes.fromhex('573D7897E9A1'),
    'ascii getProductKey': b'getProductKey',
    'ascii checkSmarTESTKey': b'checkSmarTESTKey',
    'ascii fcsdll': b'fcsdll',
    'ascii fmt %02X-%02X': b'%02X%02X-%02X%02X',
    'ascii inner_setup': b'inner_setup',
    'ascii Product Key': b'Product Key',
    'ascii Activation': b'Activation Key',
}
MAXF = 256 << 20
n = 0
hits = 0
for root in roots:
    for dp, dn, fn in os.walk(root):
        for name in fn:
            p = os.path.join(dp, name)
            try:
                sz = os.path.getsize(p)
            except OSError:
                continue
            if sz == 0 or sz > MAXF:
                continue
            n += 1
            try:
                with open(p, 'rb') as f:
                    d = f.read()
            except OSError:
                continue
            for k, pat in pats.items():
                i = d.find(pat)
                if i >= 0:
                    hits += 1
                    print('HIT %-24s %s @0x%X  (size %d)' % (k, p, i, sz))
print('scanned %d files, %d hits' % (n, hits))
