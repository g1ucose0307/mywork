Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$hwnd = [IntPtr]264446
$root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
$el = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, 'Select I/O Boards')))
"found=$($null -ne $el) enabled=$($el.Current.IsEnabled) offscreen=$($el.Current.IsOffscreen) type=$($el.Current.ControlType.ProgrammaticName)"
$patterns = $el.GetSupportedPatterns()
foreach ($pat in $patterns) { "pattern $($pat.ProgrammaticName)" }
try {
  $inv = $el.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
  $inv.Invoke()
  'invoked'
} catch { "invoke fail: $_" }
try {
  $sel = $el.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern)
  $sel.Select()
  'selected'
} catch { "select fail: $_" }
Start-Sleep -Seconds 1
$root2 = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
$info = $root2.FindFirst([System.Windows.Automation.TreeScope]::Descendants, (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, 'Select I/O Boards')))
# get current page title from SmartBAR Info area by names
$names = @('Select TEST','Select RTFE','Select Controllers','Select I/O Boards','Calibrate Controllers','Setup Safeguarding','Tune Controllers','Define Spectrum','Operate Test','Overview')
foreach ($n in $names) {
  $hits = $root2.FindAll([System.Windows.Automation.TreeScope]::Descendants, (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, $n)))
  "hits $n = $($hits.Count)"
}
