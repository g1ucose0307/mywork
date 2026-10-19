$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32I { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); }
"@
[U32I]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
$win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
$lines=@()
foreach($nm in @('Load','Select RTFE','Create','Delete')){
  $cond=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,$nm)
  $el=$win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$cond)
  if($el){
    $pats=@()
    foreach($pt in $el.GetSupportedPatterns()){ $pats += $pt.ProgrammaticName }
    $r=$el.Current.BoundingRectangle
    $lines += ('{0} | rect={1},{2},{3},{4} | patterns=[{5}]' -f $nm,$r.X,$r.Y,$r.Width,$r.Height,($pats -join ','))
  } else { $lines += ($nm + ' NOT_FOUND') }
}
$lines | Out-File "$out\patterns.txt" -Encoding utf8
