$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32W2 {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32W2]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function ClickXY([int]$x,[int]$y){
  [U32W2]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32W2]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32W2]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 320
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$shot\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $w=1600; $h=[int]($b.Height*$w/$b.Width)
  $small=New-Object System.Drawing.Bitmap($w,$h)
  $g2=[System.Drawing.Graphics]::FromImage($small)
  $g2.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g2.DrawImage($bmp,0,0,$w,$h)
  $small.Save("$shot\$name`_small.jpg",[System.Drawing.Imaging.ImageFormat]::Jpeg)
  $g.Dispose();$bmp.Dispose();$g2.Dispose();$small.Dispose()
}
$ae=[System.Windows.Automation.AutomationElement]
$p=Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
$win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
$script:log=@()
function UiaDump($name){
  $log="$shot\$name`_uia.txt"; Set-Content -Path $log -Value '' -Encoding UTF8
  $script:cnt=0
  function Walk($el,$depth){
    if($depth -gt 9 -or $script:cnt -gt 2500){ return }
    $script:cnt++
    try{
      $ct=$el.Current.ControlType.ProgrammaticName -replace 'ControlType\.',''
      $r=$el.Current.BoundingRectangle
      Add-Content -Path $log -Value ('{0}{1}|{2}|id={3}|en={4}|{5:0},{6:0},{7:0},{8:0}' -f ('  '*$depth),$ct,$el.Current.Name,$el.Current.AutomationId,$el.Current.IsEnabled,[int]$r.X,[int]$r.Y,[int]$r.Width,[int]$r.Height) -Encoding UTF8
    }catch{}
    foreach($k in $el.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){ Walk $k ($depth+1) }
  }
  Walk $win 0
  return $script:cnt
}
function ClickEl($e){ if($e){ $r=$e.Current.BoundingRectangle; ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 700; return $true } return $false }
function FindName([string]$nm){
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,$nm)
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c)
}
# 1) Define Spectrum
$nav=FindName 'Define Spectrum'
if($nav){ ClickEl $nav | Out-Null; Start-Sleep -Milliseconds 1500; Shot 'w5_spectrum'; $n=UiaDump 'w5_spectrum'; $script:log+=('w5 nodes=' + $n) }
# 2) 子页/选项卡查找
foreach($nm in @('Static','Dynamic','Endurance','Static Spectrum','Dynamic Spectrum','Endurance Spectrum')){
  $e=FindName $nm
  if($e){ $script:log += ('found tab-like: ' + $nm + ' rect=' + $e.Current.BoundingRectangle) }
}
# 3) 尝试点击找到的第一个选项卡
foreach($nm in @('Dynamic','Endurance','Static')){
  $e=FindName $nm
  if($e){ ClickEl $e | Out-Null; Start-Sleep -Milliseconds 900; $tag='w6_' + $nm.ToLower(); Shot $tag; $n=UiaDump $tag; $script:log += ($tag + ' nodes=' + $n); break }
}
# 4) Advanced properties（Safeguarding 页按钮）
$nav2=FindName 'Setup Safeguarding'
if($nav2){ ClickEl $nav2 | Out-Null; Start-Sleep -Milliseconds 1200 }
$adv=FindName 'Advanced properties'
if($adv){ ClickEl $adv | Out-Null; Start-Sleep -Milliseconds 1200; Shot 'w7_advanced'; $n=UiaDump 'w7_advanced'; $script:log += ('w7 nodes=' + $n); [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 600 }
$script:log | Out-File "$out\w2_log.txt" -Encoding utf8
'WALK2_DONE' | Out-File "$out\w2_done.txt" -Encoding utf8
