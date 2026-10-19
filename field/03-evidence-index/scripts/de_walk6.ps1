$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32W6 {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32W6]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function ClickXY([int]$x,[int]$y){
  [U32W6]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32W6]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32W6]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
function ChildWindows(){
  $wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
  return $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,$wc)
}
# A) 关闭遗留的 'Execute command New condi...' 对话框
foreach($w in ChildWindows){
  try{
    if($w.Current.Name -like 'Execute command*'){
      $script:log += ('close stray: ' + $w.Current.Name)
      foreach($e in $w.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
        try{ if($e.Current.Name -eq 'Cancel'){ ClickEl $e | Out-Null; break } }catch{}
      }
    }
  }catch{}
}
Start-Sleep -Milliseconds 700
# B) Tuning 选项卡（键盘方式）：Safeguarding→Advanced properties→General tab→RIGHT×3
ClickEl (FindName 'Setup Safeguarding') | Out-Null; Start-Sleep -Milliseconds 900
ClickEl (FindName 'Advanced properties') | Out-Null; Start-Sleep -Milliseconds 1400
ClickXY 1095 495; Start-Sleep -Milliseconds 600
for($i=1;$i -le 3;$i++){
  [System.Windows.Forms.SendKeys]::SendWait('{RIGHT}')
  Start-Sleep -Milliseconds 800
  $tag="w19_tab$i"; Shot $tag; $n=UiaDump $tag $win; $script:log += ($tag + ' nodes=' + $n)
}
foreach($w in ChildWindows){ try{ if($w.Current.Name -like '*Properties'){ foreach($e in $w.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){ try{ if($e.Current.Name -eq 'Cancel'){ ClickEl $e | Out-Null; break } }catch{} } } }catch{} }
Start-Sleep -Milliseconds 800
# C) 菜单项：Properties / Import Settings / Export Settings
$items=@(@{y=223;n='Properties'},@{y=253;n='ImportSettings'},@{y=274;n='ExportSettings'})
foreach($it in $items){
  ClickXY 45 51; Start-Sleep -Milliseconds 1000
  ClickXY 60 $it.y; Start-Sleep -Milliseconds 1600
  $tag='w15_' + $it.n.ToLower(); Shot $tag; $n=UiaDump $tag $win; $script:log += ($tag + ' nodes=' + $n)
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 900
}
# D) Operator Window（最后）
$before=@()
foreach($w in ChildWindows){ try{ $before += $w.Current.Name }catch{} }
ClickXY 45 51; Start-Sleep -Milliseconds 1000
ClickXY 60 141; Start-Sleep -Milliseconds 2500
Shot 'w18_operator'
$script:log += ('child windows before=[' + ($before -join ' / ') + ']')
$after=@()
foreach($w in ChildWindows){ try{ $after += $w.Current.Name }catch{} }
$script:log += ('child windows after=[' + ($after -join ' / ') + ']')
$n=UiaDump 'w18_operator' $ae::RootElement; $script:log += ('root nodes=' + $n)
# 关闭新窗口（WindowPattern.Close）
foreach($w in ChildWindows){
  try{
    if($w.Current.Name -like 'Operator*' -or $w.Current.Name -like '*FCSOP*' -or $w.Current.Name -like '*Operator Window*'){
      $wp=$w.GetCurrentPattern([System.Windows.Automation.WindowPattern]::Pattern)
      $wp.Close(); $script:log += ('closed: ' + $w.Current.Name)
    }
  }catch{}
}
$script:log | Out-File "$out\w6_log.txt" -Encoding utf8
'WALK6_DONE' | Out-File "$out\w6_done.txt" -Encoding utf8
