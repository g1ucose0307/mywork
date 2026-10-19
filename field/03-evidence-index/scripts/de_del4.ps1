$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32Q {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32Q]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32Q]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 220
  [U32Q]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32Q]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
function DialogInfo(){
  $w=FindDialog
  if(-not $w){ return @{ok=$false} }
  $dr=$w.Current.BoundingRectangle
  $text=''; $btns=@()
  foreach($b in $w.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
    try{
      $r=$b.Current.BoundingRectangle
      if($b.Current.ControlType -eq [System.Windows.Automation.ControlType]::Pane){
        if($r.Height -ge 20 -and $r.Height -le 60 -and $r.Width -ge 60 -and ($r.Y + $r.Height/2) -gt ($dr.Y + $dr.Height*0.6)){ $btns += $b }
        elseif($b.Current.Name -ne ''){ $text += $b.Current.Name + ' | ' }
      }
    }catch{}
  }
  $sorted = $btns | Sort-Object { $_.Current.BoundingRectangle.X }
  return @{ok=$true; text=$text; buttons=$sorted; dlg=$w}
}
function ClickButton($info,[int]$idx){
  if(-not $info.ok){ $script:log += 'no dialog'; return }
  if($info.buttons.Count -le $idx){ $script:log += 'no button at index'; return }
  $b=$info.buttons[$idx]
  $r=$b.Current.BoundingRectangle
  ClickXY ([int]($r.X + $r.Width/2)) ([int]($r.Y + $r.Height/2))
  Start-Sleep -Milliseconds 1000
}
function DeleteRow([int]$y,[string]$tag){
  ClickXY 200 $y; Start-Sleep -Milliseconds 450
  ClickXY 550 1223; Start-Sleep -Milliseconds 1400
  $info=DialogInfo
  if(-not $info.ok){ $script:log += ($tag + ' : NO_CONFIRM_DIALOG'); return }
  $script:log += ($tag + ' confirm=[' + $info.text + ']')
  if($info.text -match 'Example Rig|123|321|234'){
    $script:log += ($tag + ' : SAFETY_ABORT (baseline name)')
    if($info.buttons.Count -gt 1){ ClickButton $info 1 }
    return
  }
  ClickButton $info 0
  $info2=DialogInfo
  $script:log += ($tag + ' dialog_gone=' + (-not $info2.ok))
}
# 先处理当前打开的 DE_IL 确认框
$cur=DialogInfo
if($cur.ok){ $script:log += ('DE_IL pending confirm=[' + $cur.text + ']'); ClickButton $cur 0; $script:log += ('DE_IL dialog_gone=' + (-not (DialogInfo).ok)) }
# 剩余 6 个测试 rig（自下而上，行距 24，首行中心 y=263.5）
DeleteRow 479 'row9_DE_DUP'
DeleteRow 455 'row8_DE_DUP'
DeleteRow 431 'row7_CJK'
DeleteRow 407 'row6_DE_L50'
DeleteRow 383 'row5_DE_L32'
DeleteRow 359 'row4_DE_T1'
Shot 'del4_final'
$script:log | Out-File "$out\e10_log.txt" -Encoding utf8
'DEL4_DONE' | Out-File "$out\e10_done.txt" -Encoding utf8
