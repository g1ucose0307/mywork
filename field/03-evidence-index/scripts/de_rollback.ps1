$ErrorActionPreference='Continue'
$script:log=@()
$live="C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Database\SmarTEST.mdb"
$snap="C:\DE_ui\mdb_snapshot\SmarTEST_before_static.mdb"
# 1) 存档 after 快照（含 DE_STATIC1）
Copy-Item $live "C:\DE_ui\mdb_snapshot\SmarTEST_after_static.mdb" -Force
$script:log += ('after_static_hash=' + (Get-FileHash "C:\DE_ui\mdb_snapshot\SmarTEST_after_static.mdb" -Algorithm SHA256).Hash)
# 2) 关闭应用
Get-Process TestExplorer -ErrorAction SilentlyContinue | ForEach-Object { $script:log += ('stop TE pid=' + $_.Id); Stop-Process -Id $_.Id -Force }
Start-Sleep -Seconds 5
# 3) 恢复 MDB
try{ Copy-Item $snap $live -Force -ErrorAction Stop; $script:log += ('restore OK live_hash=' + (Get-FileHash $live -Algorithm SHA256).Hash) }
catch{ $script:log += ('restore FAILED: ' + $_.Exception.Message) }
# 4) 删除测试目录
if(Test-Path 'C:\FcsTests\DE_STATIC1'){
  Remove-Item 'C:\FcsTests\DE_STATIC1' -Recurse -Force -ErrorAction SilentlyContinue
  $script:log += ('DE_STATIC1 removed=' + (-not (Test-Path 'C:\FcsTests\DE_STATIC1')))
}
$script:log += ('FcsTests now: ' + ((Get-ChildItem C:\FcsTests -Directory | Select-Object -ExpandProperty Name) -join ', '))
# 5) 重启
$argList='/workspaces /mode manager /group "SmarTEST" /app "SmartBAR"'
Start-Process -FilePath "C:\Program Files (x86)\Moog\AeroTEST\TestExplorer\TestExplorer.exe" -ArgumentList $argList -WorkingDirectory "C:\Program Files (x86)\Moog\AeroTEST\TestExplorer"
Start-Sleep -Seconds 26
$p=Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$script:log += ('new pid=' + $(if($p){$p.Id}else{'-'}))
$script:log | Out-File 'C:\DE_ui\out\w13_log.txt' -Encoding utf8
'ROLLBACK_DONE' | Out-File 'C:\DE_ui\out\w13_done.txt' -Encoding utf8
