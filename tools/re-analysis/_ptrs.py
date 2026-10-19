from pathlib import Path
import re, struct

p = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\extracted\inner_setup\fcsdll.dll")
b = p.read_bytes()
# imagebase 0x10000000
# sections already known
secs = [
    (".text", 0x11000, 0x1fabb, 0x1000, 0x20000),
    (".rdata", 0x31000, 0x483b, 0x21000, 0x5000),
    (".data", 0x36000, 0x3934, 0x26000, 0x2000),
    (".idata", 0x3a000, 0xc9e, 0x28000, 0x1000),
]
IMAGEBASE=0x10000000

def rva_to_off(rva):
    for name, va, vsz, rawptr, rawsz in secs:
        if va <= rva < va + max(vsz, rawsz):
            return rawptr + (rva-va), name
    return None, None

# dump IAT names
print("===== interesting imports =====")
for m in re.finditer(rb"[A-Za-z_][A-Za-z0-9_]{4,}", b[0x28000:0x29000]):
    s=m.group().decode()
    if any(k.lower() in s.lower() for k in ["Adapter","Computer","Host","Mac","Ip","sprintf","wsprintf","lstrcpy","lstrlen","Get","Reg","inet","hton"]):
        print(hex(0x28000+m.start()), s)

print("\n===== format/key strings with file offs =====")
for m in re.finditer(rb"[ -~]{4,}", b):
    s=m.group().decode("latin1")
    if any(k in s for k in ["%02X","%d.","simplekey","MACData","AdapterInfo","%s","Product","SmarTEST","XXXX","-"]):
        print(hex(m.start()), s)

# disassemble getProductKey roughly: look for push imm32 / mov imm32 that are image pointers
print("\n===== immediate pointers in getProductKey / checkSmarTESTKey =====")
ranges={
    "getProductKey": (12385, 12385+900),
    "checkSmarTESTKey": (13147, 13147+1200),
    "checkMAC": (11323, 11323+700),
    "checkName": (12065, 12065+320),
    "hexIP": (10373, 10373+500),
}
for fname,(start,end) in ranges.items():
    print("---", fname, "---")
    chunk=b[start:end]
    i=0
    seen=set()
    while i < len(chunk)-5:
        # look for 68 imm32 (push) or B8-BF imm32 (mov r32,imm)
        if chunk[i] in (0x68,) or (0xB8 <= chunk[i] <= 0xBF):
            imm=struct.unpack_from("<I", chunk, i+1)[0]
            if 0x10000000 <= imm <= 0x10040000:
                rva=imm-IMAGEBASE
                off,sec=rva_to_off(rva)
                if off is not None and off not in seen:
                    seen.add(off)
                    s=b[off:off+80].split(b"\x00",1)[0]
                    txt=s.decode("latin1","replace") if all(32<=x<127 or x in (9,) for x in s[:40]) else ""
                    print(f"  {start+i:#x}: {chunk[i]:02x} {imm:#x} -> off {off} {sec} {txt!r}")
            i += 5
            continue
        i += 1
