param([string]$Name='fit',[int]$W=2020,[int]$H=1080)
$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32G {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h,int x,int y,int w,int ht,bool repaint);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
[U32G]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; New-Item -ItemType Directory -Force -Path $out | Out-Null
$p = Get-Process TestExplorer -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if(-not $p){ 'TE_NOT_FOUND' | Out-File "$out\$Name`_error.txt" -Encoding utf8; exit 1 }
$h = [IntPtr]$p.MainWindowHandle
[U32G]::MoveWindow($h,0,0,$W,$H,$true) | Out-Null
Start-Sleep -Milliseconds 1200
[U32G]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 600
$b=[System.Windows.Forms.SystemInformation]::VirtualScreen
$bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
$bmp.Save("$out\$Name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose();$bmp.Dispose()
('pid={0} screen={1}x{2}' -f $p.Id,$b.Width,$b.Height) | Out-File "$out\$Name`_rect.txt" -Encoding utf8
