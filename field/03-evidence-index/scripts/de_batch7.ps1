$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32R {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32R]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32R]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 180
  [U32R]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 50
  [U32R]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
$keys=@(@('b7_uiv102_menu-component','c'),@('b7_uiv102_menu-view','v'),@('b7_uiv102_menu-tools','t'),@('b7_uiv102_menu-window','w'),@('b7_uiv102_menu-network','n'),@('b7_uiv102_menu-help','h'))
foreach($m in $keys){
  ClickXY 400 150
  Start-Sleep -Milliseconds 250
  [System.Windows.Forms.SendKeys]::SendWait('%'+$m[1])
  Start-Sleep -Milliseconds 900
  Shot $m[0]
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
  Start-Sleep -Milliseconds 400
}
'BATCH7_DONE' | Out-File "$out\b7_done.txt" -Encoding utf8
