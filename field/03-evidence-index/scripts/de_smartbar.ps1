$ErrorActionPreference='Continue'
$script:log=@()
Get-Process TestExplorer -ErrorAction SilentlyContinue | ForEach-Object { $script:log += ('kill pid=' + $_.Id); Stop-Process -Id $_.Id -Force }
Start-Sleep -Seconds 3
$argList = '/workspaces /mode manager /group "SmarTEST" /app "SmartBAR"'
Start-Process -FilePath "C:\Program Files (x86)\Moog\AeroTEST\TestExplorer\TestExplorer.exe" -ArgumentList $argList -WorkingDirectory "C:\Program Files (x86)\Moog\AeroTEST\TestExplorer"
Start-Sleep -Seconds 25
$p=Get-Process TestExplorer -ErrorAction SilentlyContinue | Select-Object -First 1
$script:log += ('new pid=' + $(if($p){$p.Id}else{'-'}) + ' title=[' + $(if($p){$p.MainWindowTitle}else{''}) + ']')
$script:log | Out-File "C:\DE_ui\out\e13_log.txt" -Encoding utf8
'SMARTBAR_DONE' | Out-File "C:\DE_ui\out\e13_done.txt" -Encoding utf8
