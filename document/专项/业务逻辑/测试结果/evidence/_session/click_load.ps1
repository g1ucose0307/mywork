Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$sig = @"
using System;
using System.Runtime.InteropServices;
public class MouseClicker3 {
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
  public static void DblClick(int x, int y) {
    Click(x,y);
    System.Threading.Thread.Sleep(80);
    Click(x,y);
  }
}
"@
Add-Type -TypeDefinition $sig -ErrorAction SilentlyContinue
$hwnd = (Get-Process -Id 14500).MainWindowHandle
[MouseClicker3]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 250
$root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
function FindByName($name) {
  $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, $name)
  return $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
}
# click inside Tests list body, not header
$tests = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, 'Tests')))
"tests count $($tests.Count)"
for ($i=0; $i -lt $tests.Count; $i++) {
  $r = $tests.Item($i).Current.BoundingRectangle
  "Tests[$i] x=$([int]$r.X) y=$([int]$r.Y) w=$([int]$r.Width) h=$([int]$r.Height)"
}
# the large Tests pane is index 1 typically
$pane = $tests.Item(1)
$pr = $pane.Current.BoundingRectangle
$tx = [int]($pr.X + 80)
$ty = [int]($pr.Y + 50)
"click tests row $tx $ty"
[MouseClicker3]::Click($tx,$ty)
Start-Sleep -Milliseconds 400
$load = FindByName 'Load'
$lr = $load.Current.BoundingRectangle
$lx = [int]($lr.X + $lr.Width/2)
$ly = [int]($lr.Y + $lr.Height/2)
"click Load $lx $ly enabled=$($load.Current.IsEnabled)"
[MouseClicker3]::Click($lx,$ly)
Start-Sleep -Seconds 2
Get-Process smartest,TestExplorer,ntsim_sbc -ErrorAction SilentlyContinue | Format-Table Id,ProcessName,MainWindowTitle
$root2 = [System.Windows.Automation.AutomationElement]::FromHandle((Get-Process -Id 14500).MainWindowHandle)
$walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
$sb = New-Object System.Text.StringBuilder
function Recurse($node, $depth) {
  if ($null -eq $node) { return }
  if ($depth -gt 8) { return }
  $name = $node.Current.Name
  $r = $node.Current.BoundingRectangle
  $pad = '  ' * $depth
  [void]$sb.AppendLine("$pad$($node.Current.ControlType.ProgrammaticName) | $name | x=$([int]$r.X) y=$([int]$r.Y) w=$([int]$r.Width) h=$([int]$r.Height)")
  $child = $walker.GetFirstChild($node)
  $c=0
  while ($null -ne $child -and $c -lt 160) {
    Recurse $child ($depth+1)
    $child = $walker.GetNextSibling($child)
    $c++
  }
}
Recurse $root2 0
Set-Content -LiteralPath 'C:\Users\Geng\Desktop\test\test\evidence\_session\07_after_load.txt' -Value $sb.ToString() -Encoding UTF8
'wrote after load'
