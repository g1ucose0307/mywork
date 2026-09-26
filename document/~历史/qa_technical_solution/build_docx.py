from __future__ import annotations

import re
import unicodedata
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "document" / "SmarTEST重构技术方案初版.md"
OUTPUT = ROOT / "document" / "SmarTEST重构技术方案初版_V0.1.docx"
QA_DIR = ROOT / "document" / ".qa_technical_solution"
ARCH_IMAGE = QA_DIR / "architecture.png"
FLOW_IMAGE = QA_DIR / "control_flow.png"

PAGE_WIDTH_DXA = 12240
PAGE_HEIGHT_DXA = 15840
MARGIN_DXA = 1440
CONTENT_WIDTH_DXA = 9360
TABLE_INDENT_DXA = 120

NAVY = "17365D"
BLUE = "2E74B5"
DARK_BLUE = "1F4D78"
TEAL = "197278"
INK = "243447"
MUTED = "667085"
LIGHT = "F4F6F9"
LIGHT_BLUE = "E8EEF5"
BORDER = "C9D2DE"
WHITE = "FFFFFF"


def set_run_font(run, size=None, bold=None, color=None, italic=None):
    run.font.name = "Calibri"
    rpr = run._element.get_or_add_rPr()
    rfonts = rpr.rFonts
    if rfonts is None:
        rfonts = OxmlElement("w:rFonts")
        rpr.insert(0, rfonts)
    rfonts.set(qn("w:ascii"), "Calibri")
    rfonts.set(qn("w:hAnsi"), "Calibri")
    rfonts.set(qn("w:eastAsia"), "Microsoft YaHei")
    if size is not None:
        run.font.size = Pt(size)
    if bold is not None:
        run.bold = bold
    if italic is not None:
        run.italic = italic
    if color is not None:
        run.font.color.rgb = RGBColor.from_string(color)


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_margins(cell, top=80, start=120, bottom=80, end=120):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for tag, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{tag}"))
        if node is None:
            node = OxmlElement(f"w:{tag}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def set_table_borders(table, color=BORDER, size=6):
    tbl_pr = table._tbl.tblPr
    borders = tbl_pr.find(qn("w:tblBorders"))
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        tag = borders.find(qn(f"w:{edge}"))
        if tag is None:
            tag = OxmlElement(f"w:{edge}")
            borders.append(tag)
        tag.set(qn("w:val"), "single")
        tag.set(qn("w:sz"), str(size))
        tag.set(qn("w:space"), "0")
        tag.set(qn("w:color"), color)


def set_table_geometry(table, widths):
    tbl = table._tbl
    tbl_pr = tbl.tblPr
    table.autofit = False
    table.alignment = WD_TABLE_ALIGNMENT.LEFT

    tbl_w = tbl_pr.find(qn("w:tblW"))
    if tbl_w is None:
        tbl_w = OxmlElement("w:tblW")
        tbl_pr.append(tbl_w)
    tbl_w.set(qn("w:w"), str(sum(widths)))
    tbl_w.set(qn("w:type"), "dxa")

    tbl_ind = tbl_pr.find(qn("w:tblInd"))
    if tbl_ind is None:
        tbl_ind = OxmlElement("w:tblInd")
        tbl_pr.append(tbl_ind)
    tbl_ind.set(qn("w:w"), str(TABLE_INDENT_DXA))
    tbl_ind.set(qn("w:type"), "dxa")

    layout = tbl_pr.find(qn("w:tblLayout"))
    if layout is None:
        layout = OxmlElement("w:tblLayout")
        tbl_pr.append(layout)
    layout.set(qn("w:type"), "fixed")

    grid = tbl.tblGrid
    for child in list(grid):
        grid.remove(child)
    for width in widths:
        col = OxmlElement("w:gridCol")
        col.set(qn("w:w"), str(width))
        grid.append(col)

    for row in table.rows:
        for idx, cell in enumerate(row.cells):
            width = widths[min(idx, len(widths) - 1)]
            tc_pr = cell._tc.get_or_add_tcPr()
            tc_w = tc_pr.find(qn("w:tcW"))
            if tc_w is None:
                tc_w = OxmlElement("w:tcW")
                tc_pr.append(tc_w)
            tc_w.set(qn("w:w"), str(width))
            tc_w.set(qn("w:type"), "dxa")
            cell.width = Inches(width / 1440)


def repeat_table_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)


def prevent_row_split(row):
    tr_pr = row._tr.get_or_add_trPr()
    cant_split = OxmlElement("w:cantSplit")
    tr_pr.append(cant_split)


def add_field(paragraph, instruction, display=""):
    begin_run = paragraph.add_run()
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    begin_run._r.append(begin)

    instr_run = paragraph.add_run()
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = instruction
    instr_run._r.append(instr)

    separate_run = paragraph.add_run()
    separate = OxmlElement("w:fldChar")
    separate.set(qn("w:fldCharType"), "separate")
    separate_run._r.append(separate)

    if display:
        display_run = paragraph.add_run(display)
        set_run_font(display_run, size=10, color=MUTED)

    end_run = paragraph.add_run()
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    end_run._r.append(end)


def set_alt_text(picture_run, title, description):
    inline = picture_run._r.xpath(".//wp:inline")
    if not inline:
        return
    doc_pr = inline[0].find(qn("wp:docPr"))
    if doc_pr is not None:
        doc_pr.set("name", title)
        doc_pr.set("descr", description)


def configure_page(section):
    section.page_width = Inches(8.5)
    section.page_height = Inches(11)
    section.top_margin = Inches(1)
    section.right_margin = Inches(1)
    section.bottom_margin = Inches(1)
    section.left_margin = Inches(1)
    section.header_distance = Inches(0.492)
    section.footer_distance = Inches(0.492)
    section.different_first_page_header_footer = True


def configure_styles(doc):
    styles = doc.styles

    normal = styles["Normal"]
    normal.font.name = "Calibri"
    normal.font.size = Pt(11)
    normal.font.color.rgb = RGBColor.from_string(INK)
    normal._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    normal._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    normal._element.rPr.rFonts.set(qn("w:eastAsia"), "Microsoft YaHei")
    normal.paragraph_format.space_before = Pt(0)
    normal.paragraph_format.space_after = Pt(8)
    normal.paragraph_format.line_spacing = 1.333

    for style_name, size, color, before, after in (
        ("Title", 28, NAVY, 0, 8),
        ("Subtitle", 14, MUTED, 0, 16),
        ("Heading 1", 16, BLUE, 18, 10),
        ("Heading 2", 13, BLUE, 12, 6),
        ("Heading 3", 12, DARK_BLUE, 8, 4),
    ):
        style = styles[style_name]
        style.font.name = "Calibri"
        style.font.size = Pt(size)
        style.font.bold = style_name != "Subtitle"
        style.font.color.rgb = RGBColor.from_string(color)
        style._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
        style._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
        style._element.rPr.rFonts.set(qn("w:eastAsia"), "Microsoft YaHei")
        style.paragraph_format.space_before = Pt(before)
        style.paragraph_format.space_after = Pt(after)
        style.paragraph_format.keep_with_next = True
        style.paragraph_format.keep_together = True

    caption = styles["Caption"]
    caption.font.name = "Calibri"
    caption.font.size = Pt(9)
    caption.font.color.rgb = RGBColor.from_string(MUTED)
    caption._element.rPr.rFonts.set(qn("w:eastAsia"), "Microsoft YaHei")
    caption.paragraph_format.space_before = Pt(4)
    caption.paragraph_format.space_after = Pt(8)


def create_numbering(doc):
    numbering = doc.part.numbering_part.element

    def add_abstract(abstract_id, kind):
        abstract = OxmlElement("w:abstractNum")
        abstract.set(qn("w:abstractNumId"), str(abstract_id))
        multi = OxmlElement("w:multiLevelType")
        multi.set(qn("w:val"), "singleLevel")
        abstract.append(multi)
        lvl = OxmlElement("w:lvl")
        lvl.set(qn("w:ilvl"), "0")
        start = OxmlElement("w:start")
        start.set(qn("w:val"), "1")
        lvl.append(start)
        num_fmt = OxmlElement("w:numFmt")
        num_fmt.set(qn("w:val"), "bullet" if kind == "bullet" else "decimal")
        lvl.append(num_fmt)
        lvl_text = OxmlElement("w:lvlText")
        lvl_text.set(qn("w:val"), "•" if kind == "bullet" else "%1.")
        lvl.append(lvl_text)
        lvl_jc = OxmlElement("w:lvlJc")
        lvl_jc.set(qn("w:val"), "left")
        lvl.append(lvl_jc)
        p_pr = OxmlElement("w:pPr")
        tabs = OxmlElement("w:tabs")
        tab = OxmlElement("w:tab")
        tab.set(qn("w:val"), "num")
        tab.set(qn("w:pos"), "540")
        tabs.append(tab)
        p_pr.append(tabs)
        ind = OxmlElement("w:ind")
        ind.set(qn("w:left"), "540")
        ind.set(qn("w:hanging"), "280")
        p_pr.append(ind)
        spacing = OxmlElement("w:spacing")
        spacing.set(qn("w:after"), "80")
        spacing.set(qn("w:line"), "290")
        spacing.set(qn("w:lineRule"), "auto")
        p_pr.append(spacing)
        lvl.append(p_pr)
        r_pr = OxmlElement("w:rPr")
        r_fonts = OxmlElement("w:rFonts")
        r_fonts.set(qn("w:ascii"), "Calibri")
        r_fonts.set(qn("w:hAnsi"), "Calibri")
        r_fonts.set(qn("w:eastAsia"), "Microsoft YaHei")
        r_pr.append(r_fonts)
        lvl.append(r_pr)
        abstract.append(lvl)
        numbering.append(abstract)

    add_abstract(100, "bullet")
    add_abstract(101, "decimal")

    def add_num(num_id, abstract_id):
        num = OxmlElement("w:num")
        num.set(qn("w:numId"), str(num_id))
        ref = OxmlElement("w:abstractNumId")
        ref.set(qn("w:val"), str(abstract_id))
        num.append(ref)
        override = OxmlElement("w:lvlOverride")
        override.set(qn("w:ilvl"), "0")
        start_override = OxmlElement("w:startOverride")
        start_override.set(qn("w:val"), "1")
        override.append(start_override)
        num.append(override)
        numbering.append(num)

    add_num(1000, 100)
    add_num(1001, 101)
    return {"bullet": 1000, "decimal_abstract": 101, "next_num": 1100}


def add_number_instance(doc, state):
    num_id = state["next_num"]
    state["next_num"] += 1
    numbering = doc.part.numbering_part.element
    num = OxmlElement("w:num")
    num.set(qn("w:numId"), str(num_id))
    ref = OxmlElement("w:abstractNumId")
    ref.set(qn("w:val"), str(state["decimal_abstract"]))
    num.append(ref)
    override = OxmlElement("w:lvlOverride")
    override.set(qn("w:ilvl"), "0")
    start_override = OxmlElement("w:startOverride")
    start_override.set(qn("w:val"), "1")
    override.append(start_override)
    num.append(override)
    numbering.append(num)
    return num_id


def apply_num(paragraph, num_id):
    p_pr = paragraph._p.get_or_add_pPr()
    num_pr = p_pr.find(qn("w:numPr"))
    if num_pr is None:
        num_pr = OxmlElement("w:numPr")
        p_pr.append(num_pr)
    ilvl = OxmlElement("w:ilvl")
    ilvl.set(qn("w:val"), "0")
    num_id_el = OxmlElement("w:numId")
    num_id_el.set(qn("w:val"), str(num_id))
    num_pr.append(ilvl)
    num_pr.append(num_id_el)


def add_inline_runs(paragraph, text, size=None, color=None):
    pattern = re.compile(r"(`[^`]+`|\*\*[^*]+\*\*)")
    pos = 0
    for match in pattern.finditer(text):
        if match.start() > pos:
            run = paragraph.add_run(text[pos:match.start()])
            set_run_font(run, size=size, color=color)
        token = match.group(0)
        if token.startswith("`"):
            run = paragraph.add_run(token[1:-1])
            set_run_font(run, size=size or 10, color=DARK_BLUE)
            run.font.name = "Consolas"
            rpr = run._element.get_or_add_rPr()
            rpr.rFonts.set(qn("w:ascii"), "Consolas")
            rpr.rFonts.set(qn("w:hAnsi"), "Consolas")
        else:
            run = paragraph.add_run(token[2:-2])
            set_run_font(run, size=size, bold=True, color=color)
        pos = match.end()
    if pos < len(text):
        run = paragraph.add_run(text[pos:])
        set_run_font(run, size=size, color=color)


def weighted_text_length(text):
    total = 0.0
    for char in text:
        total += 1.8 if unicodedata.east_asian_width(char) in ("W", "F", "A") else 1.0
    return total


def compute_widths(rows):
    cols = len(rows[0])
    scores = []
    for idx in range(cols):
        values = [weighted_text_length(row[idx]) for row in rows if idx < len(row)]
        maximum = max(values) if values else 1
        average = sum(values) / max(len(values), 1)
        scores.append(max(5.0, min(48.0, maximum * 0.55 + average * 0.45)))

    min_widths = [900] * cols
    if cols == 2:
        min_widths = [1800, 3600]
    elif cols == 3:
        min_widths = [900, 2400, 2400]
    elif cols == 4:
        min_widths = [850, 1250, 3500, 1200]

    remaining = CONTENT_WIDTH_DXA - sum(min_widths)
    score_sum = sum(scores)
    widths = [min_widths[i] + int(remaining * scores[i] / score_sum) for i in range(cols)]
    widths[-1] += CONTENT_WIDTH_DXA - sum(widths)
    return widths


def add_table(doc, rows):
    table = doc.add_table(rows=len(rows), cols=len(rows[0]))
    table.style = "Table Grid"
    widths = compute_widths(rows)
    set_table_geometry(table, widths)
    set_table_borders(table)

    for row_idx, row_data in enumerate(rows):
        row = table.rows[row_idx]
        prevent_row_split(row)
        if row_idx == 0:
            repeat_table_header(row)
        for col_idx, value in enumerate(row_data):
            cell = row.cells[col_idx]
            set_cell_margins(cell)
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            if row_idx == 0:
                set_cell_shading(cell, LIGHT)
            p = cell.paragraphs[0]
            p.paragraph_format.space_before = Pt(0)
            p.paragraph_format.space_after = Pt(2)
            p.paragraph_format.line_spacing = 1.12
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER if row_idx == 0 else WD_ALIGN_PARAGRAPH.LEFT
            add_inline_runs(p, value, size=8.7, color=NAVY if row_idx == 0 else INK)
            if row_idx == 0:
                for run in p.runs:
                    run.bold = True

    after = doc.add_paragraph()
    after.paragraph_format.space_after = Pt(1)
    after.paragraph_format.line_spacing = 0.5


def add_toc(doc):
    heading = doc.add_paragraph("目录", style="Heading 1")
    heading.paragraph_format.space_before = Pt(0)
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(6)
    add_field(p, 'TOC \\o "1-3" \\h \\z \\u', "请在 Word 中更新目录域")


def setup_header_footer(section):
    header = section.header
    header.is_linked_to_previous = False
    hp = header.paragraphs[0]
    hp.clear()
    hp.paragraph_format.space_after = Pt(0)
    hp.paragraph_format.tab_stops.add_tab_stop(Inches(6.5))
    left = hp.add_run("SmarTEST 软件重构项目")
    set_run_font(left, size=8.5, bold=True, color=MUTED)
    hp.add_run("\t")
    right = hp.add_run("技术方案（初版）")
    set_run_font(right, size=8.5, color=MUTED)

    footer = section.footer
    footer.is_linked_to_previous = False
    fp = footer.paragraphs[0]
    fp.clear()
    fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
    fp.paragraph_format.space_before = Pt(0)
    prefix = fp.add_run("SMT-TDS-001  |  V0.1  |  第 ")
    set_run_font(prefix, size=8.5, color=MUTED)
    add_field(fp, "PAGE", "1")
    middle = fp.add_run(" 页 / 共 ")
    set_run_font(middle, size=8.5, color=MUTED)
    add_field(fp, "NUMPAGES", "1")
    suffix = fp.add_run(" 页")
    set_run_font(suffix, size=8.5, color=MUTED)

    first_footer = section.first_page_footer
    ffp = first_footer.paragraphs[0]
    ffp.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = ffp.add_run("甲方初审稿  |  2026-07-30")
    set_run_font(run, size=9, color=MUTED)


def add_cover(doc):
    for _ in range(3):
        p = doc.add_paragraph()
        p.paragraph_format.space_after = Pt(18)

    kicker = doc.add_paragraph()
    kicker.alignment = WD_ALIGN_PARAGRAPH.CENTER
    kicker.paragraph_format.space_after = Pt(18)
    run = kicker.add_run("SMARTEST SOFTWARE REENGINEERING")
    set_run_font(run, size=10, bold=True, color=TEAL)

    title = doc.add_paragraph(style="Title")
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    title.paragraph_format.space_after = Pt(8)
    run = title.add_run("SmarTEST 软件重构项目")
    set_run_font(run, size=28, bold=True, color=NAVY)

    subtitle = doc.add_paragraph(style="Subtitle")
    subtitle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    subtitle.paragraph_format.space_after = Pt(28)
    run = subtitle.add_run("技术方案（初版）")
    set_run_font(run, size=17, color=DARK_BLUE)

    lead = doc.add_paragraph()
    lead.alignment = WD_ALIGN_PARAGRAPH.CENTER
    lead.paragraph_format.space_after = Pt(34)
    run = lead.add_run("模块化多进程 · 设备通信隔离 · 同源双平台 · 旧数据单向迁移")
    set_run_font(run, size=10.5, color=MUTED)

    rows = [
        ["文档编号", "SMT-TDS-001"],
        ["文档版本", "V0.1"],
        ["文档状态", "甲方初审稿"],
        ["编制日期", "2026-07-30"],
        ["适用平台", "Windows 10/11 x86_64、银河麒麟 V10 SP1 x86_64"],
    ]
    table = doc.add_table(rows=len(rows), cols=2)
    table.style = "Table Grid"
    set_table_geometry(table, [2000, 7360])
    set_table_borders(table, color="D8E0EA", size=5)
    for i, row in enumerate(rows):
        for j, value in enumerate(row):
            cell = table.rows[i].cells[j]
            set_cell_margins(cell, top=110, bottom=110, start=150, end=150)
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            if j == 0:
                set_cell_shading(cell, LIGHT_BLUE)
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER if j == 0 else WD_ALIGN_PARAGRAPH.LEFT
            run = p.add_run(value)
            set_run_font(run, size=10, bold=j == 0, color=NAVY if j == 0 else INK)

    doc.add_page_break()


def font_path(bold=False):
    candidates = [
        Path("C:/Windows/Fonts/msyhbd.ttc" if bold else "C:/Windows/Fonts/msyh.ttc"),
        Path("C:/Windows/Fonts/simhei.ttf" if bold else "C:/Windows/Fonts/simsun.ttc"),
    ]
    for candidate in candidates:
        if candidate.exists():
            return str(candidate)
    return None


def pil_font(size, bold=False):
    path = font_path(bold)
    if path:
        return ImageFont.truetype(path, size=size)
    return ImageFont.load_default()


def draw_wrapped(draw, box, text, font, fill, spacing=8, align="center"):
    x1, y1, x2, y2 = box
    max_width = x2 - x1 - 30
    lines = []
    current = ""
    for char in text:
        test = current + char
        if draw.textbbox((0, 0), test, font=font)[2] <= max_width:
            current = test
        else:
            lines.append(current)
            current = char
    if current:
        lines.append(current)
    heights = [draw.textbbox((0, 0), line, font=font)[3] for line in lines]
    total_h = sum(heights) + spacing * max(0, len(lines) - 1)
    y = y1 + (y2 - y1 - total_h) / 2
    for line, h in zip(lines, heights):
        bbox = draw.textbbox((0, 0), line, font=font)
        width = bbox[2] - bbox[0]
        x = x1 + (x2 - x1 - width) / 2 if align == "center" else x1 + 15
        draw.text((x, y), line, font=font, fill=fill)
        y += h + spacing


def draw_box(draw, box, text, fill, outline=NAVY, text_fill=WHITE, font=None):
    x1, y1, x2, y2 = box
    draw.rounded_rectangle((x1 + 5, y1 + 7, x2 + 5, y2 + 7), radius=14, fill="#D8E0EA")
    draw.rounded_rectangle(box, radius=14, fill=f"#{fill}", outline=f"#{outline}", width=3)
    draw_wrapped(draw, box, text, font or pil_font(31, True), f"#{text_fill}")


def draw_arrow(draw, start, end, color="#6B7A90", width=5):
    draw.line((start, end), fill=color, width=width)
    sx, sy = start
    ex, ey = end
    if abs(ex - sx) > abs(ey - sy):
        direction = 1 if ex > sx else -1
        pts = [(ex, ey), (ex - 16 * direction, ey - 10), (ex - 16 * direction, ey + 10)]
    else:
        direction = 1 if ey > sy else -1
        pts = [(ex, ey), (ex - 10, ey - 16 * direction), (ex + 10, ey - 16 * direction)]
    draw.polygon(pts, fill=color)


def draw_architecture():
    image = Image.new("RGB", (1800, 980), "white")
    draw = ImageDraw.Draw(image)
    font = pil_font(31, True)
    small = pil_font(23, False)
    label = pil_font(24, True)

    desktop = (600, 45, 1200, 165)
    host = (80, 300, 430, 440)
    gateway = (500, 300, 850, 440)
    data = (920, 300, 1270, 440)
    platform = (1340, 300, 1690, 440)
    database = (930, 680, 1205, 810)
    files = (1270, 680, 1545, 810)
    rtfe = (340, 680, 690, 825)
    boot = (30, 680, 280, 825)

    draw_box(draw, desktop, "SmarTEST Desktop\nQt 桌面客户端", NAVY, font=font)
    draw_box(draw, host, "Test Host Service\n业务编排与状态机", BLUE, font=font)
    draw_box(draw, gateway, "Device Gateway\nRTFE 协议与会话", TEAL, font=font)
    draw_box(draw, data, "Data Service\n数据与任务", "466A8B", font=font)
    draw_box(draw, platform, "Platform Service\n权限·审计·配置", "485B74", font=font)
    draw_box(draw, database, "中央业务数据库", LIGHT_BLUE, text_fill=NAVY, font=font)
    draw_box(draw, files, "采样与资源存储", LIGHT, text_fill=NAVY, font=font)
    draw_box(draw, rtfe, "RTFE / 仿真器 / 板卡", "7A5A00", font=font)
    draw_box(draw, boot, "Device Boot Service", "6B7280", font=font)

    for x in (255, 675, 1095, 1515):
        draw_arrow(draw, (900, 165), (x, 300))
    draw.text((825, 215), "上位机内部接口", font=label, fill="#4B5B70")

    draw_arrow(draw, (500, 370), (430, 370))
    draw_arrow(draw, (1095, 440), (1065, 680))
    draw_arrow(draw, (1170, 440), (1405, 680))
    draw_arrow(draw, (675, 440), (515, 680))
    draw_arrow(draw, (280, 750), (340, 750))
    draw.text((490, 555), "RTFE 私有 UDP 协议", font=label, fill="#7A5A00")
    draw.text((954, 620), "统一数据访问", font=small, fill="#4B5B70")
    image.save(ARCH_IMAGE, quality=95)


def draw_control_flow():
    image = Image.new("RGB", (1800, 410), "white")
    draw = ImageDraw.Draw(image)
    font = pil_font(25, True)
    label = pil_font(20, False)
    boxes = [
        ("操作员\n业务命令", NAVY),
        ("身份与权限\n重新校验", BLUE),
        ("Host 状态机\n安全前置检查", "355C7D"),
        ("Device Gateway\n协议转换与会话", TEAL),
        ("RTFE 执行\n返回确认与状态", "7A5A00"),
        ("状态确认\n审计与界面反馈", "485B74"),
    ]
    width = 245
    gap = 48
    start_x = 35
    y1, y2 = 95, 250
    coords = []
    for idx, (text, fill) in enumerate(boxes):
        x1 = start_x + idx * (width + gap)
        box = (x1, y1, x1 + width, y2)
        coords.append(box)
        draw_box(draw, box, text, fill, font=font)
        if idx > 0:
            prev = coords[idx - 1]
            draw_arrow(draw, (prev[2] + 5, (y1 + y2) // 2), (box[0] - 8, (y1 + y2) // 2))
    draw.text((55, 310), "原则：未经有效反馈不显示成功；断线或状态不确定时不自动重放危险命令。", font=label, fill="#4B5B70")
    image.save(FLOW_IMAGE, quality=95)


def add_figure(doc, path, caption, alt):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(4)
    p.paragraph_format.space_after = Pt(0)
    run = p.add_run()
    run.add_picture(str(path), width=Inches(6.25))
    set_alt_text(run, caption, alt)
    cap = doc.add_paragraph(caption, style="Caption")
    cap.alignment = WD_ALIGN_PARAGRAPH.CENTER


def parse_table(lines, start):
    rows = []
    idx = start
    while idx < len(lines) and lines[idx].strip().startswith("|"):
        parts = [part.strip() for part in lines[idx].strip().strip("|").split("|")]
        rows.append(parts)
        idx += 1
    if len(rows) >= 2 and all(re.fullmatch(r":?-{3,}:?", value.replace(" ", "")) for value in rows[1]):
        rows.pop(1)
    return rows, idx


def build_document():
    QA_DIR.mkdir(parents=True, exist_ok=True)
    draw_architecture()
    draw_control_flow()

    doc = Document()
    section = doc.sections[0]
    configure_page(section)
    setup_header_footer(section)
    configure_styles(doc)
    numbering_state = create_numbering(doc)

    doc.core_properties.title = "SmarTEST 软件重构项目技术方案（初版）"
    doc.core_properties.subject = "SmarTEST 整套软件跨平台重构初步技术方案"
    doc.core_properties.author = "项目组"
    doc.core_properties.keywords = "SmarTEST, 软件重构, Qt, C++, RTFE, 技术方案"
    doc.core_properties.comments = "V0.1 甲方初审稿"

    add_cover(doc)

    lines = SOURCE.read_text(encoding="utf-8").splitlines()
    start = next(i for i, line in enumerate(lines) if line.startswith("## 文档修订记录"))
    lines = lines[start:]

    toc_added = False
    previous_kind = None
    decimal_num_id = None
    i = 0
    while i < len(lines):
        raw = lines[i]
        line = raw.strip()

        if not line:
            previous_kind = None
            i += 1
            continue

        if line == "<!-- PAGEBREAK -->":
            doc.add_page_break()
            previous_kind = None
            i += 1
            continue

        if line == "<!-- ARCH_DIAGRAM -->":
            add_figure(
                doc,
                ARCH_IMAGE,
                "图 1  SmarTEST 重构总体技术架构",
                "SmarTEST Desktop 通过内部接口访问 Host、Device Gateway、Data Service 和 Platform Service，Device Gateway 通过私有 UDP 协议连接 RTFE。",
            )
            i += 1
            continue

        if line == "<!-- CONTROL_FLOW_DIAGRAM -->":
            add_figure(
                doc,
                FLOW_IMAGE,
                "图 2  高风险控制命令处理链路",
                "命令依次经过身份权限校验、Host 状态机安全检查、Device Gateway 协议转换、RTFE 执行反馈和审计界面确认。",
            )
            i += 1
            continue

        if line.startswith("## "):
            if not toc_added and re.match(r"## 1\.", line):
                doc.add_page_break()
                add_toc(doc)
                doc.add_page_break()
                toc_added = True
            doc.add_paragraph(line[3:], style="Heading 1")
            previous_kind = "heading"
            i += 1
            continue

        if line.startswith("### "):
            doc.add_paragraph(line[4:], style="Heading 2")
            previous_kind = "heading"
            i += 1
            continue

        if line.startswith("#### "):
            doc.add_paragraph(line[5:], style="Heading 3")
            previous_kind = "heading"
            i += 1
            continue

        if line.startswith("|") and i + 1 < len(lines) and lines[i + 1].strip().startswith("|"):
            rows, i = parse_table(lines, i)
            add_table(doc, rows)
            previous_kind = "table"
            continue

        bullet_match = re.match(r"^-\s+(.*)$", line)
        if bullet_match:
            p = doc.add_paragraph()
            p.paragraph_format.space_after = Pt(4)
            p.paragraph_format.line_spacing = 1.208
            apply_num(p, numbering_state["bullet"])
            add_inline_runs(p, bullet_match.group(1))
            previous_kind = "bullet"
            i += 1
            continue

        number_match = re.match(r"^\d+\.\s+(.*)$", line)
        if number_match:
            if previous_kind != "number":
                decimal_num_id = add_number_instance(doc, numbering_state)
            p = doc.add_paragraph()
            p.paragraph_format.space_after = Pt(4)
            p.paragraph_format.line_spacing = 1.208
            apply_num(p, decimal_num_id)
            add_inline_runs(p, number_match.group(1))
            previous_kind = "number"
            i += 1
            continue

        if line.startswith("> "):
            p = doc.add_paragraph()
            p.paragraph_format.left_indent = Inches(0.18)
            p.paragraph_format.right_indent = Inches(0.08)
            p.paragraph_format.space_before = Pt(4)
            p.paragraph_format.space_after = Pt(8)
            p_pr = p._p.get_or_add_pPr()
            shd = OxmlElement("w:shd")
            shd.set(qn("w:fill"), LIGHT)
            p_pr.append(shd)
            add_inline_runs(p, line[2:])
            previous_kind = "quote"
            i += 1
            continue

        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
        p.paragraph_format.widow_control = True
        add_inline_runs(p, line)
        previous_kind = "paragraph"
        i += 1

    settings = doc.settings._element
    update = settings.find(qn("w:updateFields"))
    if update is None:
        update = OxmlElement("w:updateFields")
        settings.append(update)
    update.set(qn("w:val"), "true")

    doc.save(OUTPUT)
    print(OUTPUT)


if __name__ == "__main__":
    build_document()
