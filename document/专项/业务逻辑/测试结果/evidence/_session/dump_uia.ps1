Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
function Dump([IntPtr]$hwnd, [string]$out) {
  $el = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
  $walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
  $sb = New-Object System.Text.StringBuilder
  function Recurse([System.Windows.Automation.AutomationElement]$node, [int]$depth) {
    if ($null -eq $node) { return }
    if ($depth -gt 10) { return }
    $name = $node.Current.Name
    $ctype = $node.Current.ControlType.ProgrammaticName
    $en = $node.Current.IsEnabled
    $pad = '  ' * $depth
    [void]$sb.AppendLine("$pad$ctype | $name | enabled=$en")
    $child = $walker.GetFirstChild($node)
    $count = 0
    while ($null -ne $child -and $count -lt 80) {
      Recurse $child ($depth + 1)
      $child = $walker.GetNextSibling($child)
      $count++
    }
  }
  Recurse $el 0
  Set-Content -LiteralPath $out -Value $sb.ToString() -Encoding UTF8
  Write-Output ("wrote $out len=" + $sb.Length)
}
$te = (Get-Process -Id 27080).MainWindowHandle
$sbh = (Get-Process -Id 25388).MainWindowHandle
Dump $te 'C:\Users\Geng\Desktop\test\test\evidence\_session\03_te_uia.txt'
Dump $sbh 'C:\Users\Geng\Desktop\test\test\evidence\_session\03_sb_uia.txt'
