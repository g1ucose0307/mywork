$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32W3 {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32W3]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function ClickXY([int]$x,[int]$y){
  [U32W3]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32W3]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32W3]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 320
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$shot\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $w=1600; $h=[int]($b.Height*$w/$b.Width)
  $small=New-Object System.Drawing.Bitmap($w,$h); $g2=[System.Drawing.Graphics]::FromImage($small)
  $g2.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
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
    if($depth -gt 9 -or $script:cnt -gt 2000){ return }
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
function FindWindowLike([string]$pat){
  $wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
  foreach($e in $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,$wc)){
    try{ if($e.Current.Name -like $pat){ return $e } }catch{}
  }
  return $null
}
function ClickEl($e){ if($e){ $r=$e.Current.BoundingRectangle; ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 800; return $true } return $false }
# 1) 回 Safeguarding，打开 Advanced properties
ClickEl (FindName 'Setup Safeguarding') | Out-Null; Start-Sleep -Milliseconds 1000
ClickEl (FindName 'Advanced properties') | Out-Null; Start-Sleep -Milliseconds 1400
$dlg=FindWindowLike 'SmarTEST.newtest_2*'
if($dlg){
  $script:log += ('dlg found: ' + $dlg.Current.Name)
  # 2) 依次点击 4 个选项卡
  foreach($tab in @('Execution Control','Channel Control','Tuning','General')){
    $t=$null
    foreach($e in $dlg.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
      try{ if($e.Current.Name -eq $tab){ $t=$e; break } }catch{}
    }
    if($t){ ClickEl $t | Out-Null; Start-Sleep -Milliseconds 500; $tag='w8_tab_' + ($tab -replace ' ',''); Shot $tag; $n=UiaDump $tag $dlg; $script:log += ($tag + ' nodes=' + $n) } else { $script:log += ('tab not found: ' + $tab) }
  }
  # 关闭对话框（Cancel）
  $cancel=$null
  foreach($e in $dlg.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
    try{ if($e.Current.Name -eq 'Cancel'){ $cancel=$e; break } }catch{}
  }
  if($cancel){ ClickEl $cancel | Out-Null } else { [System.Windows.Forms.SendKeys]::SendWait('{ESC}') }
  Start-Sleep -Milliseconds 800
} else { $script:log += 'advanced dialog NOT found' }
# 3) Define Spectrum → Advanced Properties
ClickEl (FindName 'Define Spectrum') | Out-Null; Start-Sleep -Milliseconds 1200
ClickEl (FindName 'Advanced Properties') | Out-Null; Start-Sleep -Milliseconds 1400
Shot 'w9_spec_advanced'
$n=UiaDump 'w9_spec_advanced' $win; $script:log += ('w9 nodes=' + $n)
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 700
# 4) Add Condition（谱条件对话框）
ClickEl (FindName 'Add Condition') | Out-Null; Start-Sleep -Milliseconds 1200
Shot 'w10_addcond'
$n=UiaDump 'w10_addcond' $win; $script:log += ('w10 nodes=' + $n)
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 700
$script:log | Out-File "$out\w3_log.txt" -Encoding utf8
'WALK3_DONE' | Out-File "$out\w3_done.txt" -Encoding utf8
