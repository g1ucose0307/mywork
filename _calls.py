from pathlib import Path
import struct, re

b = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\extracted\inner_setup\fcsdll.dll").read_bytes()
IMAGEBASE=0x10000000
secs = [
    (".text", 0x11000, 0x1fabb, 0x1000, 0x20000),
    (".rdata", 0x31000, 0x483b, 0x21000, 0x5000),
    (".data", 0x36000, 0x3934, 0x26000, 0x2000),
    (".idata", 0x3a000, 0xc9e, 0x28000, 0x1000),
]

def rva_to_off(rva):
    for name, va, vsz, rawptr, rawsz in secs:
        if va <= rva < va + max(vsz, rawsz):
            return rawptr + (rva-va), name
    return None, None

def off_to_va(off):
    for name, va, vsz, rawptr, rawsz in secs:
        if rawptr <= off < rawptr + rawsz:
            return IMAGEBASE + va + (off-rawptr), name
    return None, None

# IAT names
print("===== all imports =====")
for m in re.finditer(rb"[A-Za-z_][A-Za-z0-9_]{3,}", b[0x28000:0x28c00]):
    s=m.group().decode()
    print(hex(0x28000+m.start()), s)

print("\n===== internet/network APIs? =====")
blob=b.decode("latin1","replace")
for s in ["WinHttp","InternetOpen","URLDownload","socket","WSAStartup","HttpSend","connect","recv","send","Crypt","RSA","AES","MD5","SHA"]:
    print(s, s in blob or s.lower() in blob.lower())

# follow calls from getProductKey and checkSmarTESTKey
funcs={
    "getProductKey": (12385, 900),
    "checkSmarTESTKey": (13147, 1400),
    "checkMAC": (11323, 700),
    "checkName": (12065, 400),
    "hexIP": (10373, 700),
    "checkIP": (9043, 700),
    "myFunction": (8756, 280),
}
known={
    12385:"getProductKey",
    13147:"checkSmarTESTKey",
    11323:"checkMAC",
    12065:"checkName",
    10373:"hexIP",
    9043:"checkIP",
    8756:"myFunction",
}

def decode_calls(start, size, label):
    chunk=b[start:start+size]
    print(f"\n===== calls in {label} =====")
    i=0
    while i < len(chunk)-5:
        if chunk[i]==0xE8:
            rel=int.from_bytes(chunk[i+1:i+5], "little", signed=True)
            tgt=start+i+5+rel
            va,_=off_to_va(tgt)
            name=known.get(tgt, "")
            print(f"  {start+i:#x}: call {tgt} ({va and hex(va)}) {name}")
            i+=5; continue
        i+=1
    # also look for push/mov string pointers
    i=0
    print(f"===== imm ptrs in {label} =====")
    seen=set()
    while i < len(chunk)-5:
        if chunk[i] in (0x68,) or (0xB8<=chunk[i]<=0xBF):
            imm=struct.unpack_from("<I", chunk, i+1)[0]
            if 0x10031000 <= imm <= 0x1003b000:
                rva=imm-IMAGEBASE
                off,sec=rva_to_off(rva)
                if off and off not in seen:
                    seen.add(off)
                    s=b[off:off+60].split(b"\x00",1)[0]
                    txt=s.decode("latin1","replace") if s and all(32<=x<127 for x in s[:40]) else repr(s[:24])
                    print(f"  {start+i:#x}: {imm:#x} {txt}")
            i+=5; continue
        i+=1

for k,(st,sz) in funcs.items():
    decode_calls(st,sz,k)
