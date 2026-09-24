Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
function Dump([int]$procId, [string]$out) {
  $root = [System.Windows.Automation.AutomationElement]::FromHandle((Get-Process -Id $procId).MainWindowHandle)
  $walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
  $sb = New-Object System.Text.StringBuilder
  function Recurse($node, $depth) {
    if ($null -eq $node) { return }
    if ($depth -gt 8) { return }
    $name = $node.Current.Name
    $r = $node.Current.BoundingRectangle
    $ctype = $node.Current.ControlType.ProgrammaticName
    $pad = '  ' * $depth
    [void]$sb.AppendLine("$pad$ctype | $name | x=$([int]$r.X) y=$([int]$r.Y) w=$([int]$r.Width) h=$([int]$r.Height)")
    $child = $walker.GetFirstChild($node)
    $count = 0
    while ($null -ne $child -and $count -lt 150) {
      Recurse $child ($depth+1)
      $child = $walker.GetNextSibling($child)
      $count++
    }
  }
  Recurse $root 0
  Set-Content -LiteralPath $out -Value $sb.ToString() -Encoding UTF8
}
Dump 14500 'C:\Users\Geng\Desktop\test\test\evidence\_session\05_sb_rects.txt'
Dump 4260 'C:\Users\Geng\Desktop\test\test\evidence\_session\05_te_rects.txt'
'ok'
