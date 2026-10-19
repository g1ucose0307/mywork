from pathlib import Path

p = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\extracted\inner_setup\fcsdll.dll")
b = p.read_bytes()
# export trampolines: e9 rel32, file off already known
tramps = {
    "hexIP": 4166,
    "checkMAC": 4236,
    "getProductKey": 4396,
    "checkIP": 5016,
    "checkSmarTESTKey": 5206,
    "myFunction": 6071,
    "checkName": 6091,
}
for name, off in tramps.items():
    assert b[off]==0xe9
    rel = int.from_bytes(b[off+1:off+5], "little", signed=True)
    tgt = off + 5 + rel
    print(f"{name:18} tramp={off} rel={rel} tgt={tgt} tgt_hex={tgt:#x}")
    chunk=b[tgt:tgt+64]
    print(" ", " ".join("%02x"%x for x in chunk[:32]))
    print(" ", "".join(chr(x) if 32<=x<=126 else "." for x in chunk))
