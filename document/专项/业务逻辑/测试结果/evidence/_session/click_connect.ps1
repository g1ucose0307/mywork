Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$sig = @"
using System;
using System.Runtime.InteropServices;
public class MouseClicker5 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  public const uint LEFTDOWN = 0x0002;
  public const uint LEFTUP = 0x0004;
  public static void Click(int x, int y) {
    SetCursorPos(x,y);
    mouse_event(LEFTDOWN,0,0,0,UIntPtr.Zero);
    System.Threading.Thread.Sleep(50);
    mouse_event(LEFTUP,0,0,0,UIntPtr.Zero);
  }
}
"@
Add-Type -TypeDefinition $sig -ErrorAction SilentlyContinue
$hwnd = (Get-Process -Id 14500).MainWindowHandle
[MouseClicker5]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 200
$root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
# click first hardware row then Connect
$hw = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, 'Hardware')))
$hr = $hw.Current.BoundingRectangle
"hardware header $($hr.X) $($hr.Y) $($hr.Width) $($hr.Height)"
# hardware list is large pane below
$list = $null
$all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
for ($i=0; $i -lt $all.Count; $i++) {
  $el = $all.Item($i)
  $r = $el.Current.BoundingRectangle
  if ([int]$r.Width -gt 1400 -and [int]$r.Height -gt 600 -and [int]$r.Y -gt 370) {
    "big pane $($el.Current.Name) x=$([int]$r.X) y=$([int]$r.Y) w=$([int]$r.Width) h=$([int]$r.Height)"
    $list = $el
  }
}
if ($null -ne $list) {
  $lr = $list.Current.BoundingRectangle
  $x = [int]($lr.X + 80); $y = [int]($lr.Y + 50)
  "click hardware row $x $y"
  [MouseClicker5]::Click($x,$y)
  Start-Sleep -Milliseconds 400
}
$connect = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, 'Connect')))
$cr = $connect.Current.BoundingRectangle
$cx = [int]($cr.X + $cr.Width/2); $cy = [int]($cr.Y + $cr.Height/2)
"click Connect $cx $cy enabled=$($connect.Current.IsEnabled)"
[MouseClicker5]::Click($cx,$cy)
Start-Sleep -Seconds 5
Get-Process smartest,TestExplorer,ntsim_sbc -ErrorAction SilentlyContinue | Format-Table Id,ProcessName,MainWindowTitle
$root2 = [System.Windows.Automation.AutomationElement]::FromHandle((Get-Process -Id 14500).MainWindowHandle)
$walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
$sb = New-Object System.Text.StringBuilder
function Recurse($node, $depth) {
  if ($null -eq $node) { return }
  if ($depth -gt 8) { return }
  $name = $node.Current.Name
  $rr = $node.Current.BoundingRectangle
  $pad = '  ' * $depth
  [void]$sb.AppendLine("$pad$($node.Current.ControlType.ProgrammaticName) | $name | x=$([int]$rr.X) y=$([int]$rr.Y) w=$([int]$rr.Width) h=$([int]$rr.Height)")
  $child = $walker.GetFirstChild($node)
  $c=0
  while ($null -ne $child -and $c -lt 180) {
    Recurse $child ($depth+1)
    $child = $walker.GetNextSibling($child)
    $c++
  }
}
Recurse $root2 0
Set-Content -LiteralPath 'C:\Users\Geng\Desktop\test\test\evidence\_session\09_after_connect.txt' -Value $sb.ToString() -Encoding UTF8
'wrote'
