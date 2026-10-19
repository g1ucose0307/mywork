$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32V {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32V]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32V]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32V]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32V]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
function CreateRig([string]$name){
  ClickXY 429 1235; Start-Sleep -Milliseconds 1200
  $dlg=FindDlg
  if(-not $dlg){ $log += ("$name : DIALOG_NOT_FOUND"); return }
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
  $log += ("{0} (len={1}) : ok_enabled={2}" -f $name,$name.Length,$en)
  if($en){
    $r=$ok.Current.BoundingRectangle
    ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2))
    Start-Sleep -Milliseconds 1800
  }
  $log += ("  dialog_alive_after=" + [bool](FindDlg))
}
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 300
ClickXY 69 372; Start-Sleep -Milliseconds 800
CreateRig ('DE_L32_' + ('A'*25))
CreateRig ('DE_L50_' + ('A'*43))
CreateRig ('DE_L51_' + ('A'*44))
CreateRig ('DE_L64_' + ('A'*57))
Shot 'e5_after_all'
$log | Out-File "$out\e5_log.txt" -Encoding utf8
'EXP5_DONE' | Out-File "$out\e5_done.txt" -Encoding utf8
