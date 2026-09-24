Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$sig = @"
using System;
using System.Runtime.InteropServices;
public class MouseClicker8 {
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
$hwnd = [IntPtr]264446
[MouseClicker8]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 250
$root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
$all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
"count $($all.Count)"
$add = $null
for ($i=0; $i -lt $all.Count; $i++) {
  $el = $all.Item($i)
  $n = $el.Current.Name
  $r = $el.Current.BoundingRectangle
  if ([int]$r.X -eq 506 -and [int]$r.Width -eq 279 -and [int]$r.Height -gt 500) {
    $x=[int]($r.X+40); $y=[int]($r.Y+40)
    "click hardware list $x $y"
    [MouseClicker8]::Click($x,$y)
  }
  if ($n -like 'Add Controllers*') { $add = $el }
}
Start-Sleep -Milliseconds 300
if ($null -eq $add) { 'NO ADD'; exit 1 }
$ar = $add.Current.BoundingRectangle
$ax=[int]($ar.X+$ar.Width/2); $ay=[int]($ar.Y+$ar.Height/2)
"click Add Controllers $ax $ay"
[MouseClicker8]::Click($ax,$ay)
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
  while ($null -ne $child -and $c -lt 220) {
    Recurse $child ($depth+1)
    $child = $walker.GetNextSibling($child)
    $c++
  }
}
Recurse $root2 0
Set-Content -LiteralPath 'C:\Users\Geng\Desktop\test\test\evidence\_session\12_after_add_controllers.txt' -Value $sb.ToString() -Encoding UTF8
'wrote'
