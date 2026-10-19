param([string]$Target, [string]$TitlePattern='SmartBAR', [string]$Name='nav')
$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32B {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
$ae=[System.Windows.Automation.AutomationElement]
$root=$ae::RootElement
$wins=$root.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)
$win=$null
foreach($w in $wins){ if($w.Current.Name -like ($TitlePattern+'*')){ $win=$w; break } }
if(-not $win){ 'WINDOW_NOT_FOUND' | Out-File 'C:\DE_ui\out\click_error.txt' -Encoding utf8; exit 1 }
[U32B]::SetForegroundWindow([IntPtr]$win.Current.NativeWindowHandle) | Out-Null
Start-Sleep -Milliseconds 600
$cond=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,$Target)
$el=$win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$cond)
if(-not $el){ ('ELEMENT_NOT_FOUND: '+$Target) | Out-File 'C:\DE_ui\out\click_error.txt' -Encoding utf8; exit 2 }
$r=$el.Current.BoundingRectangle
$cx=[int]($r.X + $r.Width/2); $cy=[int]($r.Y + $r.Height/2)
[U32B]::SetCursorPos($cx,$cy) | Out-Null
Start-Sleep -Milliseconds 200
[U32B]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 60
[U32B]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 1500
('CLICKED {0} at {1},{2}' -f $Target,$cx,$cy) | Out-File ('C:\DE_ui\out\'+$Name+'_click.txt') -Encoding utf8
