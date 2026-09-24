Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$sig = @"
using System;
using System.Runtime.InteropServices;
public class MouseClickerG {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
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
[MouseClickerG]::ShowWindow($hwnd, 9)
[MouseClickerG]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 250
# Save Configuration at 582,861 size 204x38 -> center 684,880
[MouseClickerG]::Click(684,880)
Start-Sleep -Seconds 2
# Operate Test sidebar 319,845 size 114x58 -> 376,874
[MouseClickerG]::Click(376,874)
Start-Sleep -Seconds 2
$root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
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
  while ($null -ne $child -and $c -lt 240) {
    Recurse $child ($depth+1)
    $child = $walker.GetNextSibling($child)
    $c++
  }
}
Recurse $root 0
Set-Content -LiteralPath 'C:\Users\Geng\Desktop\test\test\evidence\_session\24_after_save_operate.txt' -Value $sb.ToString() -Encoding UTF8
Get-Process TestExplorer | Select-Object Id,MainWindowTitle | Format-Table -AutoSize
'wrote'
