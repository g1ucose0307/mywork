from pathlib import Path
import re
b=Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\extracted\inner_setup\fcsdll.dll").read_bytes()
print("GetComputerName" in b.decode("latin1","replace"))
print("gethostname" in b.decode("latin1","replace"))
print("GetAdaptersInfo" in b.decode("latin1","replace"))
# dump nearby strings in .rdata around format
chunk=b[0x21000:0x21100]
print(chunk)
print("----- printable -----")
for m in re.finditer(rb"[ -~]{3,}", chunk):
    print(hex(0x21000+m.start()), m.group().decode())
