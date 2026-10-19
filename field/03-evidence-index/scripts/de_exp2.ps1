$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32Z {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32Z]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32Z]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32Z]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32Z]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 300
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
}
$ae=[System.Windows.Automation.AutomationElement]
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
$win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
$log=@()
function FindDlg(){ $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,'New rig'); return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c) }
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 300
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 300
ClickXY 69 372; Start-Sleep -Milliseconds 800
ClickXY 429 1235; Start-Sleep -Milliseconds 1500
$dlg=FindDlg
if(-not $dlg){ $log+='DIALOG_NOT_FOUND'; Shot 'e3_notfound'; $log|Out-File "$out\e3_log.txt" -Encoding utf8; exit }
$input=$null;$ok=$null
foreach($e in $dlg.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
  try{ if($e.Current.AutomationId -eq '1047'){$input=$e}; if($e.Current.Name -eq 'OK'){$ok=$e} }catch{}
}
$log += ('before_paste: input_found=' + [bool]$input + ' ok_enabled=' + $(if($ok){$ok.Current.IsEnabled}else{'?'}))
$name='DE_T1_20261007'
Set-Clipboard -Value $name
if($input){
  $r=$input.Current.BoundingRectangle
  ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2))
  Start-Sleep -Milliseconds 400
  [System.Windows.Forms.SendKeys]::SendWait('^a'); Start-Sleep -Milliseconds 150
  [System.Windows.Forms.SendKeys]::SendWait('^v'); Start-Sleep -Milliseconds 700
}
# 读取输入值（若支持 ValuePattern）
$val='(no-value-pattern)'
if($input){
  try{ $vp=$input.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern); $val=$vp.Current.Value }catch{}
}
$log += ('after_paste: value=' + $val)
$log += ('ok_enabled_after=' + $(if($ok){$ok.Current.IsEnabled}else{'?'}))
Shot 'e3_typed'
if($ok -and $ok.Current.IsEnabled){
  $r=$ok.Current.BoundingRectangle
  ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2))
  Start-Sleep -Milliseconds 2500
}
$log += ('dialog_alive=' + [bool](FindDlg))
Shot 'e3_after_ok'
# 刷新列表视图
ClickXY 69 372; Start-Sleep -Milliseconds 1200
Shot 'e3_after_refresh'
$log | Out-File "$out\e3_log.txt" -Encoding utf8
'EXP2_DONE' | Out-File "$out\e3_done.txt" -Encoding utf8
