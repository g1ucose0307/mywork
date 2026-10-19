$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32W4 {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32W4]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function ClickXY([int]$x,[int]$y){
  [U32W4]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32W4]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32W4]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
    if($depth -gt 9 -or $script:cnt -gt 2500){ return }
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
function FindMenuItem([string]$nm){
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,$nm)
  $root=$ae::RootElement
  return $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c)
}
# --- 1) CH_1 Properties 的 4 个选项卡（按坐标） ---
ClickEl (FindName 'Setup Safeguarding') | Out-Null; Start-Sleep -Milliseconds 900
ClickEl (FindName 'Advanced properties') | Out-Null; Start-Sleep -Milliseconds 1400
$tabY=495
$tabs=@(@{x=1095;n='General'},@{x=1205;n='ExecutionControl'},@{x=1335;n='ChannelControl'},@{x=1455;n='Tuning'})
foreach($t in $tabs){
  ClickXY $t.x $tabY; Start-Sleep -Milliseconds 700
  $tag='w11_' + $t.n
  Shot $tag
  $n=UiaDump $tag $win
  $script:log += ($tag + ' nodes=' + $n)
}
# 关闭属性对话框（Cancel）
$dlgW=$null
$wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
foreach($e in $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,$wc)){ try{ if($e.Current.Name -like '*Properties'){ $dlgW=$e; break } }catch{} }
if($dlgW){
  foreach($e in $dlgW.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
    try{ if($e.Current.Name -eq 'Cancel'){ ClickEl $e | Out-Null; break } }catch{}
  }
}
Start-Sleep -Milliseconds 900
# --- 2) 菜单：Component → Import / Export ---
foreach($item in @('Import','Export')){
  ClickXY 45 51; Start-Sleep -Milliseconds 900
  $mi=FindMenuItem $item
  if($mi){ ClickEl $mi | Out-Null; Start-Sleep -Milliseconds 1500; $tag='w12_menu_' + $item.ToLower(); Shot $tag; $n=UiaDump $tag $win; $script:log += ($tag + ' nodes=' + $n); [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 900 }
  else { $script:log += ('menu item not found: ' + $item); [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 400 }
}
$script:log | Out-File "$out\w4_log.txt" -Encoding utf8
'WALK4_DONE' | Out-File "$out\w4_done.txt" -Encoding utf8
