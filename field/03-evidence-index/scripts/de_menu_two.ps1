param([string]$Prefix='t',[int]$X=164)
$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32V {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32V]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32V]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 150
  [U32V]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32V]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
ClickXY 400 150
Start-Sleep -Milliseconds 300
ClickXY $X 47
Start-Sleep -Milliseconds 400
Shot ($Prefix + '_afterClick')
[System.Windows.Forms.SendKeys]::SendWait('{DOWN}')
Start-Sleep -Milliseconds 700
Shot ($Prefix + '_afterDown')
[System.Windows.Forms.SendKeys]::SendWait('{ESC}')
'DONE' | Out-File "$out\$Prefix`_done.txt" -Encoding utf8
