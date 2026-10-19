$ErrorActionPreference='Continue'
$out='C:\DE_ui\out'; New-Item -ItemType Directory -Force -Path $out | Out-Null
Start-Process -FilePath 'C:\Program Files (x86)\Moog\AeroTEST\TestExplorer\SmartBAR.lnk'
Start-Sleep -Seconds 25
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$b=[System.Windows.Forms.SystemInformation]::VirtualScreen
$bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
$bmp.Save("$out\smartbar_launch.png",[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose();$bmp.Dispose()
Get-Process TestExplorer -ErrorAction SilentlyContinue | Select-Object Id,SessionId,MainWindowTitle | Format-List | Out-File "$out\smartbar_win.txt" -Encoding utf8
Get-Process | Where-Object {$_.MainWindowTitle} | ForEach-Object { "{0} | {1} | {2}" -f $_.ProcessName,$_.Id,$_.MainWindowTitle } | Out-File "$out\windows_after.txt" -Encoding utf8
'launch_done' | Out-File "$out\launch_done.txt" -Encoding utf8
