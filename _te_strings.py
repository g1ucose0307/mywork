from pathlib import Path
import re
p=Path(r"C:\Program Files (x86)\Moog\AeroTEST\TestExplorer\TestExplorer.exe")
b=p.read_bytes()
print("size", len(b))
needles=[b"Activation", b"Product Key", b"getProductKey", b"checkSmarTESTKey", b"simplekey", b"fcsdll", b"SmarTESTKey", b"license", b"Licence", b"License", b"MACData", b"Request Activation"]
for n in needles:
    print(n, b.find(n))
# utf16
for n in ["Activation","Product Key","License","Licence","MAC address","dongle"]:
    nb=n.encode("utf-16le")
    print("u16", n, b.find(nb))
print("----- ascii hits -----")
for m in re.finditer(rb"[ -~]{6,}", b):
    s=m.group().decode("latin1")
    if re.search(r"activ|product.?key|license|licence|dongle|serial|MAC|fcsdll|SmarTESTKey", s, re.I):
        print(hex(m.start()), s[:120])
