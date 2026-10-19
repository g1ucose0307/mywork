$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32U {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32U]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32U]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32U]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32U]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
function TopWindows($tag){
  foreach($w in $ae::RootElement.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){
    try{ $script:log += ("TOP[$tag] pid=" + $w.Current.ProcessId + " name=[" + $w.Current.Name + "] cls=" + $w.Current.ClassName) }catch{}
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
  $script:log += ("$tag : name_len=" + $name.Length + " ok_enabled=" + $en)
  Shot ($tag + '_typed')
  if($en){
    $r=$ok.Current.BoundingRectangle
    ClickXY ([int]($r.X + $r.Width/2)) ([int]($r.Y + $r.Height/2))
    Start-Sleep -Milliseconds 900
  }
  Shot ($tag + '_after_ok')
  $script:log += ("$tag : dlg_alive=" + [bool](FindDlg))
  TopWindows $tag
  Start-Sleep -Milliseconds 800
}
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 300
ClickXY 69 372; Start-Sleep -Milliseconds 800
TryCreate ('DE_L51_' + ('A'*44)) 'f_l51'
TryCreate ('台架测试甲') 'f_cjk'
TryCreate ('DE_IL\A/B:C*D?E"F<G>H|I') 'f_illegal'
$script:log | Out-File "$out\e6_log.txt" -Encoding utf8
'EXP6_DONE' | Out-File "$out\e6_done.txt" -Encoding utf8
