import ctypes, subprocess, json
from ctypes import wintypes
from pathlib import Path
user32 = ctypes.windll.user32
gdi32 = ctypes.windll.gdi32
SW_RESTORE = 9
SW_SHOW = 5
PW_RENDERFULLCONTENT = 2
class RECT(ctypes.Structure):
    _fields_ = [('left', ctypes.c_long),('top', ctypes.c_long),('right', ctypes.c_long),('bottom', ctypes.c_long)]
user32.GetWindowRect.argtypes=[wintypes.HWND, ctypes.POINTER(RECT)]
user32.IsIconic.argtypes=[wintypes.HWND]; user32.IsIconic.restype=wintypes.BOOL
user32.ShowWindow.argtypes=[wintypes.HWND, ctypes.c_int]
user32.SetForegroundWindow.argtypes=[wintypes.HWND]
user32.IsWindowVisible.argtypes=[wintypes.HWND]; user32.IsWindowVisible.restype=wintypes.BOOL
user32.GetWindowTextW.argtypes=[wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
user32.GetWindowTextLengthW.argtypes=[wintypes.HWND]

EnumWindowsProc = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
found=[]
def cb(hwnd, lparam):
    if not user32.IsWindowVisible(hwnd): return True
    n=user32.GetWindowTextLengthW(hwnd)
    if n==0: return True
    buf=ctypes.create_unicode_buffer(n+1)
    user32.GetWindowTextW(hwnd, buf, n+1)
    title=buf.value
    r=RECT(); user32.GetWindowRect(hwnd, ctypes.byref(r))
    w,h=r.right-r.left, r.bottom-r.top
    if 'SmarTEST' in title or 'SmartBAR' in title or 'TestExplorer' in title:
        found.append((hwnd,title,w,h,user32.IsIconic(hwnd)))
    return True
user32.EnumWindows(EnumWindowsProc(cb), 0)
print('FOUND')
for item in found:
    print(item)

def grab(hwnd, path):
    user32.ShowWindow(hwnd, SW_RESTORE)
    user32.SetForegroundWindow(hwnd)
    import time; time.sleep(0.4)
    r=RECT(); user32.GetWindowRect(hwnd, ctypes.byref(r))
    w,h=max(1,r.right-r.left), max(1,r.bottom-r.top)
    hwndDC=user32.GetWindowDC(hwnd)
    mfcDC=gdi32.CreateCompatibleDC(hwndDC)
    bmp=gdi32.CreateCompatibleBitmap(hwndDC, w, h)
    gdi32.SelectObject(mfcDC, bmp)
    ok=user32.PrintWindow(hwnd, mfcDC, PW_RENDERFULLCONTENT)
    class BITMAPINFOHEADER(ctypes.Structure):
        _fields_=[('biSize', ctypes.c_uint32),('biWidth', ctypes.c_int32),('biHeight', ctypes.c_int32),('biPlanes', ctypes.c_uint16),('biBitCount', ctypes.c_uint16),('biCompression', ctypes.c_uint32),('biSizeImage', ctypes.c_uint32),('biXPelsPerMeter', ctypes.c_int32),('biYPelsPerMeter', ctypes.c_int32),('biClrUsed', ctypes.c_uint32),('biClrImportant', ctypes.c_uint32)]
    class BITMAPINFO(ctypes.Structure):
        _fields_=[('bmiHeader', BITMAPINFOHEADER),('bmiColors', ctypes.c_uint32*3)]
    bmi=BITMAPINFO(); bmi.bmiHeader.biSize=ctypes.sizeof(BITMAPINFOHEADER); bmi.bmiHeader.biWidth=w; bmi.bmiHeader.biHeight=-h; bmi.bmiHeader.biPlanes=1; bmi.bmiHeader.biBitCount=32
    buf=ctypes.create_string_buffer(w*h*4)
    gdi32.GetDIBits(mfcDC, bmp, 0, h, buf, ctypes.byref(bmi), 0)
    from PIL import Image
    img=Image.frombuffer('RGBA', (w,h), buf, 'raw', 'BGRA', 0, 1)
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print('saved', path, w, h, 'print', ok)
    gdi32.DeleteObject(bmp); gdi32.DeleteDC(mfcDC); user32.ReleaseDC(hwnd, hwndDC)

for hwnd,title,w,h,iconic in found:
    if 'SmartBAR' in title:
        grab(hwnd, r'C:\Users\Geng\Desktop\test\test\evidence\_session\03_after_node1_smartbar.png')
    elif title.startswith('TestExplorer'):
        grab(hwnd, r'C:\Users\Geng\Desktop\test\test\evidence\BR-SP-004\03_after_node1_testexplorer.png')
