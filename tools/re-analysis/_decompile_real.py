import os
os.environ["IDADIR"] = r"D:\Software\IDA\ida9.1"
import idapro
import ida_auto
import ida_hexrays
import ida_funcs
import ida_name
import idautils
import ida_bytes
from pathlib import Path

idb = r"C:\Users\yyy\orca\workspaces\DE\hack_setup\ida_out\fcsdll.dll.i64"
dll = r"C:\Users\yyy\orca\workspaces\DE\hack_setup\extracted\inner_setup\fcsdll.dll"
out_dir = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\ida_out")

# reopen existing db if present
path = idb if Path(idb).exists() else dll
print("open", path)
idapro.open_database(path, False)
ida_auto.auto_wait()
print("hexrays", ida_hexrays.init_hexrays_plugin())

# list named funcs matching our keys
names = {}
for ea, name in idautils.Names():
    if any(k.lower() in name.lower() for k in ["product", "smartest", "check", "hexIP", "simple", "genkey", "mac", "myFunction"]):
        names[name] = ea
print("interesting names:")
for n,ea in sorted(names.items(), key=lambda x: x[1]):
    print(f"  {ea:#x} {n}")

# also dump all functions around 0x10013000-0x10014000
print("\nfuncs:")
for fn in idautils.Functions():
    n = ida_funcs.get_func_name(fn)
    if n and (n.endswith("_0") or n in names or "Product" in n or "SmarTEST" in n or n.startswith("sub_")):
        if fn < 0x10015000:
            print(f"  {fn:#x} {n}")

wanted = ["getProductKey_0", "checkSmarTESTKey_0", "checkMAC_0", "checkIP_0", "checkName_0", "hexIP_0", "myFunction_0"]
# resolve by address if names missing
for n in list(wanted):
    ea = ida_name.get_name_ea(ida_idaapi.BADADDR if False else 0xFFFFFFFF, n) if False else ida_name.get_name_ea(-1, n)
    print("resolve", n, hex(ea) if ea != 0xFFFFFFFF else "missing")

import ida_idaapi
for n in wanted + list(names):
    ea = ida_name.get_name_ea(ida_idaapi.BADADDR, n)
    if ea == ida_idaapi.BADADDR:
        continue
    print("decompiling", n, hex(ea))
    try:
        cfunc = ida_hexrays.decompile(ea)
        src = str(cfunc) if cfunc else f"// fail {n}"
    except Exception as e:
        src = f"// exception {e}"
    (out_dir / f"{n}.c").write_text(src, encoding="utf-8")
    print("  wrote", n, "len", len(src))

idapro.close_database(True)
print("done")
