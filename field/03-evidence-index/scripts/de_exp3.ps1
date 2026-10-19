$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32W {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32W]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32W]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32W]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32W]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
ClickXY 69 372; Start-Sleep -Milliseconds 800
ClickXY 429 1235; Start-Sleep -Milliseconds 1500
$dlg=FindDlg
if(-not $dlg){ $log+='DIALOG_NOT_FOUND'; $log|Out-File "$out\e4_log.txt" -Encoding utf8; exit }
$input=$null;$ok=$null
foreach($e in $dlg.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
  try{ if($e.Current.AutomationId -eq '1047'){$input=$e}; if($e.Current.Name -eq 'OK'){$ok=$e} }catch{}
}
$log += ('ok_enabled_initial=' + $(if($ok){$ok.Current.IsEnabled}else{'?'}))
$long='DE_D1_' + ('A' * 74)
Set-Clipboard -Value $long
if($input){
  $r=$input.Current.BoundingRectangle
  ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2))
  Start-Sleep -Milliseconds 400
  [System.Windows.Forms.SendKeys]::SendWait('^a'); Start-Sleep -Milliseconds 150
  [System.Windows.Forms.SendKeys]::SendWait('^v'); Start-Sleep -Milliseconds 700
}
$log += ('ok_enabled_after_paste=' + $(if($ok){$ok.Current.IsEnabled}else{'?'}))
Shot 'e4_longname_typed'
if($ok -and $ok.Current.IsEnabled){
  $r=$ok.Current.BoundingRectangle
  ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2))
  Start-Sleep -Milliseconds 2500
}
$log += ('dialog_alive_after_ok=' + [bool](FindDlg))
# 列出当前 TE 主窗口下所有 Window 类型后代（找可能的错误框）
$wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
foreach($e in $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,$wc)){
  try{ $log += ('win_descendant: name=[' + $e.Current.Name + '] rect=' + $e.Current.BoundingRectangle) }catch{}
}
Shot 'e4_after_ok'
ClickXY 69 372; Start-Sleep -Milliseconds 1200
Shot 'e4_after_refresh'
$log | Out-File "$out\e4_log.txt" -Encoding utf8
'EXP3_DONE' | Out-File "$out\e4_done.txt" -Encoding utf8
