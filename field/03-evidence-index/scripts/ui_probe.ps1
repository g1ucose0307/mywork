[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$ProgressPreference='SilentlyContinue'
$out = 'C:\DE_ui'
New-Item -ItemType Directory -Force -Path $out | Out-Null
$log = @()
$log += "采集时间=" + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
$log += "会话用户=" + (Get-CimInstance Win32_ComputerSystem).UserName
$log += "explorer=" + ((Get-Process explorer | ForEach-Object { $_.SessionId }) -join ',')
$log += "分辨率=" + [System.Windows.Forms.SystemInformation]::VirtualScreen
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$b = [System.Windows.Forms.SystemInformation]::VirtualScreen
$bmp = New-Object System.Drawing.Bitmap($b.Width,$b.Height)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
$bmp.Save("$out\probe_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
$log += "截图已保存"
$log += "--- 顶层窗口 ---"
Get-Process | Where-Object { $_.MainWindowTitle } | ForEach-Object { $log += ("{0} | pid={1} | {2}" -f $_.ProcessName,$_.Id,$_.MainWindowTitle) }
$log | Out-File "$out\probe.txt" -Encoding utf8
"done" | Out-File "$out\probe_done.txt" -Encoding utf8
