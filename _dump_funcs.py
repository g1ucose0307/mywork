from pathlib import Path
import struct, re

p = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\extracted\inner_setup\fcsdll.dll")
b = p.read_bytes()
# dump hex around getProductKey and checkSmarTESTKey and nearby strings already known
funcs = {
    "hexIP": 4166,
    "checkMAC": 4236,
    "getProductKey": 4396,
    "checkIP": 5016,
    "checkSmarTESTKey": 5206,
    "myFunction": 6071,
    "checkName": 6091,
}
for name, off in funcs.items():
    chunk = b[off:off+180]
    print("===== " + name + " off " + str(off) + " =====")
    hx = []
    for i,x in enumerate(chunk):
        if i and i%16==0:
            print("%04x  %s" % (off+i-16, " ".join(hx)))
            hx=[]
        hx.append("%02x"%x)
    if hx:
        print("%04x  %s" % (off+len(chunk)-len(hx), " ".join(hx)))
    ascii = "".join(chr(x) if 32<=x<=126 else "." for x in chunk)
    print(ascii)
    print()
print("===== strings around data =====")
for m in re.finditer(rb"[ -~]{4,}", b):
    s=m.group().decode("latin1")
    if any(k in s for k in ["%02X","%d.","simple","MAC","Adapter","GetAdapters","iphlpapi","kernel32","GetComputerName","ws2_32"]):
        print(hex(m.start()), s)
