$ErrorActionPreference='Continue'
$script:log=@()
$live = "C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Database\SmarTEST.mdb"
$snap = "C:\DE_ui\mdb_snapshot\SmarTEST_before_20261007.mdb"
# 1) 关闭 TestExplorer
Get-Process TestExplorer -ErrorAction SilentlyContinue | ForEach-Object { $script:log += ('stop TE pid=' + $_.Id); Stop-Process -Id $_.Id -Force }
Start-Sleep -Seconds 4
# 2) 拷贝前检查
$script:log += ('snap_hash=' + (Get-FileHash $snap -Algorithm SHA256).Hash)
# 3) 覆盖恢复
try {
  Copy-Item $snap $live -Force -ErrorAction Stop
  $script:log += ('restore OK, live_hash=' + (Get-FileHash $live -Algorithm SHA256).Hash)
} catch {
  $script:log += ('restore FAILED: ' + $_.Exception.Message)
  # 尝试停掉 host 再试
  Get-Process smartest -ErrorAction SilentlyContinue | ForEach-Object { $script:log += ('stop host pid=' + $_.Id); Stop-Process -Id $_.Id -Force }
  Start-Sleep -Seconds 4
  try { Copy-Item $snap $live -Force -ErrorAction Stop; $script:log += ('restore OK(2), live_hash=' + (Get-FileHash $live -Algorithm SHA256).Hash) }
  catch { $script:log += ('restore FAILED(2): ' + $_.Exception.Message) }
}
# 4) 重启 SmartBAR
$argList = '/workspaces /mode manager /group "SmarTEST" /app "SmartBAR"'
Start-Process -FilePath "C:\Program Files (x86)\Moog\AeroTEST\TestExplorer\TestExplorer.exe" -ArgumentList $argList -WorkingDirectory "C:\Program Files (x86)\Moog\AeroTEST\TestExplorer"
Start-Sleep -Seconds 25
$p=Get-Process TestExplorer -ErrorAction SilentlyContinue | Select-Object -First 1
$script:log += ('new pid=' + $(if($p){$p.Id}else{'-'}) + ' title=[' + $(if($p){$p.MainWindowTitle}else{''}) + ']')
$script:log | Out-File "C:\DE_ui\out\e14_log.txt" -Encoding utf8
'RESTORE_DONE' | Out-File "C:\DE_ui\out\e14_done.txt" -Encoding utf8
