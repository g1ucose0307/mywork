$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32T {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32T]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32T]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32T]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32T]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
$script:log=@()
function FindDlg(){ $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,'New rig'); return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$c) }
function DumpWindows($tag){
  $wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
  foreach($e in $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,$wc)){
    try{ $script:log += ("CHILD[$tag] name=[" + $e.Current.Name + "] cls=" + $e.Current.ClassName + " rect=" + $e.Current.BoundingRectangle) }catch{}
  }
  foreach($w in $ae::RootElement.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){
    try{ if($w.Current.ProcessId -eq $p.Id){ $script:log += ("TOP[$tag] name=[" + $w.Current.Name + "] cls=" + $w.Current.ClassName) } }catch{}
  }
}
function TryCreate([string]$name,[string]$tag){
  ClickXY 429 1235; Start-Sleep -Milliseconds 1200
  $dlg=FindDlg
  if(-not $dlg){ $script:log += ("$tag : DIALOG_NOT_FOUND"); return }
  $input=$null;$ok=$null
  foreach($e in $dlg.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
    try{ if($e.Current.AutomationId -eq '1047'){$input=$e}; if($e.Current.Name -eq 'OK'){$ok=$e} }catch{}
  }
  Set-Clipboard -Value $name
  if($input){
    $r=$input.Current.BoundingRectangle
    ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2))
    Start-Sleep -Milliseconds 350
    [System.Windows.Forms.SendKeys]::SendWait('^a'); Start-Sleep -Milliseconds 120
    [System.Windows.Forms.SendKeys]::SendWait('^v'); Start-Sleep -Milliseconds 600
  }
  $en = if($ok){$ok.Current.IsEnabled}else{$false}
  $script:log += ("$tag : name=$name ok_enabled=$en")
  if($en){
    $r=$ok.Current.BoundingRectangle
    ClickXY ([int]($r.X + $r.Width/2)) ([int]($r.Y + $r.Height/2))
    Start-Sleep -Milliseconds 1300
  }
  Shot ($tag + '_after_ok')
  DumpWindows $tag
  $script:log += ("$tag : dlg_alive=" + [bool](FindDlg))
}
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 300
ClickXY 69 372; Start-Sleep -Milliseconds 800
TryCreate 'DE_DUP' 'd1_first'
TryCreate 'DE_DUP' 'd2_dup'
# 若有模态框，回车消掉，再看对话框状态
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 700
Shot 'd2_after_enter'
$script:log += ('d2 dlg_alive_after_enter=' + [bool](FindDlg))
if(FindDlg){ [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 500; Shot 'd2_after_esc'; $script:log += ('d2 dlg_alive_after_esc=' + [bool](FindDlg)) }
TryCreate 'de_dup' 'd3_case'
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 700
Shot 'd3_after_enter'
$script:log += ('d3 dlg_alive_after_enter=' + [bool](FindDlg))
if(FindDlg){ [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 500; Shot 'd3_after_esc'; $script:log += ('d3 dlg_alive_after_esc=' + [bool](FindDlg)) }
ClickXY 69 372; Start-Sleep -Milliseconds 1000
Shot 'd_all_refresh'
$script:log | Out-File "$out\e7_log.txt" -Encoding utf8
'EXP7_DONE' | Out-File "$out\e7_done.txt" -Encoding utf8
