$ErrorActionPreference='Continue'
$dir='D:\DE-evidence\E-03-20261007-ports'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$f="$dir\registry_security_server.txt"
"[Console]::OutputEncoding=[Text.Encoding]::UTF8" | Out-Null
Set-Content -Path $f -Value '' -Encoding UTF8
Add-Content $f "=== HKLM\SOFTWARE\WOW6432Node\FCS Control Systems\Security Server ===" -Encoding UTF8
$k='HKLM:\SOFTWARE\WOW6432Node\FCS Control Systems\Security Server'
Get-ItemProperty $k | Format-List | Out-File $f -Append -Encoding UTF8
Add-Content $f "=== 全域检索 4306 ===" -Encoding UTF8
(reg query "HKLM\SOFTWARE\WOW6432Node\FCS Control Systems" /s /f 4306) | Out-File $f -Append -Encoding UTF8
Add-Content $f "=== 5 个 Moog 服务 ===" -Encoding UTF8
Get-CimInstance Win32_Service | Where-Object { $_.PathName -like '*Moog*' } | Select-Object Name,State,StartMode,PathName | Format-List | Out-File $f -Append -Encoding UTF8
# SHA256SUMS
$lines=@()
Get-ChildItem $dir -File | Where-Object { $_.Name -ne 'SHA256SUMS' } | Sort-Object Name | ForEach-Object {
  $lines += ((Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower() + '  ' + $_.Name)
}
[System.IO.File]::WriteAllLines("$dir\SHA256SUMS", $lines, [System.Text.Encoding]::ASCII)
Write-Output ('E03 files=' + $lines.Count)
Get-ChildItem $dir | Select-Object Name,Length | Format-Table -AutoSize | Out-String
