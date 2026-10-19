$ErrorActionPreference='Continue'
$script:log=@()
$root='D:\DE-evidence\E-02-20261007-rig-create'
New-Item -ItemType Directory -Force -Path "$root\screenshots","$root\logs","$root\data_diff" | Out-Null
# 文档
Copy-Item 'C:\DE_ui\pack\README.md' "$root\README.md" -Force
Copy-Item 'C:\DE_ui\pack\result.md' "$root\result.md" -Force
Copy-Item 'C:\DE_ui\pack\diff_summary.md' "$root\data_diff\diff_summary.md" -Force
# 截图
$shots = @(
  @{src='e1b_dialog_screen.png';              dst='00_newrig_dialog.png'},
  @{src='e4_longname_typed_screen.png';       dst='01_longname_typed.png'},
  @{src='e4_after_refresh_screen.png';        dst='02_after_ok_no_row.png'},
  @{src='e5_after_all_screen.png';            dst='03_list_after_L32_L50.png'},
  @{src='e6_current_screen.png';              dst='04_list_cjk_illegal.png'},
  @{src='d_all_refresh_screen.png';           dst='05_list_duplicates.png'},
  @{src='del1_after_delete_click_screen.png'; dst='06_delete_confirm.png'},
  @{src='del3_state_screen.png';              dst='06b_delete_confirm_longname.png'},
  @{src='sb_state_screen.png';                dst='07_after_restart_db_truth.png'},
  @{src='restore_check_screen.png';           dst='08_baseline_restored.png'}
)
foreach($s in $shots){
  $p="C:\DE_ui\out\" + $s.src
  if(Test-Path $p){ Copy-Item $p ("$root\screenshots\" + $s.dst) -Force; $script:log += ('shot OK  ' + $s.dst) }
  else { $script:log += ('shot MISS ' + $s.src) }
}
# 日志
$logs=@('e1b_log.txt','e4_log.txt','e6_log.txt','e7_log.txt','e8_log.txt','e9_log.txt','e10_log.txt','e11_log.txt','e12_log.txt','e14_log.txt')
foreach($l in $logs){
  $p="C:\DE_ui\out\$l"
  if((Test-Path $p) -and ((Get-Item $p).Length -gt 0)){ Copy-Item $p ("$root\logs\$l") -Force; $script:log += ('log OK  ' + $l) }
  else { $script:log += ('log MISS/EMPTY ' + $l) }
}
# MDB 快照
$mdbs=@(
  @{src='SmarTEST_before_20261007.mdb'; dst='mdb_before_baseline.mdb'},
  @{src='SmarTEST_after_D1.mdb';        dst='mdb_after_80char_fail_1.mdb'},
  @{src='SmarTEST_after_D1b.mdb';       dst='mdb_after_80char_fail_2.mdb'},
  @{src='SmarTEST_after_T1.mdb';        dst='mdb_after_first_success.mdb'},
  @{src='SmarTEST_after_L.txt.mdb';     dst='mdb_after_length_batch.mdb'},
  @{src='SmarTEST_after_L2.mdb';        dst='mdb_after_cjk_illegal.mdb'},
  @{src='SmarTEST_after_DUP.mdb';       dst='mdb_after_duplicates.mdb'},
  @{src='SmarTEST_after_cleanup.mdb';   dst='mdb_after_cleanup_attempt.mdb'},
  @{src='SmarTEST_before_restart.mdb';  dst='mdb_before_restart.mdb'},
  @{src='SmarTEST_after_close.mdb';     dst='mdb_after_close_flush.mdb'}
)
foreach($m in $mdbs){
  $p="C:\DE_ui\mdb_snapshot\" + $m.src
  if(Test-Path $p){ Copy-Item $p ("$root\data_diff\" + $m.dst) -Force; $script:log += ('mdb OK  ' + $m.dst) }
  else { $script:log += ('mdb MISS ' + $m.src) }
}
# SHA256SUMS
$lines=@()
Get-ChildItem $root -Recurse -File | Where-Object { $_.Name -ne 'SHA256SUMS' } | Sort-Object FullName | ForEach-Object {
  $rel = $_.FullName.Substring($root.Length+1).Replace('\','/')
  $h = (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower()
  $lines += ($h + '  ' + $rel)
}
[System.IO.File]::WriteAllLines("$root\SHA256SUMS", $lines, [System.Text.Encoding]::ASCII)
$script:log += ('files=' + $lines.Count)
$script:log | Out-File 'C:\DE_ui\out\e15_log.txt' -Encoding utf8
'PACK_DONE' | Out-File 'C:\DE_ui\out\e15_done.txt' -Encoding utf8
