"""把《对比报告_安装包版vs移植版.md》渲染为 PDF。

路径：markdown -> 自带样式的 HTML -> Edge(Chromium) 无头打印为 A4 PDF。
样式对齐项目既有报告风格（深蓝表头 / 斑马纹 / 等宽代码块）。
"""
from pathlib import Path

import markdown
from playwright.sync_api import sync_playwright

BASE = Path(r"C:\Users\yyy\orca\workspaces\DE\安装包与移植版对比")
SRC = BASE / "对比报告_安装包版vs移植版.md"
OUT = BASE / "对比报告_安装包版vs移植版_md版.pdf"
HTML_TMP = BASE / "_report_md_render.html"

CSS = """
@page { size: A4; }
* { box-sizing: border-box; }
html { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body {
  font-family: "Microsoft YaHei", "微软雅黑", "Segoe UI", Arial, sans-serif;
  font-size: 10.5pt; line-height: 1.68; color: #1a1a1a; margin: 0;
}
h1 {
  font-size: 19pt; font-weight: 700; margin: 0 0 14px; padding-bottom: 8px;
  border-bottom: 2px solid #1F3A5F; break-after: avoid; line-height: 1.35;
}
h2 {
  font-size: 14.5pt; font-weight: 700; margin: 22px 0 9px; padding-left: 9px;
  border-left: 4px solid #1F3A5F; break-after: avoid; page-break-after: avoid;
  line-height: 1.4;
}
h3 {
  font-size: 11.8pt; font-weight: 700; margin: 15px 0 6px;
  break-after: avoid; page-break-after: avoid; line-height: 1.4;
}
p { margin: 0 0 9px; text-align: justify; orphans: 3; widows: 3; }
strong { font-weight: 700; color: #000; }
a { color: #1F3A5F; text-decoration: none; }
hr { border: none; border-top: 1px solid #D9D9D9; margin: 16px 0; }

blockquote {
  margin: 0 0 12px; padding: 9px 14px; background: #F4F7FB;
  border-left: 4px solid #1F3A5F; color: #333; font-size: 10pt;
  break-inside: avoid;
}
blockquote p { margin: 0 0 2px; }
blockquote p:last-child { margin-bottom: 0; }

code {
  font-family: Consolas, "Courier New", monospace; font-size: 9.4pt;
  background: #F2F2F2; padding: 1px 4px; border-radius: 3px;
  overflow-wrap: break-word;
}
pre {
  background: #F6F8FA; border: 1px solid #E1E4E8; border-radius: 4px;
  padding: 9px 11px; margin: 0 0 12px; break-inside: avoid;
  white-space: pre-wrap; overflow-wrap: break-word;
}
pre code {
  background: none; padding: 0; font-size: 9pt; line-height: 1.5;
  border-radius: 0; word-break: break-word;
}

table {
  width: 100%; border-collapse: collapse; margin: 0 0 14px;
  font-size: 9.3pt; table-layout: auto;
}
thead { display: table-header-group; }
tr { break-inside: avoid; page-break-inside: avoid; }
th {
  background: #1F3A5F; color: #fff; font-weight: 700; text-align: left;
  padding: 5px 7px; border: 1px solid #D9D9D9; line-height: 1.45;
}
td {
  padding: 5px 7px; border: 1px solid #D9D9D9; vertical-align: top;
  line-height: 1.5; overflow-wrap: break-word;
}
tbody tr:nth-child(even) td { background: #F4F7FB; }
td code, th code { font-size: 8.8pt; padding: 0 2px; background: #EDEDED; }
th code { background: rgba(255,255,255,0.18); color: #fff; }

ul, ol { margin: 0 0 10px; padding-left: 22px; }
li { margin-bottom: 3px; line-height: 1.6; orphans: 2; widows: 2; }
"""


def preprocess(text: str) -> str:
    """引用块内保留换行：给连续 '>' 行的非末行补 Markdown 硬换行。"""
    lines = text.split("\n")
    out, i = [], 0
    while i < len(lines):
        if lines[i].startswith(">"):
            j = i
            while j < len(lines) and lines[j].startswith(">"):
                j += 1
            for k in range(i, j):
                ln = lines[k]
                if k < j - 1 and not ln.endswith("  "):
                    ln += "  "
                out.append(ln)
            i = j
        else:
            out.append(lines[i])
            i += 1
    return "\n".join(out)


def main() -> None:
    md_text = preprocess(SRC.read_text(encoding="utf-8"))
    body = markdown.markdown(
        md_text,
        extensions=["tables", "fenced_code", "sane_lists", "attr_list"],
    )
    html = (
        '<!DOCTYPE html><html lang="zh-CN"><head><meta charset="utf-8">'
        f"<style>{CSS}</style></head><body>{body}</body></html>"
    )
    HTML_TMP.write_text(html, encoding="utf-8")

    header = (
        '<div style="font-family:\'Microsoft YaHei\',sans-serif;font-size:7.5pt;'
        'color:#888;width:100%;padding:0 16mm;display:flex;justify-content:space-between;">'
        "<span>SmarTEST 安装包版 vs 移植版 · 静态与动态对比报告</span>"
        "<span>内部技术材料</span></div>"
    )
    footer = (
        '<div style="font-family:\'Microsoft YaHei\',sans-serif;font-size:7.5pt;'
        'color:#888;width:100%;padding:0 16mm;display:flex;justify-content:space-between;">'
        "<span>2026-09-30 · 依据本机与测试机实测采集</span>"
        '<span>第 <span class="pageNumber"></span> 页 / 共 '
        '<span class="totalPages"></span> 页</span></div>'
    )

    if OUT.exists():
        OUT.unlink()
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel="msedge")
        page = browser.new_page()
        page.set_content(html, wait_until="load")
        page.emulate_media(media="print")
        page.pdf(
            path=str(OUT),
            format="A4",
            print_background=True,
            display_header_footer=True,
            header_template=header,
            footer_template=footer,
            margin={"top": "16mm", "bottom": "16mm", "left": "14mm", "right": "14mm"},
        )
        browser.close()

    print("pdf:", OUT)
    print("size:", OUT.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
