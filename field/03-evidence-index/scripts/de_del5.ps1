$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32P {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32P]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32P]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 220
  [U32P]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32P]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 320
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
function FindDialog(){
  $wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
  return $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$wc)
}
function DialogButtons(){
  $w=FindDialog; if(-not $w){ return $null }
  $dr=$w.Current.BoundingRectangle; $btns=@()
  foreach($b in $w.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
    try{
      $r=$b.Current.BoundingRectangle
      if($b.Current.ControlType -eq [System.Windows.Automation.ControlType]::Pane -and ($r.Y+$r.Height/2) -gt ($dr.Y+$dr.Height*0.6) -and $r.Height -ge 20 -and $r.Width -ge 60){ $btns += $b }
    }catch{}
  }
  return ($btns | Sort-Object { $_.Current.BoundingRectangle.X })
}
# 选择 DE_DUP（当前第5行, y≈359.5）
ClickXY 200 359; Start-Sleep -Milliseconds 500
Shot 'dup_select'
ClickXY 550 1223; Start-Sleep -Milliseconds 1500
Shot 'dup_confirm'
$btns=DialogButtons
if($btns){ $script:log += ('buttons=' + $btns.Count + ' first_rect=' + $btns[0].Current.BoundingRectangle) } else { $script:log += 'NO_DIALOG' }
if($btns){
  $r=$btns[0].Current.BoundingRectangle
  ClickXY ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2))
  Start-Sleep -Milliseconds 1500
}
Shot 'dup_after_ok'
$d2=FindDialog
$script:log += ('dialog_after=' + [bool]$d2)
ClickXY 69 372; Start-Sleep -Milliseconds 1200
Shot 'dup_list_final'
$script:log | Out-File "$out\e11_log.txt" -Encoding utf8
'DEL5_DONE' | Out-File "$out\e11_done.txt" -Encoding utf8
