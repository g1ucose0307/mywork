$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32U {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32U]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32U]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 150
  [U32U]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 50
  [U32U]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 250
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
}
ClickXY 700 15
Start-Sleep -Milliseconds 300
$menus=@(@('b10_uiv102_menu-component',0),@('b10_uiv102_menu-view',1),@('b10_uiv102_menu-tools',2),@('b10_uiv102_menu-window',3),@('b10_uiv102_menu-network',4),@('b10_uiv102_menu-help',5))
foreach($m in $menus){
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}{ESC}')
  Start-Sleep -Milliseconds 300
  [System.Windows.Forms.SendKeys]::SendWait('{F10}')
  Start-Sleep -Milliseconds 300
  for($i=0;$i -lt 6;$i++){ [System.Windows.Forms.SendKeys]::SendWait('{LEFT}'); Start-Sleep -Milliseconds 90 }
  for($i=0;$i -lt $m[1];$i++){ [System.Windows.Forms.SendKeys]::SendWait('{RIGHT}'); Start-Sleep -Milliseconds 90 }
  [System.Windows.Forms.SendKeys]::SendWait('{DOWN}')
  Start-Sleep -Milliseconds 800
  Shot $m[0]
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}{ESC}')
  Start-Sleep -Milliseconds 400
}
'BATCH10_DONE' | Out-File "$out\b10_done.txt" -Encoding utf8
