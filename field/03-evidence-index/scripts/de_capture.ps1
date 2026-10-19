param([string]$Name='page', [string]$TitlePattern='SmartBAR')
$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32 {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
$out='C:\DE_ui\out'; New-Item -ItemType Directory -Force -Path $out | Out-Null
$ae=[System.Windows.Automation.AutomationElement]
$root=$ae::RootElement
$wins=$root.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)
$win=$null
foreach($w in $wins){ if($w.Current.Name -like ($TitlePattern+'*')){ $win=$w; break } }
if(-not $win){ 'WINDOW_NOT_FOUND' | Out-File "$out\$Name`_error.txt" -Encoding utf8; exit 1 }
# 前置窗口
$h=[IntPtr]$win.Current.NativeWindowHandle
[U32]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 800
# 截图
$b=[System.Windows.Forms.SystemInformation]::VirtualScreen
$bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
$bmp.Save("$out\$Name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose();$bmp.Dispose()
# UIA 树
$script:lines=New-Object System.Collections.Generic.List[string]
$script:count=0
function Walk($el,$depth){
  if($depth -gt 7 -or $script:count -gt 4000){ return }
  $script:count++
  $ct=$el.Current.ControlType.ProgrammaticName -replace 'ControlType\.',''
  $nm=$el.Current.Name
  $aid=$el.Current.AutomationId
  $en=$el.Current.IsEnabled
  $r=$el.Current.BoundingRectangle
  $rect=('{0:0},{1:0},{2:0},{3:0}' -f $r.X,$r.Y,$r.Width,$r.Height)
  $script:lines.Add(('{0}{1} | {2} | id={3} | en={4} | {5}' -f ('  '*$depth),$ct,$nm,$aid,$en,$rect))
  $kids=$el.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)
  foreach($k in $kids){ Walk $k ($depth+1) }
}
Walk $win 0
$script:lines | Out-File "$out\$Name`_uia.txt" -Encoding utf8
('OK nodes=' + $script:count) | Out-File "$out\$Name`_done.txt" -Encoding utf8
