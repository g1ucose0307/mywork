import os
os.environ["IDADIR"] = r"D:\Software\IDA\ida9.1"
import idapro
import ida_auto
import ida_hexrays
import ida_funcs
import ida_name
import ida_entry
import ida_bytes
import ida_idaapi
from pathlib import Path

dll = r"C:\Users\yyy\orca\workspaces\DE\hack_setup\extracted\inner_setup\fcsdll.dll"
out_dir = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\ida_out")
out_dir.mkdir(exist_ok=True)

print("opening", dll)
# keep analysis database next to output, not next to original installer files
idb = str(out_dir / "fcsdll.dll.i64")
idapro.open_database(dll, True)
print("waiting auto")
ida_auto.auto_wait()
print("hexrays", ida_hexrays.init_hexrays_plugin())

# dump exports
lines = []
n = ida_entry.get_entry_qty()
lines.append(f"entries {n}")
for i in range(n):
    ordinal = ida_entry.get_entry_ordinal(i)
    ea = ida_entry.get_entry(ordinal)
    name = ida_entry.get_entry_name(ordinal)
    lines.append(f"{i}: ord={ordinal} ea={ea:#x} name={name}")
    print(lines[-1])

wanted = ["getProductKey", "checkSmarTESTKey", "checkMAC", "checkIP", "checkName", "hexIP", "myFunction"]

def decompile_ea(ea, name):
    func = ida_funcs.get_func(ea)
    if not func:
        ida_funcs.add_func(ea)
        ida_auto.auto_wait()
    cfunc = ida_hexrays.decompile(ea)
    if not cfunc:
        return f"// failed to decompile {name} @ {ea:#x}\n"
    return str(cfunc)

text = []
text.append("\n".join(lines))
text.append("")
for i in range(n):
    ordinal = ida_entry.get_entry_ordinal(i)
    ea = ida_entry.get_entry(ordinal)
    name = ida_entry.get_entry_name(ordinal) or f"ord_{ordinal}"
    print("decompiling", name, hex(ea))
    try:
        src = decompile_ea(ea, name)
    except Exception as e:
        src = f"// exception {e}\n"
    text.append(f"// ===== {name} {ea:#x} =====")
    text.append(src)
    text.append("")
    (out_dir / f"{name}.c").write_text(src, encoding="utf-8")

(out_dir / "fcsdll_exports.c").write_text("\n".join(text), encoding="utf-8")
print("wrote", out_dir)
idapro.close_database(True)
print("closed")
