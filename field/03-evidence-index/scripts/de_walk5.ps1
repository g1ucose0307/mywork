$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32W5 {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32W5]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function ClickXY([int]$x,[int]$y){
  [U32W5]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32W5]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32W5]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
function UiaDump($name,$root){
  $log="$shot\$name`_uia.txt"; Set-Content -Path $log -Value '' -Encoding UTF8
  $script:cnt=0
  function Walk($el,$depth){
    if($depth -gt 9 -or $script:cnt -gt 3000){ return }
    $script:cnt++
    try{
      $ct=$el.Current.ControlType.ProgrammaticName -replace 'ControlType\.',''
      $r=$el.Current.BoundingRectangle
      Add-Content -Path $log -Value ('{0}{1}|{2}|id={3}|en={4}|{5:0},{6:0},{7:0},{8:0}' -f ('  '*$depth),$ct,$el.Current.Name,$el.Current.AutomationId,$el.Current.IsEnabled,[int]$r.X,[int]$r.Y,[int]$r.Width,[int]$r.Height) -Encoding UTF8
    }catch{}
    foreach($k in $el.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){ Walk $k ($depth+1) }
  }
  Walk $root 0
  return $script:cnt
}
function FindName([string]$nm){
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,$nm)
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c)
}
function ClickEl($e){ if($e){ $r=$e.Current.BoundingRectangle; ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 800; return $true } return $false }
# 1) Tuning 选项卡（更右侧）
ClickEl (FindName 'Setup Safeguarding') | Out-Null; Start-Sleep -Milliseconds 900
ClickEl (FindName 'Advanced properties') | Out-Null; Start-Sleep -Milliseconds 1400
ClickXY 1495 495; Start-Sleep -Milliseconds 800
Shot 'w13_Tuning'
$n=UiaDump 'w13_Tuning' $win; $script:log += ('w13_Tuning nodes=' + $n)
# 关闭
$dlgW=$null
$wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
foreach($e in $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,$wc)){ try{ if($e.Current.Name -like '*Properties'){ $dlgW=$e; break } }catch{} }
if($dlgW){ foreach($e in $dlgW.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){ try{ if($e.Current.Name -eq 'Cancel'){ ClickEl $e | Out-Null; break } }catch{} } }
Start-Sleep -Milliseconds 900
# 2) 菜单栏定位
$mb=FindName 'Menu Bar'
if($mb){ $r=$mb.Current.BoundingRectangle; $script:log += ('menubar rect=' + $r) } else { $script:log += 'menubar NOT found' }
# 3) 打开第一个菜单（Component），枚举所有顶层窗口与菜单元素
ClickXY 45 51; Start-Sleep -Milliseconds 1200
Shot 'w14_menu_open'
$n=UiaDump 'w14_menu_root' $ae::RootElement; $script:log += ('root nodes=' + $n)
$c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::MenuItem)
foreach($e in $ae::RootElement.FindAll([System.Windows.Automation.TreeScope]::Descendants,$c)){
  try{ if($e.Current.Name){ $script:log += ('MENUITEM: ' + $e.Current.Name + ' @ ' + $e.Current.BoundingRectangle) } }catch{}
}
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 500
$script:log | Out-File "$out\w5_log.txt" -Encoding utf8
'WALK5_DONE' | Out-File "$out\w5_done.txt" -Encoding utf8
