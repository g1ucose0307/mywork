from pathlib import Path
from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_LINE_SPACING
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement
from docx.shared import Cm, Pt, RGBColor

out_path = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\SmarTEST许可证校验机制说明.docx")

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

BLACK = RGBColor(0x00, 0x00, 0x00)
GRAY = RGBColor(0x55, 0x55, 0x55)
WHITE = RGBColor(0xFF, 0xFF, 0xFF)
HEADER_FILL = "1F3A5F"
ALT_FILL = "F4F7FB"
BORDER = "D9D9D9"


def set_run_font(run, name="Calibri", size=11, bold=False, italic=False, color=BLACK, east="微软雅黑"):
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


def set_paragraph_format(p, *, before=0, after=8, line=1.15, align="left", keep_with_next=False):
    pf = p.paragraph_format
    pf.space_before = Pt(before)
    pf.space_after = Pt(after)
    pf.line_spacing = line
    pf.line_spacing_rule = WD_LINE_SPACING.MULTIPLE
    pf.widow_control = True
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


def set_cell_margins(cell, top=80, bottom=80, left=100, right=100):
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
    total = int(sum(widths_cm) * 567)
    tblW.set(qn("w:w"), str(total))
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

header = section.header
header.is_linked_to_previous = False
hp = header.paragraphs[0]
hp.clear()
set_paragraph_format(hp, before=0, after=0, line=1.0)
add_text(hp, "内部技术说明  ·  SmarTEST / AeroTEST 安装授权", size=9, color=GRAY)
hp2 = header.add_paragraph()
set_paragraph_format(hp2, before=2, after=0, line=1.0)
add_text(hp2, "供上级审阅，不作为签发或绕过许可证的操作说明", size=9, color=GRAY)

footer = section.footer
footer.is_linked_to_previous = False
fp = footer.paragraphs[0]
fp.clear()
set_paragraph_format(fp, before=0, after=0, line=1.0, align="left")
add_text(fp, "2026-09-18  ·  基于安装器插件 fcsdll.dll 的静态分析", size=9, color=GRAY)
fp2 = footer.add_paragraph()
set_paragraph_format(fp2, before=0, after=0, line=1.0, align="right")
run = fp2.add_run("第 ")
set_run_font(run, size=9, color=GRAY)
fld_begin = OxmlElement("w:fldChar")
fld_begin.set(qn("w:fldCharType"), "begin")
instr = OxmlElement("w:instrText")
instr.set(qn("xml:space"), "preserve")
instr.text = " PAGE "
fld_end = OxmlElement("w:fldChar")
fld_end.set(qn("w:fldCharType"), "end")
r1 = fp2.add_run()
r1._r.append(fld_begin)
r2 = fp2.add_run()
r2._r.append(instr)
set_run_font(r2, size=9, color=GRAY)
r3 = fp2.add_run()
r3._r.append(fld_end)
set_run_font(r3, size=9, color=GRAY)
run = fp2.add_run(" 页")
set_run_font(run, size=9, color=GRAY)

title = doc.add_paragraph(style="Title")
title.clear()
set_paragraph_format(title, before=0, after=4, line=1.1, keep_with_next=True)
add_text(title, "SmarTEST 安装授权中 Product Key 与 Activation Key 的本机计算与校验", size=20, bold=True)

sub = doc.add_paragraph()
set_paragraph_format(sub, before=0, after=10, line=1.1)
add_text(sub, "技术说明  |  阅读对象：上级技术负责人  |  日期：2026-09-18", size=10.5, color=GRAY)

lead = doc.add_paragraph()
set_paragraph_format(lead, before=0, after=10, line=1.2, align="justify")
add_text(lead, "这份材料说明 SmarTEST / AeroTEST 安装向导里两串密钥各自做什么、在哪段代码里完成、以及它们之间的关系。结论先说：Product Key 是本机网卡地址经过一组固定常量变换后的显示串；Activation Key 由 Moog 签发，安装器只在本机做格式检查和局部比对。本文解释机制，便于判断授权卡在哪一层，不提供根据 Product Key 生成 Activation Key 的方法，也不改变须由 Moog 或当时供应商签发这一授权边界。")

h = doc.add_paragraph("结论", style="Heading 1")
set_paragraph_format(h, before=14, after=8, keep_with_next=True)
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "安装授权发生在安装向导，不发生在随后启动的 TestExplorer.exe。真正读写密钥的是安装器插件 fcsdll.dll。TestExplorer 里没有 getProductKey、checkSmarTESTKey 这类导出，也没有安装页那套字符串。程序装上之后，日常登录用的是软件账户 Administrator / admin 和 Windows 账户 Operator / smartest，这两套口令替代不了安装页授权。")
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "Product Key 可以完全在本机算出，因为它只是本机 MAC 地址与一组写死常量的逐字节异或，再格式化成 AABB-CCDD-EEFF。计算机名和 IP 地址不进入这串密钥。Activation Key 必须由 Moog 签发；安装器拿到用户填写的 14 字符串后，只检查格式，再拿其中后 4 字节与当前 MAC 做局部比对。前 2 字节不参与判定。安装器里没有联网批准，也没有 RSA、证书或挑战应答。")

h = doc.add_paragraph("授权落在哪一层", style="Heading 1")
set_paragraph_format(h, before=14, after=8, keep_with_next=True)
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "用户在安装向导填写计算机名、IP、MAC 后，向导调用 fcsdll.dll 生成 Product Key，并要求填写 Activation Key。校验通过后，安装才继续把 AeroTEST / TestExplorer 落到本机。2023 版安装器里，这份动态库位于安装包内部的 inner_setup\\fcsdll.dll；导出函数包括 getProductKey、checkSmarTESTKey、checkMAC、checkIP、checkName、hexIP。后四个函数只做输入格式检查，不参与密钥计算。")


def fill_table(table, headers, rows, widths):
    set_table_widths(table, widths)
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    for i, txt in enumerate(headers):
        cell = table.rows[0].cells[i]
        cell.text = ""
        para = cell.paragraphs[0]
        set_paragraph_format(para, before=0, after=0, line=1.05)
        add_text(para, txt, size=10, bold=True, color=WHITE)
        shade_cell(cell, HEADER_FILL)
        set_cell_borders(cell)
        set_cell_margins(cell, 70, 70, 90, 90)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
    prevent_row_split(table.rows[0])
    for r, row in enumerate(rows, start=1):
        prevent_row_split(table.rows[r])
        for c, txt in enumerate(row):
            cell = table.rows[r].cells[c]
            cell.text = ""
            para = cell.paragraphs[0]
            set_paragraph_format(para, before=0, after=0, line=1.05)
            add_text(para, txt, size=10)
            shade_cell(cell, ALT_FILL if r % 2 == 0 else "FFFFFF")
            set_cell_borders(cell)
            set_cell_margins(cell, 70, 70, 90, 90)
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER


table = doc.add_table(rows=5, cols=3)
fill_table(
    table,
    ["环节", "程序位置", "作用"],
    [
        ["安装向导授权页", "安装器插件 fcsdll.dll", "生成 Product Key，校验用户填写的 Activation Key"],
        ["Product Key 显示", "getProductKey", "读取本机网卡 MAC，与常量 K1 逐字节异或后显示"],
        ["Activation Key 校验", "checkSmarTESTKey", "检查 14 字符格式，再对后 4 字节做本机比对"],
        ["安装完成后的软件", "TestExplorer.exe", "不再走上述导出函数；日常登录与安装授权不是同一层"],
    ],
    [4.2, 5.4, 6.6],
)
cap = doc.add_paragraph()
set_paragraph_format(cap, before=4, after=10, line=1.05)
add_text(cap, "表 1  安装授权与后续软件启动不在同一层", size=9, italic=True, color=GRAY)

h = doc.add_paragraph("Product Key 的本机计算", style="Heading 1")
set_paragraph_format(h, before=14, after=8, keep_with_next=True)
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "getProductKey 没有外部输入。它先调用 Windows 的 GetAdaptersInfo，把一块网卡的 6 字节 MAC 拷进缓冲区。适配器链表若有多块网卡，循环会依次覆盖，最终留下的是列表里最后一块网卡的地址。这份地址随后与写死在二进制里的 6 字节常量 K1 做逐字节异或。K1 的十六进制是 3D 78 97 E9 A1 55，前两字节对应 ASCII “=x”。")
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "变换结果按 %02X%02X-%02X%02X-%02X%02X 打成 14 个字符，形如 AABB-CCDD-EEFF，再推回安装向导显示。计算机名、IP、hexIP 都不进入这串密钥。checkName 只拒绝空格，checkIP / hexIP 只解析点分十进制，checkMAC 只确认 MAC 字符串长度和分隔符。它们保证用户填的是合法字段，不参与 Product Key 本身。")

h2 = doc.add_paragraph("计算步骤", style="Heading 2")
set_paragraph_format(h2, before=10, after=6, keep_with_next=True)
for i, s in enumerate([
    "读取本机网卡信息，取出 6 字节 MAC。多网卡时保留适配器列表中的最后一项。",
    "与常量 K1 = 3D 78 97 E9 A1 55 逐字节异或，得到 6 字节中间值 P。",
    "把 P 格式化为 AABB-CCDD-EEFF，作为安装页上的 Product Key。",
], 1):
    p = doc.add_paragraph()
    set_paragraph_format(p, before=0, after=4, line=1.15)
    add_text(p, f"{i}.  {s}")
p = doc.add_paragraph()
set_paragraph_format(p, before=6, after=8, line=1.2, align="justify")
add_text(p, "因此 Product Key 是本机指纹的显示形式，不是 Moog 下发的许可证。同一台机器、同一块被选中的网卡，每次安装应得到同一串 Product Key；换网卡或适配器枚举顺序变化，显示串会跟着变。")

h = doc.add_paragraph("Activation Key 的本机校验", style="Heading 1")
set_paragraph_format(h, before=14, after=8, keep_with_next=True)
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "checkSmarTESTKey 从安装向导取出用户填写的字符串，先做硬性格式检查：长度必须是 14，形状必须是 XXXX-XXXX-XXXX，每段只能是 0-9 与 A-F（大小写均可）。解析时按连字符切成三段，每段当成 4 位十六进制，合成 6 字节数组 A。格式不过关则直接失败，不会进入后面的比对。")
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "格式通过后，安装器再次读取当前 MAC，并使用两组写死常量。K1 仍是 3D 78 97 E9 A1 55。第二组常量 K2 是 55 3D 78 97 E9 A1，即 K1 循环右移 1 字节。安装器先用 K1 与 K2 做一次 6 字节异或，再用用户解析出的 A 做第二次 6 字节异或，得到 6 字节中间值 M。随后只比较 M 与当前 MAC 的第 3 到第 6 字节（下标 2 到 5）。这 4 字节全部相等则向向导返回 true，否则返回 false。前 2 字节被读入，但不参与判定。")

h2 = doc.add_paragraph("校验步骤", style="Heading 2")
set_paragraph_format(h2, before=10, after=6, keep_with_next=True)
for i, s in enumerate([
    "确认用户输入长度为 14，且为三段四位十六进制，中间以连字符分隔。",
    "把该字符串解析为 6 字节 A。",
    "读取当前 MAC，准备常量 K1 与 K2。",
    "计算 6 字节中间值 M = A XOR K1 XOR K2。",
    "仅比较 M[2..5] 与 MAC[2..5]。四字节一致则通过，否则失败。",
], 1):
    p = doc.add_paragraph()
    set_paragraph_format(p, before=0, after=4, line=1.15)
    add_text(p, f"{i}.  {s}")
p = doc.add_paragraph()
set_paragraph_format(p, before=6, after=8, line=1.2, align="justify")
add_text(p, "这套校验全部在本机完成，安装器不向 Moog 发请求。它证明的是：用户填写的 Activation Key 在后 4 字节上，与当前机器指纹匹配。它不能证明这串密钥来自 Moog 的哪一次合同、哪份订单，也不能证明前 2 字节的业务含义。前 2 字节若由签发方使用，本机安装器并不检查。")

h = doc.add_paragraph("两串密钥的关系", style="Heading 1")
set_paragraph_format(h, before=14, after=8, keep_with_next=True)
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "Product Key 把本机 MAC 变成可抄写的 14 字符指纹，方便把机器身份交给 Moog。Activation Key 是 Moog 签发的许可证，安装器只核其中与机器绑定的那一部分。两者格式相同，都是 AABB-CCDD-EEFF，但角色不同：前者是本机算出来给对方看的，后者是对方发回来、本机只做局部核对的。")

table = doc.add_table(rows=5, cols=3)
fill_table(
    table,
    ["项目", "Product Key", "Activation Key"],
    [
        ["谁生成", "本机安装器，依据当前 MAC", "Moog 或当时的供应商签发"],
        ["本机是否可独立得到", "可以。它就是 MAC 与 K1 的显示形式", "不可以。须走正规签发，不能由本机自行补全"],
        ["本机检查什么", "只负责显示，不回读校验自身", "14 字符格式，以及后 4 字节与当前 MAC 的对应关系"],
        ["与网卡的关系", "6 字节全部进入显示串", "安装器只核后 4 字节；前 2 字节不参与判定"],
    ],
    [4.0, 6.2, 6.0],
)
cap = doc.add_paragraph()
set_paragraph_format(cap, before=4, after=10, line=1.05)
add_text(cap, "表 2  两串密钥的职责不同，不能互相替代", size=9, italic=True, color=GRAY)
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "从密码学强度看，这不是现代许可证。没有非对称签名，没有证书链，也没有在线票据。本机侧是短字节异或和局部比较。对上级汇报而言，这一点只说明历史产品把授权做得很轻；它不构成自行签发的依据。许可证是否有效，仍以 Moog 是否签发、合同是否覆盖该机器为准。")

h = doc.add_paragraph("分析依据与边界", style="Heading 1")
set_paragraph_format(h, before=14, after=8, keep_with_next=True)
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "上述结论来自对 2023 版安装器内部 fcsdll.dll 的静态反编译，主要函数为 getProductKey、checkSmarTESTKey，以及读取 MAC、逐字节异或、十六进制解析、4 字节比较这几个内部例程。安装脚本里能看到向导调用这些导出，并把结果写回安装页。TestExplorer.exe 字符串与导出中没有对应实现，因此不能把安装授权理解成软件每次启动都要验一次。")
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "尚未在本材料中覆盖的部分需要单独标明。第一，Moog 侧如何保存合同、如何选择前 2 字节、如何把签发记录与客户对应，安装器里看不到。第二，多网卡机器上最后一块网卡取决于 GetAdaptersInfo 的返回顺序，现场若与安装页显示不一致，应先核对当时选中的适配器，而不是先怀疑算法变了。第三，本文不讨论、也不提供把 Product Key 变换成可用 Activation Key 的操作路径。")

h = doc.add_paragraph("对后续工作的建议", style="Heading 1")
set_paragraph_format(h, before=14, after=8, keep_with_next=True)
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "若目标是让这台机器按原厂方式完成安装，仍应走签发流程：在安装向导记录本机 Product Key，连同计算机名、IP、MAC 提交给 Moog 或当时的供应商，使用对方返回的 Activation Key。安装页过不去时，先确认网卡是否与提交时一致，再核对 Activation Key 是否按 14 字符、连字符分段填写。不要用 TestExplorer 登录口令或 Windows 用户口令代替这一步。")
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=8, line=1.2, align="justify")
add_text(p, "若目标只是理解卡点，可以把问题收成一句：软件没有把完整许可证逻辑藏在 TestExplorer 里，而是把本机指纹计算和签发结果的局部核对放进了安装器插件。这解释了为什么有安装包、有旧口令仍然过不了授权页，也解释了为什么需要 Moog 那一封签发，而不是再向本机程序要一次密钥。")

h = doc.add_paragraph("附件说明", style="Heading 1")
set_paragraph_format(h, before=14, after=8, keep_with_next=True)
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=4, line=1.2, align="justify")
add_text(p, "分析对象：2023 版 AeroTEST / SmarTEST 安装包中的 fcsdll.dll。")
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=4, line=1.2, align="justify")
add_text(p, "对照程序：已安装的 TestExplorer.exe，用于确认运行时不含安装页那套导出。")
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=4, line=1.2, align="justify")
add_text(p, "方法：IDA 静态反编译导出函数及内部例程，结合安装脚本中的调用关系。")
p = doc.add_paragraph()
set_paragraph_format(p, before=0, after=0, line=1.2, align="justify")
add_text(p, "本文用途：向上级说明授权机制与职责边界。不作为密钥生成、补全或绕过许可证的操作手册。")

doc.save(out_path)
print("saved", out_path, "size", out_path.stat().st_size)
