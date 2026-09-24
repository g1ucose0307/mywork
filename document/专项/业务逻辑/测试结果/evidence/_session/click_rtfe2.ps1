Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$sig = @"
using System;
using System.Runtime.InteropServices;
public class MouseClicker {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);
  public const uint LEFTDOWN = 0x0002;
  public const uint LEFTUP = 0x0004;
  public static void Click(int x, int y) {
    SetCursorPos(x,y);
    mouse_event(LEFTDOWN,0,0,0,UIntPtr.Zero);
    mouse_event(LEFTUP,0,0,0,UIntPtr.Zero);
  }
}
"@
Add-Type -TypeDefinition $sig
$root = [System.Windows.Automation.AutomationElement]::FromHandle((Get-Process -Id 25388).MainWindowHandle)
$cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, 'Select RTFE')
$btn = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
$r = $btn.Current.BoundingRectangle
"rect $($r.X) $($r.Y) $($r.Width) $($r.Height)"
$x = [int]($r.X + $r.Width/2)
$y = [int]($r.Y + $r.Height/2)
"click $x $y"
[MouseClicker]::Click($x,$y)
Start-Sleep -Seconds 1
$walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
$sb = New-Object System.Text.StringBuilder
function Recurse($node, $depth) {
  if ($null -eq $node) { return }
  if ($depth -gt 9) { return }
  $name = $node.Current.Name
  $ctype = $node.Current.ControlType.ProgrammaticName
  $en = $node.Current.IsEnabled
  $pad = '  ' * $depth
  [void]$sb.AppendLine("$pad$ctype | $name | enabled=$en")
  $child = $walker.GetFirstChild($node)
  $count = 0
  while ($null -ne $child -and $count -lt 150) {
    Recurse $child ($depth+1)
    $child = $walker.GetNextSibling($child)
    $count++
  }
}
Recurse $root 0
Set-Content -LiteralPath 'C:\Users\Geng\Desktop\test\test\evidence\_session\04_sb_after_select_rtfe.txt' -Value $sb.ToString() -Encoding UTF8
'wrote ' + $sb.Length
