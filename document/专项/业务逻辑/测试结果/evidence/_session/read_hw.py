from pathlib import Path
import re
xml = Path(r"C:/Program Files (x86)/Moog/AeroTEST/hw_config.xml").read_text(encoding="utf-8", errors="ignore")
print("len", len(xml))
print(xml[:2500])
print("--- unique Enabled ---")
print(sorted(set(re.findall('Enabled="([^"]+)"', xml))))
print("--- unique Port ---")
print(sorted(set(re.findall('Port="([^"]+)"', xml)))[:40])
