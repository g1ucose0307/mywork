$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32X {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32X]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; New-Item -ItemType Directory -Force -Path $out | Out-Null
function ClickXY([int]$x,[int]$y){
  [U32X]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32X]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32X]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
function FindWin([string]$titlePattern){
  $root=$ae::RootElement
  foreach($w in $root.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){
    try { if($w.Current.Name -like $titlePattern){ return $w } } catch {}
  }
  return $null
}
# 1) 回 Select Test 页；点 Rigs Create
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
[System.Windows.Forms.SendKeys]::SendWait('{ESC}') | Out-Null
Start-Sleep -Milliseconds 300
ClickXY 69 372   # Select TEST 导航
Start-Sleep -Milliseconds 1200
Shot 'e1_select_test_page'
ClickXY 428 1223 # Rigs Create 按钮
Start-Sleep -Milliseconds 1500
Shot 'e1_dialog_open'
# 2) 定位对话框及其控件
$dlg = FindWin '*New rig*'
$log = @()
if($dlg){
  $log += ('dialog_rect=' + $dlg.Current.BoundingRectangle)
  $all = $dlg.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)
  $input=$null; $ok=$null; $cancel=$null
  foreach($e in $all){
    try {
      $aid=$e.Current.AutomationId; $nm=$e.Current.Name
      if($aid -eq '1047'){ $input=$e }
      if($nm -eq 'OK'){ $ok=$e }
      if($nm -eq 'Cancel'){ $cancel=$e }
    } catch {}
  }
  if($input){ $log += ('input_rect=' + $input.Current.BoundingRectangle) }
  if($ok){ $log += ('ok_rect=' + $ok.Current.BoundingRectangle) }
  if($cancel){ $log += ('cancel_rect=' + $cancel.Current.BoundingRectangle) }
  # 3) 粘贴长名称（80 字符）
  $long = 'DE_D1_' + ('A' * 74)
  Set-Clipboard -Value $long
  if($input){
    $r=$input.Current.BoundingRectangle
    ClickXY ([int]($r.X + $r.Width/2)) ([int]($r.Y + $r.Height/2))
    Start-Sleep -Milliseconds 400
    [System.Windows.Forms.SendKeys]::SendWait('^a')
    Start-Sleep -Milliseconds 150
    [System.Windows.Forms.SendKeys]::SendWait('^v')
    Start-Sleep -Milliseconds 600
  }
  Shot 'e1_longname_typed'
  $log += ('longname=' + $long + ' len=' + $long.Length)
  # 4) 点 OK
  if($ok){
    $r=$ok.Current.BoundingRectangle
    ClickXY ([int]($r.X + $r.Width/2)) ([int]($r.Y + $r.Height/2))
    Start-Sleep -Milliseconds 2000
  }
  Shot 'e1_after_ok'
  $dlg2 = FindWin '*New rig*'
  $log += ('dialog_alive_after_ok=' + [bool]$dlg2)
} else {
  $log += 'DIALOG_NOT_FOUND'
  Shot 'e1_dialog_notfound'
}
$log | Out-File "$out\e1_log.txt" -Encoding utf8
'EXP1_DONE' | Out-File "$out\e1_done.txt" -Encoding utf8
