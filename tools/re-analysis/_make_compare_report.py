"""生成《SmarTEST 安装包版与移植版对比报告》.docx

风格对齐项目既有文档 _make_license_report.py（A4 / Calibri+微软雅黑 / 深蓝表头 / 斑马纹）。
数据来源：2026-09-30 的静态与动态采集，原始数据见 对比原始数据/。
"""
from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_LINE_SPACING
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement
from docx.shared import Cm, Pt, RGBColor

OUT = Path(r"C:\Users\yyy\orca\workspaces\DE\安装包与移植版对比\对比报告_安装包版vs移植版.docx")

BLACK = RGBColor(0x00, 0x00, 0x00)
GRAY = RGBColor(0x55, 0x55, 0x55)
WHITE = RGBColor(0xFF, 0xFF, 0xFF)
DARKRED = RGBColor(0x9C, 0x27, 0x1B)
HEADER_FILL = "1F3A5F"
ALT_FILL = "F4F7FB"
CODE_FILL = "F2F2F2"
BORDER = "D9D9D9"

TOTAL_W = 16.2  # A4 21cm - 左右各 2.4cm


# --------------------------------------------------------------------------- #
# 基础样式工具
# --------------------------------------------------------------------------- #
def set_run_font(run, name="Calibri", size=11, bold=False, italic=False,
                 color=BLACK, east="微软雅黑", mono=False):
    if mono:
        name, east = "Consolas", "Consolas"
    run.bold = bold
    run.italic = italic
    run.font.size = Pt(size)
    run.font.color.rgb = color
    run.font.name = name
    rPr = run._element.get_or_add_rPr()
    rFonts = rPr.find(qn("w:rFonts"))
    if rFonts is None:
        rFonts = OxmlElement("w:rFonts")
        rPr.append(rFonts)
    rFonts.set(qn("w:ascii"), name)
    rFonts.set(qn("w:hAnsi"), name)
    rFonts.set(qn("w:eastAsia"), east)
    rFonts.set(qn("w:cs"), name)


def set_paragraph_format(p, *, before=0, after=8, line=1.15, align="left",
                         keep_with_next=False, left_indent=None):
    pf = p.paragraph_format
    pf.space_before = Pt(before)
    pf.space_after = Pt(after)
    pf.line_spacing = line
    pf.line_spacing_rule = WD_LINE_SPACING.MULTIPLE
    pf.widow_control = True
    if left_indent is not None:
        pf.left_indent = Cm(left_indent)
    align_map = {
        "left": WD_ALIGN_PARAGRAPH.LEFT,
        "center": WD_ALIGN_PARAGRAPH.CENTER,
        "justify": WD_ALIGN_PARAGRAPH.JUSTIFY,
        "right": WD_ALIGN_PARAGRAPH.RIGHT,
    }
    p.alignment = align_map[align]
    if keep_with_next:
        p._p.get_or_add_pPr().append(OxmlElement("w:keepNext"))


def shade_cell(cell, fill):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), fill)
    tcPr.append(shd)


def set_cell_borders(cell, color=BORDER, sz="4"):
    tcPr = cell._tc.get_or_add_tcPr()
    tcBorders = OxmlElement("w:tcBorders")
    for edge in ("top", "left", "bottom", "right"):
        el = OxmlElement(f"w:{edge}")
        el.set(qn("w:val"), "single")
        el.set(qn("w:sz"), sz)
        el.set(qn("w:space"), "0")
        el.set(qn("w:color"), color)
        tcBorders.append(el)
    tcPr.append(tcBorders)


def set_cell_margins(cell, top=70, bottom=70, left=90, right=90):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = OxmlElement("w:tcMar")
    for name, val in (("top", top), ("left", left), ("bottom", bottom), ("right", right)):
        node = OxmlElement(f"w:{name}")
        node.set(qn("w:w"), str(val))
        node.set(qn("w:type"), "dxa")
        tcMar.append(node)
    tcPr.append(tcMar)


def set_table_widths(table, widths_cm):
    table.autofit = False
    table.allow_autofit = False
    tbl = table._tbl
    tblPr = tbl.tblPr
    tblW = tblPr.find(qn("w:tblW"))
    if tblW is None:
        tblW = OxmlElement("w:tblW")
        tblPr.append(tblW)
    tblW.set(qn("w:w"), str(int(sum(widths_cm) * 567)))
    tblW.set(qn("w:type"), "dxa")
    grid = tbl.find(qn("w:tblGrid"))
    if grid is not None:
        for child in list(grid):
            grid.remove(child)
        for w in widths_cm:
            gc = OxmlElement("w:gridCol")
            gc.set(qn("w:w"), str(int(w * 567)))
            grid.append(gc)
    for row in table.rows:
        for i, cell in enumerate(row.cells):
            tcPr = cell._tc.get_or_add_tcPr()
            tcW = tcPr.find(qn("w:tcW"))
            if tcW is None:
                tcW = OxmlElement("w:tcW")
                tcPr.append(tcW)
            tcW.set(qn("w:w"), str(int(widths_cm[i] * 567)))
            tcW.set(qn("w:type"), "dxa")


def prevent_row_split(row):
    row._tr.get_or_add_trPr().append(OxmlElement("w:cantSplit"))


def add_text(p, text, **kwargs):
    run = p.add_run(text)
    set_run_font(run, **kwargs)
    return run


def style_heading(style, size, before, after):
    style.font.color.rgb = BLACK
    style.font.size = Pt(size)
    style.font.bold = True
    style.font.name = "Calibri"
    rPr = style.element.get_or_add_rPr()
    rFonts = rPr.find(qn("w:rFonts"))
    if rFonts is None:
        rFonts = OxmlElement("w:rFonts")
        rPr.append(rFonts)
    rFonts.set(qn("w:ascii"), "Calibri")
    rFonts.set(qn("w:hAnsi"), "Calibri")
    rFonts.set(qn("w:eastAsia"), "微软雅黑")
    pf = style.paragraph_format
    pf.space_before = Pt(before)
    pf.space_after = Pt(after)
    pf.line_spacing = 1.15
    pf.keep_with_next = True


# --------------------------------------------------------------------------- #
# 文档骨架
# --------------------------------------------------------------------------- #
doc = Document()
section = doc.sections[0]
section.page_width = Cm(21.0)
section.page_height = Cm(29.7)
section.left_margin = Cm(2.4)
section.right_margin = Cm(2.4)
section.top_margin = Cm(2.2)
section.bottom_margin = Cm(2.2)
section.header_distance = Cm(1.1)
section.footer_distance = Cm(1.1)

styles = doc.styles
styles["Title"].font.color.rgb = BLACK
styles["Title"].font.size = Pt(22)
styles["Title"].font.bold = True
styles["Title"].font.name = "Calibri"
rPr = styles["Title"].element.get_or_add_rPr()
rFonts = rPr.find(qn("w:rFonts"))
if rFonts is None:
    rFonts = OxmlElement("w:rFonts")
    rPr.append(rFonts)
rFonts.set(qn("w:ascii"), "Calibri")
rFonts.set(qn("w:hAnsi"), "Calibri")
rFonts.set(qn("w:eastAsia"), "微软雅黑")
styles["Title"].paragraph_format.space_before = Pt(0)
styles["Title"].paragraph_format.space_after = Pt(6)
styles["Title"].paragraph_format.keep_with_next = True
style_heading(styles["Heading 1"], 15, 16, 8)
style_heading(styles["Heading 2"], 12.5, 12, 6)

# 页眉
header = section.header
header.is_linked_to_previous = False
hp = header.paragraphs[0]
hp.clear()
set_paragraph_format(hp, before=0, after=0, line=1.0)
add_text(hp, "内部技术材料  ·  SmarTEST / AeroTEST（Moog）", size=9, color=GRAY)
hp2 = header.add_paragraph()
set_paragraph_format(hp2, before=2, after=0, line=1.0)
add_text(hp2, "安装包版（2022R1.2）与移植版（2023R1.4）静态与动态对比", size=9, color=GRAY)

# 页脚 + 页码
footer = section.footer
footer.is_linked_to_previous = False
fp = footer.paragraphs[0]
fp.clear()
set_paragraph_format(fp, before=0, after=0, line=1.0, align="left")
add_text(fp, "2026-09-30  ·  依据本机与测试机实测采集", size=9, color=GRAY)
fp2 = footer.add_paragraph()
set_paragraph_format(fp2, before=0, after=0, line=1.0, align="right")
run = fp2.add_run("第 ")
set_run_font(run, size=9, color=GRAY)
for kind, txt in (("begin", None), (None, " PAGE "), ("end", None)):
    if kind:
        el = OxmlElement("w:fldChar")
        el.set(qn("w:fldCharType"), kind)
    else:
        el = OxmlElement("w:instrText")
        el.set(qn("xml:space"), "preserve")
        el.text = txt
    r = fp2.add_run()
    r._r.append(el)
    set_run_font(r, size=9, color=GRAY)
add_text(fp2, " 页", size=9, color=GRAY)


# --------------------------------------------------------------------------- #
# 正文构件
# --------------------------------------------------------------------------- #
_tbl_no = [0]


def h1(text):
    p = doc.add_paragraph(text, style="Heading 1")
    set_paragraph_format(p, before=16, after=8, keep_with_next=True)


def h2(text):
    p = doc.add_paragraph(text, style="Heading 2")
    set_paragraph_format(p, before=11, after=6, keep_with_next=True)


def para(text, **kw):
    p = doc.add_paragraph()
    set_paragraph_format(p, before=kw.pop("before", 0), after=kw.pop("after", 8),
                         line=kw.pop("line", 1.25), align=kw.pop("align", "justify"))
    add_text(p, text, **kw)
    return p


def bullet(text, size=10.5):
    p = doc.add_paragraph(style="List Bullet")
    set_paragraph_format(p, before=0, after=3, line=1.2)
    add_text(p, text, size=size)
    return p


def code(lines, caption=None):
    if isinstance(lines, str):
        lines = lines.split("\n")
    p = doc.add_paragraph()
    set_paragraph_format(p, before=2, after=2, line=1.05)
    p.paragraph_format.left_indent = Cm(0.3)
    for i, ln in enumerate(lines):
        if i:
            p.add_run().add_break()
        add_text(p, ln if ln else " ", size=8.8, mono=True)
    shade_cell_like(p)
    if caption:
        cap = doc.add_paragraph()
        set_paragraph_format(cap, before=3, after=10, line=1.05)
        add_text(cap, caption, size=9, italic=True, color=GRAY)
    else:
        set_paragraph_format(p, before=2, after=10, line=1.05)
    return p


def shade_cell_like(p, fill=CODE_FILL):
    """给段落加底纹（用 pPr/shd）。"""
    pPr = p._p.get_or_add_pPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), fill)
    pPr.append(shd)


def table(headers, rows, widths, caption, bold_first_col=False):
    t = doc.add_table(rows=len(rows) + 1, cols=len(headers))
    fill_table(t, headers, rows, widths, bold_first_col)
    _tbl_no[0] += 1
    cap = doc.add_paragraph()
    set_paragraph_format(cap, before=4, after=12, line=1.05)
    add_text(cap, f"表 {_tbl_no[0]}  {caption}", size=9, italic=True, color=GRAY)
    return t


def fill_table(t, headers, rows, widths, bold_first_col=False):
    set_table_widths(t, widths)
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    for i, txt in enumerate(headers):
        cell = t.rows[0].cells[i]
        cell.text = ""
        p = cell.paragraphs[0]
        set_paragraph_format(p, before=0, after=0, line=1.05)
        add_text(p, txt, size=9.5, bold=True, color=WHITE)
        shade_cell(cell, HEADER_FILL)
        set_cell_borders(cell)
        set_cell_margins(cell)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    prevent_row_split(t.rows[0])
    for r, row in enumerate(rows, start=1):
        prevent_row_split(t.rows[r])
        for c, txt in enumerate(row):
            cell = t.rows[r].cells[c]
            cell.text = ""
            p = cell.paragraphs[0]
            set_paragraph_format(p, before=0, after=0, line=1.05)
            add_text(p, txt, size=9.5, bold=(bold_first_col and c == 0))
            shade_cell(cell, ALT_FILL if r % 2 == 0 else "FFFFFF")
            set_cell_borders(cell)
            set_cell_margins(cell)
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER


# --------------------------------------------------------------------------- #
# 封面标题
# --------------------------------------------------------------------------- #
title = doc.add_paragraph(style="Title")
title.clear()
set_paragraph_format(title, before=0, after=4, line=1.1, keep_with_next=True)
add_text(title, "SmarTEST 安装包版与移植版对比报告", size=20, bold=True)

sub = doc.add_paragraph()
set_paragraph_format(sub, before=0, after=12, line=1.1)
add_text(sub, "静态与动态对比  |  安装包版 2022R1.2（测试机） vs 移植版 2023R1.4（本机）  |  2026-09-30",
         size=10.5, color=GRAY)

lead = doc.add_paragraph()
set_paragraph_format(lead, before=0, after=10, line=1.25, align="justify")
add_text(lead,
         "本报告对同一套 Moog SmarTEST（原 FCS Control Systems）上位机软件的两个部署做完整对比："
         "测试机上经安装包正式安装的 2022R1.2，与本机由人工拷贝形成的 2023R1.4。"
         "对比覆盖文件与二进制、配置与数据库、服务与进程、端口与注册表、运行时行为、"
         "以及签名、缓解机制、防火墙、权限、许可证等安全面。")
para_ = doc.add_paragraph()
set_paragraph_format(para_, before=0, after=4, line=1.25, align="justify")
add_text(para_,
         "需要先说明一点：这两套并不是「同一版本的两种装法」，而是相差一个大版本、"
         "且部署完整性差距极大的两个对象。因此报告在给出差异清单之外，也单独说明"
         "各自能支撑什么样的验证工作、不能支撑什么。")

# --------------------------------------------------------------------------- #
h1("一、摘要与结论")

para("两套软件的定位如下。")
table(
    ["项", "移植版（本机）", "安装包版（测试机）"],
    [
        ["安装路径", r"C:\Program Files (x86)\Moog\AeroTEST", r"C:\Program Files (x86)\Moog\AeroTEST"],
        ["版本", "v2023.1.4-b170（2023R1.4）", "2022.1.2.96（2022R1.2）"],
        ["构建时间", "2024-04-23 / 04-26", "2023-01-30 / 01-31"],
        ["构建来源", r"Jenkins 工作区 2023R1_SmarTEST", r"Jenkins 工作区 2022R1_SmarTEST"],
        ["主机环境", "Windows 11 家庭版 26200，用户 YYY\\yyy（非管理员）",
         "Windows 10 专业版 19045，用户 DESKTOP-QIGSGG1\\Administrator（管理员）"],
        ["规模", "429 文件 / 331 MB", "484 文件 / 237 MB"],
        ["安装方式", "无注册表项、无服务 → 人工拷贝部署", "注册表 + 服务 + 防火墙 + 共享齐备 → 正规安装"],
        ["纯净性", "官方 Jenkins 构建，未被篡改", "与原厂原始二进制逐字节一致"],
    ],
    [2.6, 6.6, 7.0],
    "两套软件的基本定位",
)

para("按影响排序，核心差异有十项。")
table(
    ["#", "差异", "证据等级"],
    [
        ["1", "版本代差：2023R1.4-b170（2024-04-23） vs 2022R1.2-b96（2023-01-30）", "已验证"],
        ["2", "移植版缺 HKLM 机器级配置（ProductKey / SmarTESTKey / 数据库路径 / 广播地址）", "已验证"],
        ["3", "移植版缺 5 个 Moog 系统服务（DHCP / TFTP / Data / Diary / Backup Server）", "已验证"],
        ["4", "2023R1.4 新引入 Sentinel RMS 浮动许可证校验（移植版有，安装包版无）", "已验证"],
        ["5", "移植版缺 13 组 Moog 防火墙规则", "已验证"],
        ["6", "2023R1.4 的 RTFE 实时任务优先级重排，并新增 UI_UPDATE_TASK", "已验证"],
        ["7", "移植版缺 5 个功能组件目录与 Documentation", "已验证"],
        ["8", "移植版整个 C:\\ProgramData\\Moog\\AeroTEST 数据目录不存在", "已验证"],
        ["9", "移植版在 Program Files 下以非管理员运行会失败（DISKFILE 不可写）", "已验证"],
        ["10", "两侧全部二进制无数字签名、无 CFG、主程序 ASLR 关闭", "已验证"],
    ],
    [1.0, 12.6, 2.6],
    "核心差异清单",
)

para("结论一句话：安装包版是完整可运行的系统（且与原厂原始二进制一致），"
     "适合作为功能基线；移植版是程序文件拷贝到位、但安装期动作全部没有执行的部署，"
     "适合作为 2023R1.4 增量行为的证据源，但不适合作为端到端功能基线。")

# --------------------------------------------------------------------------- #
h1("二、对比对象与环境")

h2("2.1 采集通道")
para("安装包版位于测试机 lab-test（DESKTOP-QIGSGG1，Tailscale 100.100.10.122），"
     "通过 SSH 建立采集通道；移植版位于本机。两侧使用同一套采集脚本，"
     "以保证输出可比。安装包版已完整镜像到本机（221 MB / 312 文件，排除 WebView2 浏览器缓存）"
     "用于逐字节静态对比。")

h2("2.2 纯净性验证")
para("安装包版 4 个核心二进制与项目中保存的原厂原始二进制（document/软件资料/原厂资料/"
     "SmarTEST_2022R1.2_原始二进制/）逐字节一致，可确认安装包版未被改动。")
code([
    "TestExplorer.exe       785e1cf89213b59ffa6e892b6809be43557315c5b2dd50b51d215e6fdcddbdbf  OK",
    "smartest.exe           837d3544953409f5cf6bf48d462735dd5cfeafca5d4b22568b14be2a865e749e  OK",
    "ntsim_sbc.exe          a09b68ba4094e0007b3ca05e00d08dc31f00c8172234ebb295b55fa447dd1feb  OK",
    "SmarTESTDataServer.exe e15dfbacacf1f4c2b53d6ffd504573533f58e70637323bf07b4f0722cb02a837  OK",
], "SHA-256 逐字节比对结果")

para("两侧可执行文件的调试目录中都保留了构建期 PDB 路径，可据此确认两者都是 Moog 官方发布构建，"
     "不存在篡改或破解痕迹。")
code([
    r"移植版  : d:\Jenkins\workspace\2023R1_SmarTEST\OS\win32-vs2022\Win32-bin-v143\<name>.pdb",
    r"安装包版: d:\Jenkins\workspace\2022R1_SmarTEST\OS\win32-vs2022\Win32-bin-v143\<name>.pdb",
], "PDB 路径")

# --------------------------------------------------------------------------- #
h1("三、静态对比")

h2("3.1 文件清单与内容差异")
para("排除 WebView2 浏览器缓存（两侧各 172 个文件，属运行期缓存）后的统计如下。")
table(
    ["类别", "数量", "说明"],
    [
        ["共同文件", "248", "两侧同路径同文件名"],
        ["　其中内容不同", "26", "见 3.2–3.5"],
        ["　其中内容一致", "222", "含 SecurityServer.exe、TFtpdeamon、Help、Icons、SynopticComponents、TestTemplates 等"],
        ["移植版独有", "9", "1 个 IDA 数据库（151 MB）+ 8 个运行日志"],
        ["安装包版独有", "64", "31 个运行日志 + 33 个功能组件文件"],
    ],
    [4.4, 2.0, 9.8],
    "文件清单差异统计",
)

para("安装包版独有、而移植版整块缺失的功能组件如下。")
table(
    ["组件目录", "文件数", "关键文件"],
    [
        ["Documentation\\", "23", "Software Release Information2022R1.2.pdf、培训教材、板卡资料、许可协议"],
        ["SmarTEST Export Tool\\", "4", "SmarTEST_Export_Tool.xltm、mapping.tpl、parameters.tpl、SQLite3VB.dll"],
        ["RTFE Ringbuffer Analyzer\\", "3", "brtfe2csv.exe、RTFE Ringbuffer Analyser.xlsm（含 1.6.3 版）"],
        ["SMC Proxy Manager\\", "1", "SmcProxyManager.exe（1.3 MB）"],
        ["DhcpServer\\dhcpsrv.bck", "1", "DHCP 服务配置备份"],
        ["TestExplorer\\Logs\\", "31", "运行日志（运行期数据，无功能意义）"],
    ],
    [5.1, 1.8, 9.3],
    "安装包版独有组件",
)

h2("3.2 可执行文件与工具链")
para("26 个内容不同的文件中，17 个是可执行文件（PE 文件共 28 个共有，其中 17 个有差异）。"
     "主要可执行文件的版本与构建信息如下。")
table(
    ["文件", "移植版 2023R1.4", "安装包版 2022R1.2"],
    [
        ["TestExplorer.exe", "10,868,224 B / v2023.1.4-b170 / CL 14.38", "10,781,696 B / v2022.1.2-b96 / CL 14.33"],
        ["smartest.exe", "25,597,522 B / v2023.1.4-b170 / CL 2.40", "27,796,217 B / 2021.1.2.96 / CL 2.38"],
        ["ntsim_sbc.exe", "17,825,504 B / v2023.1.4-b170 / CL 2.40", "17,851,679 B / 2021.1.2.96 / CL 2.38"],
        ["SmarTESTDataServer.exe", "766,976 B / checksum 0x0", "744,448 B / checksum 0xc46c2"],
        ["SmarTESTBackupServer.exe", "488,448 B / checksum 0x0", "465,920 B / checksum 0x7575f"],
        ["SmarTESTDiaryServer.exe", "474,112 B / checksum 0x0", "453,632 B / checksum 0x73039"],
        ["AcsDump.exe", "1,697,280 B / checksum 0x0", "1,667,584 B / checksum 0x1a279e"],
        ["Uninstall.exe", "2023.1.4.170 / 2023R1.4", "2022.1.2.96 / 2022R1.2"],
    ],
    [4.6, 6.0, 5.6],
    "主要可执行文件对比",
)

para("工具链层面有几处实质变化，会影响部署依赖与构建方式。")
bullet("smartest.exe 与 ntsim_sbc.exe 的 C 运行时由 msvcrt.dll 改为 UCRT（api-ms-win-crt-* 共 15 个 DLL，约 290 个函数），"
       "不再导入 msvcrt.dll —— 目标机需要 UCRT。")
bullet("ntsim_sbc.exe 在 2023R1.4 中改用 GNU Ada 13.1.0（GNAT）与 GNU C99 13.1.0，"
       r"在 MSYS2（C:\msys64）环境下构建。")
bullet("MFC / C++ 程序的链接器版本由 14.33 升到 14.38。")
bullet("3 个 Server、AcsDump.exe 与全部 9 个 plugin 在 2023R1.4 中 PE 校验和字段为 0（未计算）。")

h2("3.3 功能差异（导入表函数级）")
para("对共有的可执行文件做函数级导入表对比，最关键的差异出现在 RTFE 仿真器上。")
table(
    ["维度", "移植版 2023R1.4", "安装包版 2022R1.2"],
    [
        ["lsapiw64.dll", "导入 15 个函数（按序号 ord156~ord184）", "无"],
        ["lspmgmtinit64.dll", "导入 6 个函数（ord4~ord9）", "无"],
        ["msvcrt.dll", "无", "173 项"],
        ["KERNEL32", "无 LoadLibraryW", "有 LoadLibraryW"],
    ],
    [4.6, 6.6, 5.0],
    "ntsim_sbc.exe 导入表差异",
)

para("SmarTEST Server 三件套、AcsDump.exe 与 9 个 plugin 的差异属于同步原语现代化：")
bullet("移植版新增 AcquireSRWLockExclusive、ReleaseSRWLockExclusive、SleepConditionVariableSRW、"
       "WakeAllConditionVariable（SRW 锁与条件变量）。")
bullet("移植版移除 CreateEventW、InitializeCriticalSectionAndSpinCount、ResetEvent、SetEvent、"
       "WaitForSingleObjectEx、SetEndOfFile、SetFilePointerEx。")
bullet("TestExplorer.exe 的差异方向相同：新增 SleepConditionVariableSRW 与 WakeAllConditionVariable，"
       "移除 ResetEvent、SetEndOfFile、SetFilePointerEx；MSVCP140 依赖由 95 项增至 123 项。")

h2("3.4 配置与数据文件")
table(
    ["文件", "移植版", "安装包版", "性质"],
    [
        ["SmarTEST Host\\run\\bin\\hosts", "0 字节（空）", "10.30.208.220  rtfe  # FRONTEND", "配置缺失"],
        ["OperatorWindows\\SmarTEST.fcsop", "8,042 B", "8,018 B", "Grid 样式表顺序不同，集合一致"],
        ["LOG.TXT（根与 RTFE）", "762 B", "762 B", "运行日志，仅时间戳不同"],
        ["SmartBAR.lnk", "2,240 B", "2,240 B", "仅卷序列号与时间戳不同，目标路径一致"],
        ["DISKFILE（根与 RTFE）", "51,200,000 B", "51,200,000 B", "磁盘索引结构一致（chksum 5199），数据区不同"],
        ["TestTemplates\\*\\test.db", "—", "—", "SQLite 结构与内容完全一致"],
    ],
    [4.6, 3.0, 4.4, 4.2],
    "配置与数据文件差异",
)

h2("3.5 数据库 SmarTEST.mdb")
para("中央目录为 Jet 3（Access 97）格式，页大小 2048，共 233 页。两侧文件均受数据库密码保护"
     "（Microsoft.Jet.OLEDB.4.0 打开报 Not a valid password），schema 未能取得。")
para("字节级差异为 17 页 / 347 字节，占全库 0.073%，全部落在 Jet 内部记录编码与页计数，"
     "不存在结构变化。两侧可打印字符串集合的差异只体现在测试登记记录上。")
table(
    ["项", "移植版", "安装包版"],
    [
        ["测试条目", "1 条：AERO-HOST-64901", "3 条：NewTest / NewTest_2 / NewTest_3"],
        ["测试路径", r"C:\FcsTests\AERO-HOST-64901", r"C:\FcsTests\<同名>"],
        ["条件 / 类型", "Obsolete Field-1 / Dynamic", "Obsolete Field-1 / Dynamic"],
    ],
    [3.0, 6.2, 7.0],
    "SmarTEST.mdb 测试登记差异",
)
para("移植版登记的是台架名 AERO-HOST-64901，而本机主机名为 YYY，说明这份数据来自另一台原机，"
     "移植来源待确认。")

# --------------------------------------------------------------------------- #
h1("四、动态对比")

h2("4.1 服务")
para("这是两套部署差别最大的一项。")
table(
    ["服务名", "移植版", "安装包版", "可执行文件"],
    [
        ["SmarTEST DHCP Server", "无", "Running / Auto / LocalSystem", r"DhcpServer\dhcpsrv.exe -service"],
        ["TFTP Server", "无", "Running / Auto / LocalSystem", r"TFtpdeamon\tftpd64_svc.exe"],
        ["SmarTESTDataServer", "无", "Running / Auto / LocalSystem", r"SmarTEST Server\SmarTESTDataServer.exe"],
        ["SmarTESTDiaryServer", "无", "Running / Auto / LocalSystem", r"SmarTEST Server\SmarTESTDiaryServer.exe"],
        ["SmarTESTBackupServer", "无", "Running / Auto / LocalSystem", r"SmarTEST Server\SmarTESTBackupServer.exe"],
        ["SecurityServer", "未注册为服务", "未注册为服务", r"SmarTEST Tools\SecurityServer.exe"],
    ],
    [3.9, 2.4, 4.4, 5.5],
    "服务对比（移植版 305 个服务中 Moog 相关 0 个；安装包版 263 个中 5 个）",
)

h2("4.2 进程与端口")
para("安装包版常驻 5 个 Moog 服务进程，移植版常驻 0 个。端口监听情况如下。")
table(
    ["端点", "移植版", "安装包版", "归属"],
    [
        ["UDP 67 / 69", "无", "有", "dhcpsrv.exe"],
        ["UDP 69", "无", "有", "tftpd64_svc.exe"],
        ["TCP 2994", "无", "监听", "tftpd64_svc.exe"],
        ["TCP 5000", "无", "监听", "dhcpsrv.exe（内建 HTTP）"],
        ["TCP 5923", "无", "监听", "SmarTESTDiaryServer.exe"],
        ["TCP 5924", "无", "监听", "SmarTESTBackupServer.exe"],
        ["TCP 5925", "无", "监听", "SmarTESTDataServer.exe"],
    ],
    [3.4, 2.0, 2.4, 8.4],
    "服务侧端口对比",
)
para("测试机 80 端口由 WAMP 的 Apache.exe 占用，属第三方组件，与 Moog 无关，已排除。")

h2("4.3 注册表")
para("SmarTEST 的真实注册表根是 Software\\FCS Control Systems\\...（Moog 收购 FCS Control Systems 前的命名），"
     "而不是 Software\\Moog\\...。安装包版在 HKLM 下有完整的机器级配置，移植版完全没有。")
table(
    ["注册表项", "移植版", "安装包版"],
    [
        ["HKLM\\...\\FCS Control Systems", "不存在", "存在"],
        ["　\\SmarTEST\\ProductKey", "无", "5167-6019-6D75"],
        ["　\\SmarTEST\\SmarTESTKey", "无", "0000-188E-84D4"],
        ["　\\SmarTEST\\SmarTEST Database\\Binary", "无", r"\\DESKTOP-QIGSGG1\SmarTESTDB\SmarTEST.mdb"],
        ["　\\SmarTEST\\SmarTEST Host\\Binary", "无", r"C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Host\smartest.exe"],
        ["　\\SmarTEST\\TestExplorer\\Broadcast", "无", "10.30.255.255"],
        ["　\\SmarTEST\\SmartBAR\\Broadcast", "无", "10.13.31.255"],
        ["　\\Security Server\\Port", "无", "4306（0x10d2）"],
        ["　\\Security Server\\User File / Role File", "无", ".\\Users.ini / .\\Roles.ini"],
        ["HKCU\\...\\SmarTEST\\{TestExplorer, SmartBAR, TestManager, FcsExplorer}", "存在（用户级 UI 状态）", "存在"],
    ],
    [6.4, 3.4, 6.4],
    "注册表对比",
)
para("影响：移植版没有 ProductKey、SmarTESTKey、数据库路径、广播地址与 Security Server 端口，"
     "上位机只能退回程序内置默认值，不具备完整系统的配置面。")

h2("4.4 运行时行为（RTFE 仿真器）")
para("在可写目录中以相同方式启动 ntsim_sbc.exe，等待 30 秒后采集。两侧都能正常初始化并进入运行态。")
table(
    ["项", "移植版 2023R1.4", "安装包版 2022R1.2"],
    [
        ["端口绑定", "UDP 8000 / 9000 / 5982，TCP 5719", "完全一致"],
        ["磁盘索引", "FcsTestSystems index v2，9 个 Area，chksum 5199", "完全一致"],
        ["规模", "NUMBER OF RINGS 8 / ACUS PER RING 8", "完全一致"],
        ["加载模块总数", "37", "31"],
        ["加载许可证库", "lsapiw64.dll、lspmgmtinit64.dll 均已加载", "无"],
        ["构建信息", "v2023.1.4-b170，2024-04-23 16:29:05", "v2022.1.2-b96，2023-01-30 14:01:07"],
    ],
    [4.0, 6.2, 6.0],
    "RTFE 仿真器运行时对比",
)

para("初始化流程也有差异，说明 2023R1.4 改变了与 SmarTESTDataServer 的交互方式。")
table(
    ["日志行", "2023R1.4", "2022R1.2"],
    [
        ["GETSETTINGS_XML_SUCCESS: TRUE", "—", "有"],
        ["REPLY: GET_SETTINGS_REPLY_HANDLER", "—", "有"],
        ["Failed to connect to SDS server: 127.0.0.1", "有", "—"],
        ["MAINTENANCE_SESSIONS read properties from RTFE disk.", "有", "—"],
        ["Limit / Process / Download check interval value", "有", "—"],
        ["ESD/EXPORT_DATA_ABORT", "—", "有（2 次）"],
        ["Setting Controller properties finished", "有", "—"],
    ],
    [6.6, 4.8, 4.8],
    "初始化日志差异（已归一化时间戳）",
)

para("2023R1.4 的 RTFE 实时任务优先级发生重排，并新增一个任务。这对实时系统是关键变更。")
table(
    ["任务", "2023R1.4", "2022R1.2", "变化"],
    [
        ["SCHEDULER_TASK", "30", "30", "—"],
        ["SMARTNET_RT_TASK", "28", "28", "—"],
        ["DISK_IO_TASK", "23", "27", "降低 4"],
        ["GENERATION_TASK", "27", "26", "提高 1"],
        ["STORAGE_TASK", "26", "25", "提高 1"],
        ["FNET_TASK", "25", "23", "提高 2"],
        ["SBC_TASK", "24", "22", "提高 2"],
        ["UI_UPDATE_TASK", "22", "不存在", "新增"],
        ["SMARTNET_NRT_TASK", "21", "21", "—"],
        ["BACKUP_TASK", "20", "20", "—"],
        ["RTFE_SESSION_TASK_1..8", "17", "17", "—"],
        ["SDS_EXPORT_STATE_TASK", "16", "16", "—"],
        ["SDS_CMD_HANDLER_TASK", "15", "15", "—"],
        ["RTFE_API_HANDLER_TASK", "14", "14", "—"],
        ["RTFE_CONFIG_WRITE_TASK", "13", "13", "—"],
        ["DIARY_IO_TASK", "10", "10", "—"],
        ["RAID_UPDATE_TASK", "9", "9", "—"],
    ],
    [5.8, 2.6, 2.8, 5.0],
    "RTFE 实时任务优先级对比",
)

para("移植版还有一项特有的运行故障。在本机直接于安装目录下启动仿真器时：")
code([
    "2026-09-30 11:39:02 | Diskfile already in use... Simulator is already running",
], "移植版在安装目录下的启动结果")
para("根因不是真的已有实例，而是当前用户 YYY\\yyy 非管理员，对 Program Files 下的 DISKFILE "
     "访问被拒绝（实测独占打开返回「对路径的访问被拒绝」而非共享冲突），程序把写失败误报为已运行。"
     "同一现象也导致移植版的 TestExplorer 启动后不产生日志（安装包版会生成 Logs\\TestExplorer_*.log）。"
     "复制到可写目录后两侧均正常。")

# --------------------------------------------------------------------------- #
h1("五、安全对比")

h2("5.1 数字签名与缓解机制")
para("两侧全部可执行文件与 DLL 均无数字签名（移植版 28 个、安装包版 31 个全部为 NotSigned），"
     "包括主程序、三个 Server、全部 plugin、SecurityServer.exe 与 Uninstall.exe。"
     "ASLR / DEP / CFG 状态两侧基本一致。")
table(
    ["文件", "DllCharacteristics", "风险点"],
    [
        ["TestExplorer.exe", "NX_COMPAT, TERMINAL_SERVER_AWARE", "无 DYNAMIC_BASE，ASLR 关闭"],
        ["smartest.exe", "NX_COMPAT", "ASLR 关闭"],
        ["ntsim_sbc.exe", "NX_COMPAT", "ASLR 关闭"],
        ["AcsDump.exe", "NX_COMPAT, TERMINAL_SERVER_AWARE", "ASLR 关闭"],
        ["SecurityServer.exe", "（无任何标志）", "DEP、ASLR、SEH 全关；2004-04-29 VC6 构建"],
        ["dhcpsrv.exe / dhcpwiz.exe / sqlite3.dll", "（无任何标志）", "无任何缓解"],
        ["SmarTEST Server 三件套 + 9 个 plugin", "DYNAMIC_BASE, NX_COMPAT [, TERMINAL_SERVER_AWARE]", "相对较好"],
        ["Uninstall.exe", "DYNAMIC_BASE, NX_COMPAT, NO_SEH, TERMINAL_SERVER_AWARE", "—"],
    ],
    [5.0, 6.4, 4.8],
    "缓解机制状态（两侧相同）",
)
para("两侧均无 GUARD_CF（CFG 控制流保护），均无 FORCE_INTEGRITY。")

h2("5.2 防火墙")
table(
    ["项", "移植版", "安装包版"],
    [
        ["规则总数", "912", "602"],
        ["Moog 相关规则", "0", "13 组 × 入/出方向，全部启用"],
    ],
    [4.0, 4.0, 8.2],
    "防火墙规则对比",
)
para("安装包版的 13 组规则为：Moog TFTP Server、Moog TestExplorer、Moog SmarTEST Host、"
     "Moog Diary Server、Moog Data Server、Moog Backup Server、Moog Security Server、"
     "Moog Simulated RTFE、Moog SMC Proxy Manager、Moog Test Portal、Moog DhcpServer，"
     "以及 DHCP Server for Windows。")
para("本机仅有一条名为 Simulated SmarTESTRtfe Application 的入站规则，但其指向 "
     r"D:\project\test_new\kylintest_trans\...\ntsim_sbc.exe，"
     "属团队自身麒麟交付物的遗留，与移植版无关。")

h2("5.3 目录权限与运行账户")
table(
    ["项", "移植版", "安装包版"],
    [
        ["Owner", "BUILTIN\\Administrators", "—"],
        ["Users 权限", "ReadAndExecute（无写权限）", "—"],
        ["当前用户", "YYY\\yyy（非管理员）", "DESKTOP-QIGSGG1\\Administrator（管理员）"],
        ["SmarTEST 专用账户", "无", "Operator（描述：Operator for SmarTEST System）"],
    ],
    [3.6, 5.6, 7.0],
    "权限与账户对比",
)
para("实测后果：移植版在安装目录下既不能写 DISKFILE / LOG.TXT，也不能写 Logs\\，"
     "导致仿真器启动失败、TestExplorer 无日志。这不是版本问题，而是部署位置与运行账户的问题。")

h2("5.4 许可证机制")
para("2023R1.4 最重要的增量是引入 SafeNet / Thales Sentinel RMS 浮动许可证。"
     "两侧 RTFE 目录下的 lsapiw64.dll 文件完全相同，但只有移植版的 ntsim_sbc.exe 会加载它。")
code([
    "Copyright (C) 2021 Thales Group",
    "SafeNet Sentinel\\Sentinel RMS Development Kit\\",
    "<fingerprint type=\"SentinelRMS\" ...>",
    "<sentinelInfo> / <sentinelQuery query=\"statusInfo\"/> / <sentinelLockCode>",
], "lsapiw64.dll 厂商指纹（导出 172 个 API：LSRequest / LSUpdate / LSRelease + VLS* 扩展组）")

para("移植版 ntsim_sbc.exe 内含的许可证逻辑按 feature 门控：")
code([
    "License::SafenetConstants::kServerNameStandAlone",
    "License::SentinelLockCodeXmlConstants::{kSentinelInfo, kValue, kLockCode}",
    "license__is_valid__2 / license__update_licenses__2",
    "license__get_channel_count / license__get_frequency / license__get_host_sessions",
    "license__get_max_io_cards / license__has_arinc_driver__2",
    "license__has_das_ethernet_driver__2 / license__has_debug_option__2",
    "license__has_motion_controller__2 / license__has_raid_option__2 / license__has_smart_model__2",
], "2023R1.4 RTFE 仿真器的许可证 feature 门控")
para("安装包版的 ntsim_sbc.exe 中没有任何 Sentinel 引用，只有一条 "
     "RAID disk in use without a valid license 提示字符串。")

table(
    ["检查项", "移植版", "安装包版"],
    [
        ["Sentinel RMS 服务 / 驱动", "未安装", "未安装"],
        ["HKLM 下 SafeNet / Rainbow / Sentinel 键", "不存在", "不存在"],
        ["许可证文件（.lic / lservrc / .v2c / .h2r）", "无", "无"],
        ["Winsock LSP 注册", "无 Moog 项", "无 Moog 项"],
        ["许可证库文件", "存在", "存在（死文件，无程序引用）"],
        ["许可证库运行时加载", "已加载（37 模块）", "不加载（31 模块）"],
        ["应用级 Key（HKLM）", "无", "ProductKey / SmarTESTKey 齐备"],
    ],
    [5.4, 5.4, 5.4],
    "许可证现状对比",
)
para("强推断结论：2023R1.4 的 RTFE 仿真器会尝试从 Sentinel RMS 获取许可证，"
     "但当前两台机器都没有可用的许可证服务端或授权文件，程序仍能正常启动并进入运行态，"
     "说明其走 standalone 路径或校验失败不阻断。该结论需通过阻断实验最终确认，本轮未做。")

h2("5.5 共享与账户")
table(
    ["共享名", "移植版", "安装包版"],
    [
        ["SmarTESTDB", r"→ C:\SmarTESTDB", r"→ <安装目录>\SmarTEST Database"],
        ["FcsTests", "无", r"→ C:\FcsTests（Test-Folder）"],
        ["默认共享", "C$ / D$ / ADMIN$ / IPC$", "—"],
    ],
    [3.4, 5.2, 7.6],
    "网络共享对比",
)
para("两侧 SmarTESTDB 指向不同路径，且是两份独立的 MDB：移植版安装在安装目录内那份日期为 2024-04-26，"
     r"而共享指向的 C:\SmarTESTDB\SmarTEST.mdb 日期为 2026-05-27；安装包版安装目录内那份为 2026-09-24。"
     "移植版的实际数据落在 C:\\SmarTESTDB，存在数据源不唯一的问题。")

# --------------------------------------------------------------------------- #
h1("六、专题：五个缺失服务的作用与影响")

h2("6.1 服务清单与自述")
table(
    ["服务名", "监听", "二进制内自述", "硬编码数据目录"],
    [
        ["SmarTEST DHCP Server", "UDP 67/69、TCP 5000", "第三方 DHCP Server for Windows（2016-07-17）",
         r"C:\ProgramData\Moog\AeroTEST\Bootmodules"],
        ["TFTP Server", "UDP 69、TCP 2994", "第三方 Tftpd64_SE", "同上"],
        ["SmarTESTDataServer", "TCP 5925", "SmarTEST Data Server", "C:/FcsTests/_RTFE_datastorage"],
        ["SmarTESTDiaryServer", "TCP 5923", "Diary Server, stores diary data from SmarTEST RTFE's.",
         r"C:\FcsTests\_RTFE_diary"],
        ["SmarTESTBackupServer", "TCP 5924", "Backup Server, stores configuration data from SmarTEST RTFE's.",
         r"C:\FcsTests\_RTFE_backup"],
    ],
    [3.6, 2.6, 5.6, 4.4],
    "五个服务的作用",
)
para("三个 SmarTEST Server 有共同特征：都由 Win32ServiceFramework 实现，自身即支持安装为服务；"
     "共用同一套 FoS socket 框架；统一日志路径 C:\\Fcstests\\SmarTESTServerLog.txt。"
     "SmarTESTBackupServer.exe 内还同时嵌入了 DiaryServer 与 SecurityServer 的类"
     "（含 Security Server, handles secure connections to the SmarTEST RTFE's. 与 Security Test 字符串）。")

h2("6.2 DHCP 服务即硬件网络引导服务器")
para("从 dhcpsrv.ini 可以看出它同时承担 DHCP、PXE、TFTP 与 HTTP 四项职能，"
     "是真实 RTFE 与 SMC 控制硬件的网络引导服务器。")
code([
    r'BaseDir = "C:\ProgramData\Moog\AeroTEST\Bootmodules"',
    "IPPOOL_1 = 192.168.123.1-199     IPBIND_1 = 192.168.123.200",
    r"    └ BOOTFILE = SMC-M4\pxelinux.0        ; 给 SMC-M4 控制器",
    "IPPOOL_2 = 10.30.208.220-221     IPBIND_2 = 10.30.208.200",
    r"    └ BOOTFILE = RTFE\pxelinux.0          ; 给 RTFE 下位机",
    "OPTION_28 = 10.30.255.255                 ; 广播地址",
    "OPTION_42 = 10.30.145.2, 10.30.208.200    ; PTP/NTP 主时钟与 PC-0",
    "PORT_80  = 5000                           ; 内建 HTTP 改到 5000",
    "[TFTP-SETTINGS] EnableTFTP = 1  WritePermission = 1",
    "[HTTP-SETTINGS] EnableHTTP = 1",
], "dhcpsrv.ini 关键配置（两侧文件一致）")

h2("6.3 安装目录之外的数据目录")
para("移植版整个 C:\\ProgramData\\Moog\\AeroTEST 不存在，而安装包版在该目录下有引导内容。")
code([
    r"C:\ProgramData\Moog\AeroTEST\ ",
    r"├── Bootmodules\                       ← DHCP / TFTP 要分发的引导内容",
    r"│   ├── RTFE\   RTFE.iso (270,346,240 B) + linux_rtfe (17 MB) + pxelinux.0 + isolinux",
    r"│   ├── SMC\    SMC-H1.iso (38 MB) + SMC-M4.iso (37 MB)",
    r"│   ├── SMC-H1\ , SMC-M4\              各自的 pxelinux 引导树",
    r"│   ├── nextGenModules\  bcu / gpiou / mcu / tcu_firmware.opk（各 16~17 MB）",
    r"│   │                     upload_tcefirmware_and_reboot.exe",
    r"│   └── Hardware.xml",
    r"└── DhcpServer\ ",
    r"    ├── clients.ini   租赁与已知客户端数据库",
    r"    ├── dhcptrc.txt   租约跟踪日志",
    r"    └── wwwroot\      内建 HTTP 根",
], "安装包版存在、移植版完全缺失的数据目录")
para("好消息：项目已有的 document/软件资料/原厂资料/Moog/AeroTEST/ 正是这份目录的完整副本"
     "（53 文件 / 489 MB，含 RTFE.iso、SMC-H1.iso、SMC-M4.iso 与全部固件）。")

h2("6.4 缺失的实际影响")
table(
    ["#", "影响", "证据"],
    [
        ["1", "真实硬件无法网络引导：无 DHCP/PXE/TFTP/HTTP 服务，且引导镜像目录不存在，"
              "RTFE、SMC-H1/M4 与 TCU/MCU/BCU 板卡的引导与固件上传全部不可用",
         "dhcpsrv.ini 三个路径在本机均不存在；服务未注册"],
        ["2", "仿真器成为唯一可运行形态，无法对接真实硬件", "服务面为 0，仿真器可跑"],
        ["3", "数据、日记、备份三个服务面缺失，采样数据与事件记录无服务侧收集",
         "三个硬编码目录均不存在"],
        ["4", "导出功能在服务侧不可用：DataServer 是导出插件宿主（PluginManager / ExportType）",
         "8 个 plugin DLL 齐全但无宿主进程"],
        ["5", "单元级工作目录缺失：C:\\FcsTests\\<测试名>\\{samples, diary, test.db, ...}",
         "移植版 C:\\FcsTests 不存在"],
        ["6", "安全服务无配置：端口 4306、Users.ini、Roles.ini", "HKLM 无 Security Server 键"],
        ["7", "中央目录位置未配置", "HKLM 无 SmarTEST Database\\Binary"],
    ],
    [0.9, 9.7, 5.6],
    "五个服务缺失的影响",
)

h2("6.5 关键澄清：缺的是安装动作，不是程序")
para("实测这些可执行文件在移植版中全部存在。")
table(
    ["文件", "大小", "移植版是否存在"],
    [
        [r"SmarTEST Server\SmarTESTDataServer.exe", "766,976 B", "存在"],
        [r"SmarTEST Server\SmarTESTDiaryServer.exe", "474,112 B", "存在"],
        [r"SmarTEST Server\SmarTESTBackupServer.exe", "488,448 B", "存在"],
        [r"DhcpServer\dhcpsrv.exe", "114,688 B", "存在"],
        [r"TFtpdeamon\tftpd64_svc.exe", "253,440 B", "存在"],
        [r"SmarTEST Tools\SecurityServer.exe", "2,433,112 B", "存在（与安装包版逐字节相同）"],
        [r"SmarTEST Server\plugins\ 与 plugins-optional\ ", "8 个", "全部存在"],
    ],
    [7.0, 3.2, 6.0],
    "移植版已具备的服务可执行文件",
)
para("真正缺的只有三样：一是服务注册（没有人执行过 Win32ServiceFramework::InstallServer）；"
     "二是安装目录之外的运行数据目录 C:\\ProgramData\\Moog\\AeroTEST；"
     "三是 HKLM 机器级配置。也就是说，移植版属于「程序文件拷贝到位、安装期动作全部没做」的状态。")

# --------------------------------------------------------------------------- #
h1("七、差异总清单")

h2("7.1 版本功能代差（2023R1.4 相对 2022R1.2）")
table(
    ["编号", "差异", "影响"],
    [
        ["A-1", "新增 Sentinel RMS 浮动许可证校验与 feature 门控", "授权模型变更，涉及通道、频率、会话、选项目"],
        ["A-2", "RTFE 实时任务优先级重排，新增 UI_UPDATE_TASK", "实时调度行为变更"],
        ["A-3", "新增限制 / 进程 / 下载检查间隔参数", "运行期策略参数"],
        ["A-4", "去掉与 SDS 的 GETSETTINGS_XML 往返，改为读本地 RTFE 盘", "初始化时序变更"],
        ["A-5", "运行时库由 msvcrt 改为 UCRT", "部署依赖变化"],
        ["A-6", "RTFE 仿真器改用 GNU Ada 13.1 + MSYS2 工具链构建", "构建链变更"],
        ["A-7", "Server 与 plugin 的同步原语改为 SRW 锁", "并发模型变更"],
        ["A-8", "三个 Server、AcsDump 与 plugin 的 PE checksum 置 0", "构建配置变化"],
        ["A-9", "移除 SmarTEST Export Tool、SMC Proxy Manager、RTFE Ringbuffer Analyzer", "功能被裁掉"],
        ["A-10", "Documentation 不再随包分发", "交付形态变化"],
    ],
    [1.3, 8.0, 6.9],
    "版本功能代差",
)

h2("7.2 部署完整性差异（移植版缺失项）")
table(
    ["编号", "缺失内容", "后果"],
    [
        ["B-1", "HKLM 全部机器级配置", "无 ProductKey / SmarTESTKey / DB 路径 / 广播地址 / 安全服务端口"],
        ["B-2", "5 个 Moog 系统服务", "硬件引导、数据、日记、备份服务全部不可用"],
        ["B-3", "13 组防火墙例外", "网络发现与入站通信受限"],
        ["B-4", "C:\\ProgramData\\Moog\\AeroTEST 数据目录", "无引导镜像，硬件无法引导"],
        ["B-5", "C:\\FcsTests 与 FcsTests 共享", "无测试工程存放位置"],
        ["B-6", "5 个功能组件目录", "导出、SMC 代理、环盘分析、原厂文档不可用"],
        ["B-7", "Operator 本地账户", "业务账户治理缺失"],
        ["B-8", "SmarTESTDB 共享指向 C:\\SmarTESTDB", "存在两份 MDB，数据源不唯一"],
        ["B-9", "hosts 为空", "RTFE 主机名解析未配置"],
        ["B-10", "注册表无安装与卸载记录", "无法干净卸载或升级"],
    ],
    [1.3, 6.6, 8.3],
    "部署完整性差异",
)

h2("7.3 两侧共同问题")
table(
    ["编号", "问题"],
    [
        ["C-1", "全部二进制无数字签名"],
        ["C-2", "无 CFG；TestExplorer / smartest / ntsim_sbc / AcsDump 的 ASLR 关闭"],
        ["C-3", "SecurityServer.exe 为 2004-04-29 VC6 构建，DEP / ASLR / SEH 全关"],
        ["C-4", "dhcpsrv.exe、dhcpwiz.exe、sqlite3.dll 无任何缓解标志"],
        ["C-5", "SmarTEST.mdb 受密码保护，但共享给 Everyone 全权限"],
        ["C-6", "SmarTESTDB 共享位于 Program Files 内，写权限要求高"],
        ["C-7", "主程序在 Program Files 下需要写权限，非管理员运行即失败"],
    ],
    [1.3, 14.9],
    "两侧共同存在的问题",
)

# --------------------------------------------------------------------------- #
h1("八、对重构项目的启示")

bullet("不能把移植版当作 2023R1.4 的功能基线做端到端验证。它缺服务、注册表配置、防火墙例外、"
       "共享、数据目录与测试目录，只能验证单个可执行文件的行为。")
bullet("真正的版本基线仍是安装包版 2022R1.2（与原厂原始二进制逐字节一致）；"
       "移植版可作为 2023R1.4 增量行为的证据源，用于观察新功能、新许可证、新实时调度。")
bullet("2023R1.4 引入的 Sentinel RMS 是最需要盯住的增量。它属于 feature 门控型授权"
       "（通道数、频率、会话数、板卡数、选项目），会直接决定新上位机的功能边界。")
bullet("Moog 在 2023R1.4 收缩了交付物（去掉导出工具、SMC 代理、环盘分析、文档），"
       "需要向甲方确认这些能力是否仍属交付范围。")
bullet("实时任务优先级变更必须纳入实时性需求，不能沿用 2022R1.2 的时序假设。")
bullet("建议补入通信与配置登记表的新增项：UDP 5982、TCP 5719、SecurityServer 端口 4306、"
       "三个 Server 端口 5923/5924/5925、DHCP 内建 HTTP 5000、DHCP 地址池与 PXE 引导文件名、"
       "服务统一日志路径，以及三个硬编码数据目录。")

# --------------------------------------------------------------------------- #
h1("九、未覆盖与待验证")
table(
    ["项", "说明"],
    [
        ["许可证阻断实验", "未做。需移除或改名 lsapiw64.dll 观察行为，会破坏基线"],
        ["GUI 端到端流程", "仅验证到进程启动与写日志，未走 SmartBAR / TestManager 流程"],
        ["报文级抓包对比", "未做。涉及 UDP 8000/9000/5982、TCP 5719、5923-5925"],
        ["SmarTEST.mdb schema", "受密码保护未取得，仅比对字节与字符串集合"],
        ["安装包版目录 ACL", "采集脚本在测试机上未落地结果，需补采"],
        ["硬件加密锁", "两台机器均未发现硬件锁；hw_config.xml 中的 Key 全为 0"],
        ["FcsExplorer DDE 与共享内存面", "未做运行时观测"],
        ["移植版数据来源", "MDB 中台架名 AERO-HOST-64901 非本机名，出处待确认"],
    ],
    [4.4, 11.8],
    "未覆盖与待验证项",
)

# --------------------------------------------------------------------------- #
h1("附录：采集方法与原始数据")
para("静态对比通过完整镜像安装包版后进行逐文件 SHA-256 比对，"
     "并使用 pefile 提取全部 PE 元数据、导入表、导出表、节表与资源；"
     "文本与结构化文件做语义差异比对；SmarTEST.mdb 做页级与字符串级比对。")
para("动态对比在两侧运行同一套 PowerShell 采集脚本，覆盖服务、进程、TCP/UDP 端点、注册表、"
     "自启动项、目录 ACL、防火墙规则、本地用户与组、Winsock LSP 与许可证相关项；"
     "并对 RTFE 仿真器与 TestExplorer 做受控启动测试，采集进程树、加载模块、端口与运行日志。")
para("原始数据归档于工作区 对比原始数据/ 目录：")
code([
    r"reports\S1_inventory.txt / .json   文件清单与哈希全量",
    r"reports\S2_pe.json                 全部 PE 文件元数据",
    r"reports\S2_pe_diff.txt             PE 差异报告",
    r"reports\S3_imports.txt             函数级导入表差异",
    r"reports\S4_text.txt                文本与结构化文件差异",
    r"dyn_local\ , dyn_remote\           两侧动态采集",
    r"runtime\                           运行期日志与进程快照",
    r"注册表_FCS Control Systems 对比.md  注册表专项",
], "原始数据位置")

para("测试机侧临时目录为 C:\\Windows\\Temp\\（cmp_dyn、run_installed、app_installed 及采集脚本）；"
     "测试期间产生的 SmarTEST.ldb 锁文件已清理，SmarTEST Database 目录已恢复原状。",
     size=10, color=GRAY)

doc.save(OUT)
print("saved:", OUT, OUT.stat().st_size, "bytes")
