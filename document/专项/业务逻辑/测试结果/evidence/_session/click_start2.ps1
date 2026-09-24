Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$sig = @"
using System;
using System.Runtime.InteropServices;
public class MouseClickerK {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  public const uint LEFTDOWN = 0x0002;
  public const uint LEFTUP = 0x0004;
  public static void Click(int x, int y) {
    SetCursorPos(x,y);
    mouse_event(LEFTDOWN,0,0,0,UIntPtr.Zero);
    System.Threading.Thread.Sleep(40);
    mouse_event(LEFTUP,0,0,0,UIntPtr.Zero);
  }
}
"@
Add-Type -TypeDefinition $sig -ErrorAction SilentlyContinue
$hwnd = (Get-Process -Id 14500).MainWindowHandle
[MouseClickerK]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 200
$pts = @( @{n='A';x=540;y=360}, @{n='B';x=700;y=360}, @{n='C';x=860;y=360}, @{n='D';x=1020;y=360}, @{n='E';x=540;y=470}, @{n='F';x=700;y=470}, @{n='G';x=860;y=470}, @{n='H';x=540;y=560} )
foreach ($p in $pts) { "click $($p.n) $($p.x) $($p.y)"; [MouseClickerK]::Click($p.x,$p.y); Start-Sleep -Milliseconds 400 }
Start-Sleep -Seconds 1
$root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
$walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
$sb = New-Object System.Text.StringBuilder
function Recurse($node, $depth) {
  if ($null -eq $node) { return }
  if ($depth -gt 6) { return }
  $name = $node.Current.Name
  $rr = $node.Current.BoundingRectangle
  if ($name -and $name.Trim().Length -gt 0) {
    $pad = '  ' * $depth
    [void]$sb.AppendLine("$pad$name | x=$([int]$rr.X) y=$([int]$rr.Y) w=$([int]$rr.Width) h=$([int]$rr.Height)")
  }
  $child = $walker.GetFirstChild($node)
  $c=0
  while ($null -ne $child -and $c -lt 250) {
    Recurse $child ($depth+1)
    $child = $walker.GetNextSibling($child)
    $c++
  }
}
Recurse $root 0
Set-Content -LiteralPath 'C:\Users\Geng\Desktop\test\test\evidence\_session\27_after_start_clicks.txt' -Value $sb.ToString() -Encoding UTF8
'wrote names'
