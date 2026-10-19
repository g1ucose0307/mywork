$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32R {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32R]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32R]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 220
  [U32R]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32R]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
function ConfirmDialogText(){
  $wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
  $w=$win.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$wc)
  if(-not $w){ return '' }
  $t=''
  foreach($b in $w.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
    try{ if($b.Current.ControlType -eq [System.Windows.Automation.ControlType]::Pane -and $b.Current.Name -ne ''){ $t += $b.Current.Name + ' ; ' } }catch{}
  }
  return $t
}
# 当前有一个已打开的 'Delete Rig de_dup?' 确认框 → 点确定
ClickXY 961 712; Start-Sleep -Milliseconds 1200
$script:log += ('after_confirm_de_dup dialogText=[' + (ConfirmDialogText) + ']')
# 剩余 7 个测试 rig：自下而上
$targets = @(
  @{y=503; label='DE_DUP#2'},
  @{y=479; label='DE_DUP#1'},
  @{y=455; label='DE_IL'},
  @{y=431; label='CJK'},
  @{y=407; label='DE_L50'},
  @{y=383; label='DE_L32'},
  @{y=359; label='DE_T1'}
)
foreach($t in $targets){
  ClickXY 200 $t.y; Start-Sleep -Milliseconds 400
  ClickXY 550 1223; Start-Sleep -Milliseconds 1300
  $txt = ConfirmDialogText
  $script:log += ($t.label + ' confirm=[' + $txt + ']')
  ClickXY 961 712; Start-Sleep -Milliseconds 1100
}
Shot 'del_all_final'
$script:log | Out-File "$out\e9_log.txt" -Encoding utf8
'DEL2_DONE' | Out-File "$out\e9_done.txt" -Encoding utf8
