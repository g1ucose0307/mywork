$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32S {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32S]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32S]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 180
  [U32S]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 50
  [U32S]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
$menus=@(@('b8_uiv102_menu-component',65),@('b8_uiv102_menu-view',123),@('b8_uiv102_menu-tools',164),@('b8_uiv102_menu-window',217),@('b8_uiv102_menu-network',281),@('b8_uiv102_menu-help',332))
foreach($m in $menus){
  ClickXY 700 15     # 标题栏：激活主窗口
  ClickXY $m[1] 47   # 菜单
  Start-Sleep -Milliseconds 800
  Shot $m[0]
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
  Start-Sleep -Milliseconds 500
}
'BATCH8_DONE' | Out-File "$out\b8_done.txt" -Encoding utf8
