import os
os.environ["IDADIR"] = r"D:\Software\IDA\ida9.1"
import idapro, ida_auto, ida_hexrays
from pathlib import Path

dll = r"C:\Users\yyy\orca\workspaces\DE\hack_setup\extracted\inner_setup\fcsdll.dll"
out = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\ida_out")
idapro.open_database(dll, False)
ida_auto.auto_wait()
ida_hexrays.init_hexrays_plugin()

wanted = {
    0x10011F9B: "sub_10011F9B_mix_real",
    0x10012006: "sub_10012006_cmp_real",
    0x1001207F: "sub_1001207F_hex_real",
    0x10012C3B: "checkMAC_0",
    0x10012F21: "checkName_0",
    0x10012885: "hexIP_0",
    0x10012353: "checkIP_0",
}
for ea, name in wanted.items():
    try:
        src = str(ida_hexrays.decompile(ea))
    except Exception as e:
        src = f"// fail {e}"
    (out / f"{name}.c").write_text(src, encoding="utf-8")
    print("wrote", name, "len", len(src))
idapro.close_database(True)
print("done")
