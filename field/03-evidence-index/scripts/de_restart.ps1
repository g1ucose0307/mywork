$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32O {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
}
"@
[U32O]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$script:log=@()
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
}
# 关前快照
Copy-Item "C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Database\SmarTEST.mdb" "C:\DE_ui\mdb_snapshot\SmarTEST_before_restart.mdb" -Force
$script:log += 'snapshot_before_restart done'
# 正常关闭
$p = Get-Process TestExplorer -ErrorAction SilentlyContinue | Select-Object -First 1
if($p){
  $script:log += ('closing pid=' + $p.Id)
  $p.CloseMainWindow() | Out-Null
  $t=0
  while(-not $p.HasExited -and $t -lt 40){ Start-Sleep -Seconds 1; $t++ }
  if(-not $p.HasExited){ $script:log += 'graceful timeout -> Stop-Process'; Stop-Process -Id $p.Id -Force; Start-Sleep -Seconds 3 }
  $script:log += ('exited after ' + $t + 's')
}
Start-Sleep -Seconds 4
# 关后 MDB 哈希（Jet flush 后）
Copy-Item "C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Database\SmarTEST.mdb" "C:\DE_ui\mdb_snapshot\SmarTEST_after_close.mdb" -Force
$script:log += ('after_close_hash=' + (Get-FileHash "C:\DE_ui\mdb_snapshot\SmarTEST_after_close.mdb" -Algorithm SHA256).Hash)
# 重新启动
Start-Process "C:\Program Files (x86)\Moog\AeroTEST\TestExplorer\TestExplorer.exe"
Start-Sleep -Seconds 25
$p2 = Get-Process TestExplorer -ErrorAction SilentlyContinue | Select-Object -First 1
$script:log += ('new pid=' + $(if($p2){$p2.Id}else{'NONE'}) + ' mainwin=' + $(if($p2){$p2.MainWindowHandle}else{'-'}))
Shot 'restart_after'
# UIA 快照（窗口标题）
$ae=[System.Windows.Automation.AutomationElement]
foreach($w in $ae::RootElement.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){
  try{ if($w.Current.ProcessId -eq $p2.Id){ $script:log += ('TOP name=[' + $w.Current.Name + '] rect=' + $w.Current.BoundingRectangle) } }catch{}
}
$script:log | Out-File "$out\e12_log.txt" -Encoding utf8
'RESTART_DONE' | Out-File "$out\e12_done.txt" -Encoding utf8
