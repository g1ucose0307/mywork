from pathlib import Path
import struct

p = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\extracted\inner_setup\fcsdll.dll")
b = p.read_bytes()
e_lfanew = struct.unpack_from("<I", b, 0x3C)[0]
coff = e_lfanew + 4
machine, nsec, ts, ptrsym, numsym, opthdr, chars = struct.unpack_from("<HHIIIHH", b, coff)
opt = coff + 20
export_rva, export_size = struct.unpack_from("<II", b, opt + 96)
secs=[]
off = opt + opthdr
for i in range(nsec):
    name = b[off:off+8].split(b"\x00",1)[0].decode("latin1","replace")
    vsz, va, rawsz, rawptr, relptr, lnnptr, nrel, nlnn, sflags = struct.unpack_from("<IIIIIIHHI", b, off+8)
    secs.append((name, va, vsz, rawsz, rawptr, sflags))
    off += 40

def rva_to_off(rva):
    for name, va, vsz, rawsz, rawptr, sflags in secs:
        if rawptr == 0:
            continue
        if va <= rva < va + max(vsz, rawsz):
            return rawptr + (rva - va), name
    return None, None

off, name = rva_to_off(export_rva)
print("export off", off, "sec", name, "size", export_size)
# IMAGE_EXPORT_DIRECTORY: IIHHIIIIIII = 40 bytes
flags, ts, major, minor, name_rva, base, nfunc, nnames, addr_rva, nameptr_rva, ord_rva = struct.unpack_from("<IIHHIIIIIII", b, off)
print(dict(flags=flags, ts=ts, major=major, minor=minor, name=hex(name_rva), base=base, nfunc=nfunc, nnames=nnames, addr=hex(addr_rva), names=hex(nameptr_rva), ords=hex(ord_rva)))
name_off,_=rva_to_off(name_rva)
print("dll name", b[name_off:].split(b"\x00",1)[0])
addr_off,_=rva_to_off(addr_rva)
nameptr_off,_=rva_to_off(nameptr_rva)
ord_off,_=rva_to_off(ord_rva)
print("offs", addr_off, nameptr_off, ord_off)
for i in range(nnames):
    nrva = struct.unpack_from("<I", b, nameptr_off + i*4)[0]
    ordinal = struct.unpack_from("<H", b, ord_off + i*2)[0]
    frva = struct.unpack_from("<I", b, addr_off + ordinal*4)[0]
    noff,_=rva_to_off(nrva)
    n = b[noff:].split(b"\x00",1)[0].decode()
    foff,_=rva_to_off(frva)
    print(f"{i:02d} {n:20} ord={ordinal+base} rva={frva:#x} off={foff}")
