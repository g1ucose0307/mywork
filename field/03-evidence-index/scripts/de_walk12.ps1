$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32WC {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32WC]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function ClickXY([int]$x,[int]$y){
  [U32WC]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32WC]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32WC]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
# 1) 重启应用（清空已加载测试）
Get-Process TestExplorer -ErrorAction SilentlyContinue | ForEach-Object { $script:log += ('kill pid=' + $_.Id); Stop-Process -Id $_.Id -Force }
Start-Sleep -Seconds 4
$argList = '/workspaces /mode manager /group "SmarTEST" /app "SmartBAR"'
Start-Process -FilePath "C:\Program Files (x86)\Moog\AeroTEST\TestExplorer\TestExplorer.exe" -ArgumentList $argList -WorkingDirectory "C:\Program Files (x86)\Moog\AeroTEST\TestExplorer"
Start-Sleep -Seconds 26
$p=Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
$win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
$script:log += ('new pid=' + $p.Id)
function FindById([string]$aid){
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::AutomationIdProperty,$aid)
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c)
}
function FindName([string]$nm){
  $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,$nm)
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c)
}
function ClickEl($e){ if($e){ $r=$e.Current.BoundingRectangle; ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 800; return $true } return $false }
Shot 'w37_after_restart'
# 2) Select TEST 页；依次选 Rig / Configuration / Test
ClickEl (FindById '2001') | Out-Null; Start-Sleep -Milliseconds 1000
$rigs=FindById '1100'
if($rigs){ $r=$rigs.Current.BoundingRectangle; ClickXY ([int]($r.X+60)) ([int]($r.Y+26+12)); Start-Sleep -Milliseconds 800 }
$cfgs=FindById '1110'
if($cfgs){ $r=$cfgs.Current.BoundingRectangle; ClickXY ([int]($r.X+60)) ([int]($r.Y+26+12)); Start-Sleep -Milliseconds 800 }
Shot 'w38_rig_cfg_selected'
# 3) 选 DE_STATIC1（第 2 行）并 Load
$tests=FindById '1120'
if($tests){
  $r=$tests.Current.BoundingRectangle
  ClickXY ([int]($r.X+80)) ([int]($r.Y+26+12+24)); Start-Sleep -Milliseconds 700
  $script:log += ('test row2 clicked at ' + [int]($r.X+80) + ',' + [int]($r.Y+62))
}
Shot 'w39_static_row'
$load=FindName 'Load'
if($load){ ClickEl $load | Out-Null; Start-Sleep -Seconds 14; $script:log += 'Load clicked' }
Shot 'w40_after_load'
$n=UiaDump 'w40_after_load' $win; $script:log += ('w40 nodes=' + $n)
# 4) Define Spectrum
$e=FindById '2008'
if($e -and $e.Current.IsEnabled){ ClickEl $e | Out-Null; Start-Sleep -Milliseconds 1800; Shot 'w41_static_spectrum'; $n=UiaDump 'w41_static_spectrum' $win; $script:log += ('w41 nodes=' + $n) }
else { $script:log += ('Define Spectrum enabled=' + $(if($e){$e.Current.IsEnabled}else{'missing'})) }
$script:log | Out-File "$out\w12_log.txt" -Encoding utf8
'WALK12_DONE' | Out-File "$out\w12_done.txt" -Encoding utf8
