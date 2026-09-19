import os
os.environ["IDADIR"] = r"D:\Software\IDA\ida9.1"
import idapro, ida_auto, ida_hexrays, ida_name, ida_idaapi, idautils, ida_bytes, ida_funcs
from pathlib import Path

dll = r"C:\Users\yyy\orca\workspaces\DE\hack_setup\extracted\inner_setup\fcsdll.dll"
out = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\ida_out")
idapro.open_database(dll, False)
ida_auto.auto_wait()
ida_hexrays.init_hexrays_plugin()

wanted = {
    0x10013224: "sub_10013224_getMAC",
    0x10011726: "sub_10011726_mix",
    0x1001149C: "sub_1001149C_cmp",
    0x100112A8: "sub_100112A8_hex",
    0x10012807: "sub_10012807_nsis_push",
    0x10012709: "sub_10012709_nsis_pop",
    0x1001175d: "sub_1001175D",
    0x10011361: "sub_10011361",
    0x10011190: "sub_10011190",
    0x100114FB: "sub_100114FB",
    0x100127B4: "sub_100127B4",
}
# also dump xrefs from mix and getMAC
for ea, name in wanted.items():
    try:
        src = str(ida_hexrays.decompile(ea))
    except Exception as e:
        src = f"// fail {e}"
    (out / f"{name}.c").write_text(src, encoding="utf-8")
    print("wrote", name, "len", len(src))

# dump bytes of the hardcoded keys from decompiled constants
print("\n===== nearby strings/bytes =====")
for ea in [0x100131B0, 0x100137B1]:
    print(hex(ea), ida_bytes.get_strlit_contents(ea, -1, 0))

# dump 16 bytes at mix function for constants
idapro.close_database(True)
print("done")
