$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32W8 {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32W8]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function ClickXY([int]$x,[int]$y){
  [U32W8]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32W8]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32W8]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
function ChildWindows(){
  $wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
  return $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,$wc)
}
# 1) 关闭遗留模态框（任意子窗口的 Cancel/OK/Close）
foreach($w in ChildWindows){
  try{
    $nm=$w.Current.Name
    if($nm -like '*Properties*'){
      $script:log += ('closing dialog: ' + $nm)
      foreach($e in $w.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
        try{ if($e.Current.Name -eq 'Cancel'){ ClickEl $e | Out-Null; break } }catch{}
      }
    }
  }catch{}
}
Start-Sleep -Milliseconds 900
# 2) Select TEST 页
ClickEl (FindById '2001') | Out-Null; Start-Sleep -Milliseconds 1200
Shot 'w24_select_test'
# 3) Tests Create
$btn=FindById '1121'
if($btn){ ClickEl $btn | Out-Null; Start-Sleep -Milliseconds 1800; $script:log += 'clicked Tests Create' } else { $script:log += 'create(1121) NOT FOUND'; $n=UiaDump 'w24_no_create' $win; $script:log += ('nodes=' + $n) }
Shot 'w25_wizard'
$n=UiaDump 'w25_wizard' $win; $script:log += ('w25 nodes=' + $n)
# 4) 名称
$nameBox=FindById '1047'
if($nameBox){
  $r=$nameBox.Current.BoundingRectangle
  ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 400
  [System.Windows.Forms.SendKeys]::SendWait('^a'); Start-Sleep -Milliseconds 150
  Set-Clipboard -Value 'DE_STATIC1'
  [System.Windows.Forms.SendKeys]::SendWait('^v'); Start-Sleep -Milliseconds 600
  $script:log += 'name=DE_STATIC1'
} else { $script:log += 'wizard name box NOT FOUND' }
# 5) Template 下拉
$dd=FindById '1048'
if($dd){
  ClickEl $dd | Out-Null; Start-Sleep -Milliseconds 900; Shot 'w26_dropdown'
  $n=UiaDump 'w26_dropdown_root' $ae::RootElement 10; $script:log += ('dropdown root nodes=' + $n)
  $st=$null
  foreach($e in $ae::RootElement.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
    try{ if($e.Current.Name -eq 'Static'){ $st=$e; break } }catch{}
  }
  if($st){ ClickEl $st | Out-Null; Start-Sleep -Milliseconds 900; $script:log += 'selected Static' }
  else { $script:log += 'Static NOT FOUND in root'; [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 400 }
} else { $script:log += 'template dropdown NOT FOUND' }
$src=FindById '1050'; $dst=FindById '1049'
if($src){ $script:log += ('src=[' + $src.Current.Name + ']') }
if($dst){ $script:log += ('dst=[' + $dst.Current.Name + ']') }
Shot 'w27_before_ok'
if($src -and $src.Current.Name -like '*Static*'){
  $ok=FindById '1'
  if($ok){ ClickEl $ok | Out-Null; Start-Sleep -Seconds 5; $script:log += 'clicked OK'; Shot 'w28_after_ok' }
} else { $script:log += 'not Static -> no OK' }
$script:log | Out-File "$out\w8_log.txt" -Encoding utf8
'WALK8_DONE' | Out-File "$out\w8_done.txt" -Encoding utf8
