from pathlib import Path
p=Path(r"C:/Users/Geng/Desktop/test/test/evidence")
for d in ["BL-RUN-001","BL-RUN-002","BR-SG-001","BL-GW-001"]:
    dp=p/d
    print("====", d, dp.exists())
    if not dp.exists():
        continue
    for f in dp.iterdir():
        print(" ", f.name)
        if f.suffix in {".md",".txt"}:
            print(f.read_text(encoding="utf-8", errors="replace")[:1800])
            print("---")
print("INDEX")
print((p/"_index.md").read_text(encoding="utf-8", errors="replace"))
