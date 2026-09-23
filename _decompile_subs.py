import os
os.environ["IDADIR"] = r"D:\Software\IDA\ida9.1"
import idapro, ida_auto, ida_hexrays, ida_bytes
from pathlib import Path

idb = r"C:\Users\yyy\orca\workspaces\DE\hack_setup\ida_out\fcsdll.dll.i64"
out = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\ida_out")
idapro.open_database(idb, False)
ida_auto.auto_wait()
print("hexrays", ida_hexrays.init_hexrays_plugin())

targets = {
    0x10013224: "sub_10013224_MAC_fill",
    0x10011726: "sub_10011726_xor",
    0x1001149C: "sub_1001149C_cmp",
    0x10011F9B: "sub_10011F9B",
    0x10012006: "sub_10012006",
    0x1001207F: "sub_1001207F",
    0x10012709: "sub_10012709",
    0x10012807: "sub_10012807",
    0x100112A8: "sub_100112A8_hexparse",
}
for ea, name in targets.items():
    try:
        src = str(ida_hexrays.decompile(ea))
    except Exception as e:
        src = "// fail %s" % e
    (out / (name + ".c")).write_text(src, encoding="utf-8")
    print("wrote", name, len(src))
    print(src[:1500])
    print("-" * 60)
idapro.close_database(True)
print("done")
