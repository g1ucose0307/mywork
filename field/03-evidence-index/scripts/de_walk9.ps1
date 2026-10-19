$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32W9 {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32W9]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function ClickXY([int]$x,[int]$y){
  [U32W9]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32W9]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32W9]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 320
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height); $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$shot\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $w=1600; $h=[int]($b.Height*$w/$b.Width); $small=New-Object System.Drawing.Bitmap($w,$h)
  $g2=[System.Drawing.Graphics]::FromImage($small); $g2.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g2.DrawImage($bmp,0,0,$w,$h); $small.Save("$shot\$name`_small.jpg",[System.Drawing.Imaging.ImageFormat]::Jpeg)
  $g.Dispose();$bmp.Dispose();$g2.Dispose();$small.Dispose()
}
$ae=[System.Windows.Automation.AutomationElement]
$p=Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
$win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
$script:log=@()
function FindById([string]$aid){
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::AutomationIdProperty,$aid)
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c)
}
function ClickEl($e){ if($e){ $r=$e.Current.BoundingRectangle; ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 800; return $true } return $false }
# 1) 向导是否还开着
$nameBox=FindById '1047'
if(-not $nameBox){ $script:log += 'wizard NOT OPEN - abort'; $script:log | Out-File "$out\w9_log.txt" -Encoding utf8; exit }
$script:log += ('name field still = [' + $nameBox.Current.Name + ']')
# 2) 尝试选择 Static
$ok=$false
foreach($y in @(728,722,735,715)){
  $dd=FindById '1048'
  if(-not $dd){ $script:log += 'dropdown not found'; break }
  ClickEl $dd | Out-Null; Start-Sleep -Milliseconds 800
  ClickXY 1500 $y; Start-Sleep -Milliseconds 900
  $src=FindById '1050'
  if($src){ $script:log += ('try y=' + $y + ' -> src=[' + $src.Current.Name + ']') }
  if($src -and $src.Current.Name -like '*Static*'){ $ok=$true; $script:log += ('Static selected (y=' + $y + ')'); break }
}
Shot 'w29_template_selected'
if($ok){
  $okBtn=FindById '1'
  if($okBtn){ ClickEl $okBtn | Out-Null; $script:log += 'clicked OK'; Start-Sleep -Seconds 6; Shot 'w30_after_create' }
} else { $script:log += 'FAILED to select Static' }
$script:log | Out-File "$out\w9_log.txt" -Encoding utf8
'WALK9_DONE' | Out-File "$out\w9_done.txt" -Encoding utf8
