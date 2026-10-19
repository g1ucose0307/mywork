$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32Y {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32Y]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32Y]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32Y]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32Y]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
function FindDlg(){
  $cond=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,'New rig')
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$cond)
}
# 清状态
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 300
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 300
ClickXY 69 372; Start-Sleep -Milliseconds 800
# 点 Rigs Create
ClickXY 429 1235; Start-Sleep -Milliseconds 1500
$dlg=FindDlg
if(-not $dlg){ $log += 'DIALOG_NOT_FOUND'; Shot 'e1b_notfound'; $log | Out-File "$out\e1b_log.txt" -Encoding utf8; exit }
$log += ('dialog_rect=' + $dlg.Current.BoundingRectangle)
$input=$null;$ok=$null;$cancel=$null
foreach($e in $dlg.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
  try{
    if($e.Current.AutomationId -eq '1047'){ $input=$e }
    if($e.Current.Name -eq 'OK'){ $ok=$e }
    if($e.Current.Name -eq 'Cancel'){ $cancel=$e }
  }catch{}
}
if($input){ $log += ('input_rect=' + $input.Current.BoundingRectangle) }
if($ok){ $log += ('ok_rect=' + $ok.Current.BoundingRectangle) }
if($cancel){ $log += ('cancel_rect=' + $cancel.Current.BoundingRectangle) }
Shot 'e1b_dialog'
$long = 'DE_D1_' + ('A' * 74)
Set-Clipboard -Value $long
if($input){
  $r=$input.Current.BoundingRectangle
  ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2))
  Start-Sleep -Milliseconds 400
  [System.Windows.Forms.SendKeys]::SendWait('^a'); Start-Sleep -Milliseconds 150
  [System.Windows.Forms.SendKeys]::SendWait('^v'); Start-Sleep -Milliseconds 600
}
Shot 'e1b_longname_typed'
$log += ('longname_len=' + $long.Length)
if($ok){
  $r=$ok.Current.BoundingRectangle
  ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2))
  Start-Sleep -Milliseconds 2000
}
Shot 'e1b_after_ok'
$log += ('dialog_alive_after_ok=' + [bool](FindDlg))
$log | Out-File "$out\e1b_log.txt" -Encoding utf8
'EXP1B_DONE' | Out-File "$out\e1b_done.txt" -Encoding utf8
