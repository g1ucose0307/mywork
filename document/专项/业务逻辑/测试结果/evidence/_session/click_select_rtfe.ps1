Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$root = [System.Windows.Automation.AutomationElement]::FromHandle((Get-Process -Id 25388).MainWindowHandle)
$cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, 'Select RTFE')
$btn = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
if ($null -eq $btn) { 'NO Select RTFE'; exit 1 }
$inv = $btn.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
if ($null -ne $inv) { $inv.Invoke(); 'invoked Select RTFE' } else {
  $pt = $btn.GetClickablePoint()
  [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point([int]$pt.X, [int]$pt.Y)
  'no invoke, has point ' + $pt.ToString()
}
Start-Sleep -Seconds 1
$walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
$sb = New-Object System.Text.StringBuilder
function Recurse($node, $depth) {
  if ($null -eq $node) { return }
  if ($depth -gt 8) { return }
  $name = $node.Current.Name
  $ctype = $node.Current.ControlType.ProgrammaticName
  $en = $node.Current.IsEnabled
  $pad = '  ' * $depth
  [void]$sb.AppendLine("$pad$ctype | $name | enabled=$en")
  $child = $walker.GetFirstChild($node)
  $count = 0
  while ($null -ne $child -and $count -lt 120) {
    Recurse $child ($depth+1)
    $child = $walker.GetNextSibling($child)
    $count++
  }
}
Recurse $root 0
Set-Content -LiteralPath 'C:\Users\Geng\Desktop\test\test\evidence\_session\04_sb_after_select_rtfe.txt' -Value $sb.ToString() -Encoding UTF8
'wrote dump len=' + $sb.Length
