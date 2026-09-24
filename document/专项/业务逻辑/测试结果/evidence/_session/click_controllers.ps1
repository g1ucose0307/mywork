Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$sig = @"
using System;
using System.Runtime.InteropServices;
public class MouseClicker6 {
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
$proc = Get-Process TestExplorer | Where-Object { $_.MainWindowTitle -like 'SmartBAR*' }
$hwnd = $proc.MainWindowHandle
[MouseClicker6]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 200
$root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
$all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, 'Select Controllers')))
"controllers count $($all.Count)"
$target = $null
for ($i=0; $i -lt $all.Count; $i++) {
  $r = $all.Item($i).Current.BoundingRectangle
  "Select Controllers[$i] x=$([int]$r.X) y=$([int]$r.Y) w=$([int]$r.Width) h=$([int]$r.Height)"
  if ([int]$r.Width -lt 200) { $target = $all.Item($i) }
}
$r = $target.Current.BoundingRectangle
$x=[int]($r.X+$r.Width/2); $y=[int]($r.Y+$r.Height/2)
"click sidebar Select Controllers $x $y"
[MouseClicker6]::Click($x,$y)
Start-Sleep -Seconds 2
$root2 = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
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
  while ($null -ne $child -and $c -lt 200) {
    Recurse $child ($depth+1)
    $child = $walker.GetNextSibling($child)
    $c++
  }
}
Recurse $root2 0
Set-Content -LiteralPath 'C:\Users\Geng\Desktop\test\test\evidence\_session\11_controllers.txt' -Value $sb.ToString() -Encoding UTF8
Get-Process smartest,TestExplorer,ntsim_sbc -ErrorAction SilentlyContinue | Format-Table Id,ProcessName,MainWindowTitle
'wrote'
