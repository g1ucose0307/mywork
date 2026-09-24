Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Get-Process TestExplorer | Select-Object Id,ProcessName,MainWindowTitle,MainWindowHandle | Format-Table -AutoSize
$hwnd = [IntPtr]264446
$root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
Write-Output ('root=' + $root.Current.Name + ' x=' + [int]$root.Current.BoundingRectangle.X + ' y=' + [int]$root.Current.BoundingRectangle.Y)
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
Set-Content -LiteralPath 'C:\Users\Geng\Desktop\test\test\evidence\_session\18_now.txt' -Value $sb.ToString() -Encoding UTF8
'wrote'
