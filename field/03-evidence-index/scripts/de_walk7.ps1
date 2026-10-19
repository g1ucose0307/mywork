$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32W7 {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32W7]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function ClickXY([int]$x,[int]$y){
  [U32W7]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32W7]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32W7]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
function UiaDump($name,$root,$maxDepth){
  if(-not $maxDepth){ $maxDepth=9 }
  $log="$shot\$name`_uia.txt"; Set-Content -Path $log -Value '' -Encoding UTF8
  $script:cnt=0
  function W($el,$d){
    if($d -gt $maxDepth -or $script:cnt -gt 2500){ return }
    $script:cnt++
    try{
      $ct=$el.Current.ControlType.ProgrammaticName -replace 'ControlType\.',''
      $r=$el.Current.BoundingRectangle
      Add-Content -Path $log -Value ('{0}{1}|{2}|id={3}|en={4}|{5:0},{6:0},{7:0},{8:0}' -f ('  '*$d),$ct,$el.Current.Name,$el.Current.AutomationId,$el.Current.IsEnabled,[int]$r.X,[int]$r.Y,[int]$r.Width,[int]$r.Height) -Encoding UTF8
    }catch{}
    foreach($k in $el.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){ W $k ($d+1) }
  }
  W $root 0
  return $script:cnt
}
function FindById([string]$aid){
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::AutomationIdProperty,$aid)
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c)
}
function FindName([string]$nm){
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,$nm)
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c)
}
function ClickEl($e){ if($e){ $r=$e.Current.BoundingRectangle; ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 800; return $true } return $false }
# 1) 回 Select TEST 页
ClickEl (FindById '2001') | Out-Null; Start-Sleep -Milliseconds 900
# 2) 点 Tests 栏 Create（id=1121）
$btn=FindById '1121'
if($btn){ ClickEl $btn | Out-Null; Start-Sleep -Milliseconds 1500 } else { $script:log += 'create(1121) NOT FOUND' }
Shot 'w20_wizard'
$n=UiaDump 'w20_wizard' $win; $script:log += ('w20 nodes=' + $n)
# 3) 向导内：设名称
$nameBox=FindById '1047'
if($nameBox){
  $r=$nameBox.Current.BoundingRectangle
  ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 400
  [System.Windows.Forms.SendKeys]::SendWait('^a'); Start-Sleep -Milliseconds 150
  Set-Clipboard -Value 'DE_STATIC1'
  [System.Windows.Forms.SendKeys]::SendWait('^v'); Start-Sleep -Milliseconds 600
  $script:log += 'name set DE_STATIC1'
} else { $script:log += 'name box NOT FOUND' }
# 4) Template 下拉（id=1048）
$dd=FindById '1048'
if($dd){ ClickEl $dd | Out-Null; Start-Sleep -Milliseconds 1000; Shot 'w21_dropdown'; $n=UiaDump 'w21_dropdown' $ae::RootElement 9; $script:log += ('w21 root nodes=' + $n) }
# 5) 找 Static 项
$st=$null
$root=$ae::RootElement
foreach($e in $root.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
  try{ if($e.Current.Name -eq 'Static'){ $st=$e; break } }catch{}
}
if($st){ ClickEl $st | Out-Null; Start-Sleep -Milliseconds 900; $script:log += 'clicked Static' } else { $script:log += 'Static item NOT FOUND'; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 400 }
Shot 'w22_after_template'
$n=UiaDump 'w22_after_template' $win; $script:log += ('w22 nodes=' + $n)
# 6) 校验源文件夹/目标文件夹
$src=FindById '1050'; $dst=FindById '1049'
if($src){ $script:log += ('src path=[' + $src.Current.Name + ']') }
if($dst){ $script:log += ('dst path=[' + $dst.Current.Name + ']') }
# 7) 若为 Static 则 OK
if($src -and $src.Current.Name -like '*Static*'){
  $ok=FindById '1'
  if($ok){ ClickEl $ok | Out-Null; Start-Sleep -Seconds 4; $script:log += 'clicked OK'; Shot 'w23_after_create' }
} else { $script:log += 'NOT Static -> 未提交（保留向导）' }
$script:log | Out-File "$out\w7_log.txt" -Encoding utf8
'WALK7_DONE' | Out-File "$out\w7_done.txt" -Encoding utf8
