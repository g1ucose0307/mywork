$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32L {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
  [DllImport("user32.dll")] public static extern IntPtr GetMenu(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetMenuItemCount(IntPtr hm);
  [DllImport("user32.dll")] public static extern bool GetMenuItemRect(IntPtr h, IntPtr hm, uint idx, out RECT r);
  public struct RECT { public int L,T,R,B; }
}
"@
[U32L]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if(-not $p){ 'TE_NOT_FOUND' | Out-File "$out\b1_error.txt" -Encoding utf8; exit 1 }
$h=[IntPtr]$p.MainWindowHandle
[U32L]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 600

function ClickXY([int]$x,[int]$y){
  [U32L]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 250
  [U32L]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32L]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 300
}
$script:walkCount=0
$script:walkLog=''
function Walk($el,$depth){
  if($depth -gt 7 -or $script:walkCount -gt 4000){ return }
  $script:walkCount++
  try {
    $ct=$el.Current.ControlType.ProgrammaticName -replace 'ControlType\.',''
    $nm=$el.Current.Name
    $aid=$el.Current.AutomationId
    $en=$el.Current.IsEnabled
    $r=$el.Current.BoundingRectangle
    $rect=('{0:0},{1:0},{2:0},{3:0}' -f $r.X,$r.Y,$r.Width,$r.Height)
    Add-Content -Path $script:walkLog -Value ('{0}{1} | {2} | id={3} | en={4} | {5}' -f ('  '*$depth),$ct,$nm,$aid,$en,$rect) -Encoding UTF8
  } catch { }
  $kids=$el.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)
  foreach($k in $kids){ Walk $k ($depth+1) }
}
function Capture([string]$name,[int]$waitMs=1200){
  Start-Sleep -Milliseconds $waitMs
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
  $win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
  $script:walkLog="$out\$name`_uia.txt"
  Set-Content -Path $script:walkLog -Value '' -Encoding UTF8
  $script:walkCount=0
  Walk $win 0
  ('nodes=' + $script:walkCount) | Add-Content -Path $script:walkLog -Encoding UTF8
  Start-Sleep -Milliseconds 200
}
function PressEsc(){ [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 700 }

# 1) 导航页
ClickXY 69 264;  Capture 'b1_uiv105_overview'
ClickXY 69 882;  Capture 'b1_uiv206_safeguarding'
ClickXY 69 1086; Capture 'b1_uiv208_spectrum'
ClickXY 69 372;  Capture 'b1_uiv201_select_test'
# 2) 菜单（按菜单栏矩形逐项点击）
$hm=[U32L]::GetMenu($h)
$cnt=[U32L]::GetMenuItemCount($hm)
('[menu] count=' + $cnt) | Out-File "$out\b1_menu.txt" -Encoding utf8
for($i=0; $i -lt $cnt; $i++){
  $r=New-Object U32L+RECT
  $ok=[U32L]::GetMenuItemRect($h,$hm,[uint32]$i,[ref]$r)
  if($ok){
    $cx=[int](($r.L+$r.R)/2); $cy=[int](($r.T+$r.B)/2)
    ('item {0}: {1},{2},{3},{4} -> click {5},{6}' -f $i,$r.L,$r.T,$r.R,$r.B,$cx,$cy) | Add-Content "$out\b1_menu.txt" -Encoding utf8
    ClickXY $cx $cy
    Capture ("b1_uiv102_menu$i") 900
    PressEsc
  }
}
# 3) 新建对话框
ClickXY 428 1223;  Capture 'b1_uiv501_new_rig' 1500
PressEsc
ClickXY 893 1223;  Capture 'b1_uiv502_new_config' 1500
PressEsc
ClickXY 1695 1223; Capture 'b1_uiv503_new_test' 1500
PressEsc
# 4) 确认/警告框（不选中任何行直接点 Delete，安全）
ClickXY 69 372
Start-Sleep -Milliseconds 800
ClickXY 550 1223; Capture 'b1_uiv507_delete_prompt' 1500
PressEsc
# 5) 收尾状态
ClickXY 69 372; Capture 'b1_final_state' 1000
('BATCH_DONE') | Out-File "$out\b1_done.txt" -Encoding utf8
