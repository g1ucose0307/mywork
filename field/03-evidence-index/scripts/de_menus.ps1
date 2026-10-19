$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32M {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
[U32M]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
function Shot($name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
}
[U32M]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 800
$keys=@('c','v','t','w','n','h')
foreach($k in $keys){
  [System.Windows.Forms.SendKeys]::SendWait('%'+$k)
  Start-Sleep -Milliseconds 900
  Shot ("b1_menu_"+$k)
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
  Start-Sleep -Milliseconds 600
}
'MENUS_DONE' | Out-File "$out\b1_menus_done.txt" -Encoding utf8
