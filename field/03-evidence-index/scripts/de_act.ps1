param(
  [string]$Name='step',
  [int]$ClickX=-1,
  [int]$ClickY=-1,
  [string]$ClickName='',
  [int]$WaitMs=1500
)
$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32H {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32H]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; New-Item -ItemType Directory -Force -Path $out | Out-Null
$p = Get-Process TestExplorer -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if(-not $p){ 'TE_NOT_FOUND' | Out-File "$out\$Name`_error.txt" -Encoding utf8; exit 1 }
$h = [IntPtr]$p.MainWindowHandle
[U32H]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 600
$clickLog=@()
if($ClickName -ne ''){
  $win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
  $cond=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,$ClickName)
  $el=$win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$cond)
  if($el){
    $r=$el.Current.BoundingRectangle
    $ClickX=[int]($r.X+$r.Width/2); $ClickY=[int]($r.Y+$r.Height/2)
    $clickLog += ('BYNAME {0} at {1},{2}' -f $ClickName,$ClickX,$ClickY)
  } else { $clickLog += 'NAME_NOT_FOUND' }
}
if($ClickX -ge 0 -and $ClickY -ge 0){
  [U32H]::SetCursorPos($ClickX,$ClickY) | Out-Null
  Start-Sleep -Milliseconds 250
  [U32H]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32H]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  $clickLog += ('CLICK at {0},{1}' -f $ClickX,$ClickY)
}
$clickLog | Out-File "$out\$Name`_click.txt" -Encoding utf8
Start-Sleep -Milliseconds $WaitMs
$b=[System.Windows.Forms.SystemInformation]::VirtualScreen
$bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
$bmp.Save("$out\$Name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose();$bmp.Dispose()
$win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
$log="$out\$Name`_uia.txt"
Set-Content -Path $log -Value '' -Encoding UTF8
$script:count=0
function Walk($el,$depth){
  if($depth -gt 7 -or $script:count -gt 4000){ return }
  $script:count++
  try {
    $ct=$el.Current.ControlType.ProgrammaticName -replace 'ControlType\.',''
    $nm=$el.Current.Name
    $aid=$el.Current.AutomationId
    $en=$el.Current.IsEnabled
    $r=$el.Current.BoundingRectangle
    $rect=('{0:0},{1:0},{2:0},{3:0}' -f $r.X,$r.Y,$r.Width,$r.Height)
    Add-Content -Path $log -Value ('{0}{1} | {2} | id={3} | en={4} | {5}' -f ('  '*$depth),$ct,$nm,$aid,$en,$rect) -Encoding UTF8
  } catch { }
  $kids=$el.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)
  foreach($k in $kids){ Walk $k ($depth+1) }
}
Walk $win 0
('OK nodes=' + $script:count) | Out-File "$out\$Name`_done.txt" -Encoding utf8
