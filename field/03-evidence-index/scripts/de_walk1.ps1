$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32W1 {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32W1]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'; New-Item -ItemType Directory -Force -Path $shot | Out-Null
function ClickXY([int]$x,[int]$y){
  [U32W1]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32W1]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32W1]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 320
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$shot\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  # 缩略图（便于回传审阅）
  $w=1600; $h=[int]($b.Height*$w/$b.Width)
  $small=New-Object System.Drawing.Bitmap($w,$h)
  $g2=[System.Drawing.Graphics]::FromImage($small)
  $g2.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g2.DrawImage($bmp,0,0,$w,$h)
  $small.Save("$shot\$name`_small.jpg",[System.Drawing.Imaging.ImageFormat]::Jpeg)
  $g.Dispose();$bmp.Dispose();$g2.Dispose();$small.Dispose()
}
function UiaDump($win,[string]$name){
  $log="$shot\$name`_uia.txt"
  Set-Content -Path $log -Value '' -Encoding UTF8
  $script:cnt=0
  function Walk($el,$depth){
    if($depth -gt 8 -or $script:cnt -gt 3000){ return }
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
$ae=[System.Windows.Automation.AutomationElement]
$p=Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
$win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
$script:log=@()
# 1) 当前状态
$n=UiaDump $win 'w0_state'; Shot 'w0_state'
$script:log += ('w0_state nodes=' + $n)
function FindById([string]$aid){
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::AutomationIdProperty,$aid)
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c)
}
function FindName([string]$nm){
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,$nm)
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c)
}
# 2) 导航可用性
foreach($id in @('2000','2001','2002','2003','2004','2005','2006','2007','2008','2009')){
  $e=FindById $id
  if($e){ try{ $script:log += ('nav id=' + $id + ' name=[' + $e.Current.Name + '] en=' + $e.Current.IsEnabled) }catch{} }
}
# 3) 确保在 Select TEST 页
$nav=FindById '2001'
if($nav){ $r=$nav.Current.BoundingRectangle; ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 900 }
# 4) 选测试行（Tests 列表 pane id=1120；首行 = pane.y + 26 + 12）
$list=FindById '1120'
if($list){
  $r=$list.Current.BoundingRectangle
  ClickXY ([int]($r.X+60)) ([int]($r.Y+26+12)); Start-Sleep -Milliseconds 600
  Shot 'w1_row_selected'
}
# 5) Load 按钮
$load=FindName 'Load'
if($load){
  $r=$load.Current.BoundingRectangle
  ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2))
  Start-Sleep -Seconds 12
}
Shot 'w2_after_load'
$n=UiaDump $win 'w2_after_load'
$script:log += ('w2 nodes=' + $n)
foreach($id in @('2002','2003','2004','2005','2006','2007','2008','2009')){
  $e=FindById $id
  if($e){ try{ $script:log += ('after-load nav id=' + $id + ' name=[' + $e.Current.Name + '] en=' + $e.Current.IsEnabled) }catch{} }
}
# 6) Setup Safeguarding
$e=FindById '2006'
if($e -and $e.Current.IsEnabled){ $r=$e.Current.BoundingRectangle; ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 1500; Shot 'w3_safeguarding'; $n=UiaDump $win 'w3_safeguarding'; $script:log += ('w3 nodes=' + $n) }
# 7) Define Spectrum
$e=FindById '2008'
if($e -and $e.Current.IsEnabled){ $r=$e.Current.BoundingRectangle; ClickXY ([int]($r.X+$r.Width/2)) ([int]$r.Center.Y=($r.Y+$r.Height/2)) ; Start-Sleep -Milliseconds 1500; Shot 'w4_spectrum'; $n=UiaDump $win 'w4_spectrum'; $script:log += ('w4 nodes=' + $n) }
$script:log | Out-File "$out\w1_log.txt" -Encoding utf8
'WALK1_DONE' | Out-File "$out\w1_done.txt" -Encoding utf8
