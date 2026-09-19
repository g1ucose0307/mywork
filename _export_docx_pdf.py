import os
import sys
import time
from pathlib import Path

import pythoncom
import win32com.client as win32
from win32com.client import constants

docx = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup")
matches = list(docx.glob("SmarTEST*.docx"))
if not matches:
    raise SystemExit("docx not found")
src = matches[0]
out_dir = Path(r"C:\Users\yyy\orca\workspaces\DE\hack_setup\_doc_render")
out_dir.mkdir(exist_ok=True)
pdf = out_dir / "report.pdf"
if pdf.exists():
    pdf.unlink()

pythoncom.CoInitialize()
word = None
doc = None
try:
    word = win32.DispatchEx("Word.Application")
    word.Visible = False
    word.DisplayAlerts = 0
    word.AutomationSecurity = 3  # msoAutomationSecurityForceDisable
    abs_src = str(src.resolve())
    abs_pdf = str(pdf.resolve())
    print("opening", abs_src, flush=True)
    doc = word.Documents.Open(
        FileName=abs_src,
        ConfirmConversions=False,
        ReadOnly=True,
        AddToRecentFiles=False,
        Visible=False,
    )
    print("opened, pages", int(doc.ComputeStatistics(2)), flush=True)
    # 17 = wdFormatPDF
    doc.SaveAs2(abs_pdf, FileFormat=17)
    print("saved", abs_pdf, "size", os.path.getsize(abs_pdf), flush=True)
finally:
    if doc is not None:
        doc.Close(False)
    if word is not None:
        word.Quit()
    pythoncom.CoUninitialize()
