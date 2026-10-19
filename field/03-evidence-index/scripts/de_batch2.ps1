$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32N {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32N]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
[U32N]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 600
function ClickXY([int]$x,[int]$y){
  [U32N]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 250
  [U32N]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32N]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 300
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
}
# 清掉遗留告警框
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 400
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 400
# 六个菜单（坐标）
$menus=@(@('b2_uiv102_menu-component',65),@('b2_uiv102_menu-view',154),@('b2_uiv102_menu-tools',211),@('b2_uiv102_menu-window',275),@('b2_uiv102_menu-network',357),@('b2_uiv102_menu-help',429))
foreach($m in $menus){
  ClickXY $m[1] 47
  Start-Sleep -Milliseconds 900
  Shot $m[0]
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
  Start-Sleep -Milliseconds 600
}
# Select RTFE 页（新盘状态）
ClickXY 69 474
Start-Sleep -Milliseconds 4000
Shot 'b2_select_rtfe_freshdisk'
'BATCH2_DONE' | Out-File "$out\b2_done.txt" -Encoding utf8
