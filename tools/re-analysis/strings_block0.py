import re

d = open('nsis_block0.bin', 'rb').read()
print('block0 size =', len(d))

def ascii_strs(b, n=4):
    return [m.group().decode('latin1') for m in re.finditer(rb'[\x20-\x7e]{%d,}' % n, b)]

def utf16_strs(b, n=4):
    return [m.group().decode('utf-16le', 'replace')
            for m in re.finditer((rb'(?:[\x20-\x7e]\x00){%d,}' % n), b)]

a = ascii_strs(d)
u = utf16_strs(d)
print('ascii strings:', len(a), ' utf16 strings:', len(u))

key = re.compile(r'fcs|dll|setup|\.exe|inner|Smart|smar|key|Key', re.I)
print('--- ascii hits ---')
for s in a:
    if key.search(s):
        print('  ', s)
print('--- utf16 hits ---')
for s in u:
    if key.search(s):
        print('  ', s)
print('--- first 40 utf16 strings ---')
for s in u[:40]:
    print('  ', s)
