$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
$win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
$lines=@()
function Walk($el,$depth){
  if($depth -gt 8){ return }
  foreach($e in $el.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){
    try{
      $r=$e.Current.BoundingRectangle
      $lines += ("{0}{1} | name=[{2}] | aid={3} | rect={4},{5},{6},{7}" -f (' '*$depth), $e.Current.ControlType.ProgrammaticName.Replace('ControlType.',''), $e.Current.Name, $e.Current.AutomationId, [int]$r.X,[int]$r.Y,[int]$r.Width,[int]$r.Height)
      Walk $e ($depth+1)
    }catch{}
  }
}
$lines += ('WINDOW rect=' + $win.Current.BoundingRectangle)
Walk $win 0
$lines | Out-File "$out\d1_tree.txt" -Encoding utf8
'TREE_DONE' | Out-File "$out\d1_done.txt" -Encoding utf8
