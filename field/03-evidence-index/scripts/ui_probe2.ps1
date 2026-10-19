$ErrorActionPreference = 'Continue'
$out = 'C:\DE_ui'
New-Item -ItemType Directory -Force -Path $out | Out-Null
try {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    $log = @()
    $log += "time=" + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    $log += "user=" + (Get-CimInstance Win32_ComputerSystem).UserName
    $log += "session=" + (Get-Process -Id $PID).SessionId
    $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $log += "screen=" + $b.Width + "x" + $b.Height
    $bmp = New-Object System.Drawing.Bitmap($b.Width, $b.Height)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $bmp.Save("$out\probe_screen.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    $log += "screenshot=ok"
    $log += "--- windows ---"
    Get-Process | Where-Object { $_.MainWindowTitle } | ForEach-Object { $log += ("{0} | pid={1} | {2}" -f $_.ProcessName, $_.Id, $_.MainWindowTitle) }
    $log | Out-File "$out\probe.txt" -Encoding utf8
    "done" | Out-File "$out\probe_done.txt" -Encoding utf8
} catch {
    ("ERROR: " + $_.Exception.ToString()) | Out-File "$out\probe_error.txt" -Encoding utf8
    exit 1
}
