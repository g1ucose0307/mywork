$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32WB {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32WB]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function ClickXY([int]$x,[int]$y){
  [U32WB]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32WB]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32WB]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 320
}
function RightClickXY([int]$x,[int]$y){
  [U32WB]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32WB]::mouse_event(0x0008,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32WB]::mouse_event(0x0010,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 500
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
function ChildWindows(){
  $wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
  return $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,$wc)
}
# 1) 关掉错误框
foreach($w in ChildWindows){
  try{
    if($w.Current.Name -like 'TestExplorer*'){
      foreach($e in $w.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
        try{ if($e.Current.Name -eq 'OK' -or $e.Current.Name -eq '确定'){ ClickEl0; } }catch{}
      }
    }
  }catch{}
}
function ClickEl0(){}
# 简单处理：直接按 Enter 关闭模态框
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 800
# 2) 选已加载的 NewTest_2 行（第 1 行）
$list=FindById '1120'
$rx=0;$ry=0
if($list){ $r=$list.Current.BoundingRectangle; $rx=[int]($r.X+80); $ry=[int]($r.Y+26+12); ClickXY $rx $ry; Start-Sleep -Milliseconds 700 }
Shot 'w35_loaded_row_selected'
# 3) 底部按钮名（UIA）
$names=@()
foreach($b in $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
  try{ $nm=$b.Current.Name; if($nm -match '^(Load|Unload|Close|Create|Delete|Activate|Deactivate|Stop)'){ $names += ($nm + '@' + $b.Current.BoundingRectangle) } }catch{}
}
$script:log += ('buttons: ' + ($names -join ' | '))
# 4) 右键测试行 → 上下文菜单
RightClickXY $rx $ry
Shot 'w36_context_menu'
$n=UiaDump 'w36_context_root' $ae::RootElement 10; $script:log += ('context root nodes=' + $n)
foreach($e in $ae::RootElement.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
  try{ if($e.Current.Name){ $rt=$e.Current.BoundingRectangle; if($rt.X -gt ($rx-50) -and $rt.X -lt ($rx+400) -and $rt.Y -gt ($ry-50) -and $rt.Y -lt ($ry+500)){ $script:log += ('MENU? [' + $e.Current.Name + '] ' + $rt) } } }catch{}
}
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 500
$script:log | Out-File "$out\w11_log.txt" -Encoding utf8
'WALK11_DONE' | Out-File "$out\w11_done.txt" -Encoding utf8
