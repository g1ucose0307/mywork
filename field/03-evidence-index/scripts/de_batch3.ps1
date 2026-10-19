$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32O {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32O]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
[U32O]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 600
function ClickXY([int]$x,[int]$y){
  [U32O]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 250
  [U32O]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32O]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 400
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
}
# 关闭遗留告警框（点 OK）
ClickXY 983 865
Start-Sleep -Milliseconds 600
$menus=@(@('b3_uiv102_menu-component',65),@('b3_uiv102_menu-view',123),@('b3_uiv102_menu-tools',164),@('b3_uiv102_menu-window',217),@('b3_uiv102_menu-network',281),@('b3_uiv102_menu-help',332))
foreach($m in $menus){
  ClickXY $m[1] 40
  Start-Sleep -Milliseconds 800
  Shot $m[0]
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
  Start-Sleep -Milliseconds 500
}
'BATCH3_DONE' | Out-File "$out\b3_done.txt" -Encoding utf8
