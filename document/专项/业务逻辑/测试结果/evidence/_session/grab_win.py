import ctypes, os, sys
from ctypes import wintypes
from pathlib import Path
user32 = ctypes.windll.user32
gdi32 = ctypes.windll.gdi32
PW_RENDERFULLCONTENT = 2
class RECT(ctypes.Structure):
    _fields_ = [('left', ctypes.c_long),('top', ctypes.c_long),('right', ctypes.c_long),('bottom', ctypes.c_long)]
user32.GetWindowRect.argtypes = [wintypes.HWND, ctypes.POINTER(RECT)]
user32.PrintWindow.argtypes = [wintypes.HWND, wintypes.HDC, wintypes.UINT]
user32.PrintWindow.restype = wintypes.BOOL

def grab(hwnd, path):
    r = RECT()
    user32.GetWindowRect(hwnd, ctypes.byref(r))
    w, h = r.right-r.left, r.bottom-r.top
    hwndDC = user32.GetWindowDC(hwnd)
    mfcDC = gdi32.CreateCompatibleDC(hwndDC)
    bmp = gdi32.CreateCompatibleBitmap(hwndDC, w, h)
    gdi32.SelectObject(mfcDC, bmp)
    user32.PrintWindow(hwnd, mfcDC, PW_RENDERFULLCONTENT)
    # BITMAPINFOHEADER
    class BITMAPINFOHEADER(ctypes.Structure):
        _fields_ = [('biSize', ctypes.c_uint32),('biWidth', ctypes.c_int32),('biHeight', ctypes.c_int32),('biPlanes', ctypes.c_uint16),('biBitCount', ctypes.c_uint16),('biCompression', ctypes.c_uint32),('biSizeImage', ctypes.c_uint32),('biXPelsPerMeter', ctypes.c_int32),('biYPelsPerMeter', ctypes.c_int32),('biClrUsed', ctypes.c_uint32),('biClrImportant', ctypes.c_uint32)]
    class BITMAPINFO(ctypes.Structure):
        _fields_ = [('bmiHeader', BITMAPINFOHEADER),('bmiColors', ctypes.c_uint32*3)]
    bmi = BITMAPINFO()
    bmi.bmiHeader.biSize = ctypes.sizeof(BITMAPINFOHEADER)
    bmi.bmiHeader.biWidth = w
    bmi.bmiHeader.biHeight = -h
    bmi.bmiHeader.biPlanes = 1
    bmi.bmiHeader.biBitCount = 32
    buf = ctypes.create_string_buffer(w*h*4)
    gdi32.GetDIBits(mfcDC, bmp, 0, h, buf, ctypes.byref(bmi), 0)
    try:
        from PIL import Image
        img = Image.frombuffer('RGBA', (w,h), buf, 'raw', 'BGRA', 0, 1)
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        img.save(path)
        print('saved', path, w, h)
    finally:
        gdi32.DeleteObject(bmp); gdi32.DeleteDC(mfcDC); user32.ReleaseDC(hwnd, hwndDC)

import subprocess, json
# get hwnds via powershell
ps = r"Get-Process TestExplorer | Select-Object Id,MainWindowTitle,MainWindowHandle | ConvertTo-Json"
raw = subprocess.check_output(['powershell','-NoProfile','-Command', ps], text=True)
print(raw)
import json as J
items = J.loads(raw)
if isinstance(items, dict): items=[items]
for it in items:
    title = it.get('MainWindowTitle') or ''
    hwnd = int(it['MainWindowHandle'])
    if 'SmartBAR' in title:
        grab(hwnd, r'C:\Users\Geng\Desktop\test\test\evidence\_session\03_after_node1_smartbar.png')
    elif 'TestExplorer' in title:
        grab(hwnd, r'C:\Users\Geng\Desktop\test\test\evidence\BR-SP-004\03_after_node1_testexplorer.png')
