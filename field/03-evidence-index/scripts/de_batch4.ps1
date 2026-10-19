$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32P {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32P]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
[U32P]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 600
function ClickXY([int]$x,[int]$y){
  [U32P]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32P]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32P]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 350
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
}
# 关闭遗留告警框（OK 在物理 (983,662)）
ClickXY 983 662
Start-Sleep -Milliseconds 700
$menus=@(@('b4_uiv102_menu-component',65),@('b4_uiv102_menu-view',123),@('b4_uiv102_menu-tools',164),@('b4_uiv102_menu-window',217),@('b4_uiv102_menu-network',281),@('b4_uiv102_menu-help',332))
foreach($m in $menus){
  ClickXY 400 150          # 中性区域：激活主窗口
  ClickXY $m[1] 40         # 点击菜单
  Start-Sleep -Milliseconds 800
  Shot $m[0]
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
  Start-Sleep -Milliseconds 500
}
'BATCH4_DONE' | Out-File "$out\b4_done.txt" -Encoding utf8
