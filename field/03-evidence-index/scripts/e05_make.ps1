$ErrorActionPreference='Continue'
$src='C:\DE_ui\shots'; $root='D:\DE-evidence\E-05-20261007-static-sample'
New-Item -ItemType Directory -Force -Path "$root\screenshots","$root\uitree","$root\logs","$root\data" | Out-Null
$map=@(
 @{s='w32_row2_selected';        d='screenshots/SMT-UI-UIV201-20261007-010_test-list-with-static'; t='png'},
 @{s='w33_after_load';           d='screenshots/SMT-UI-UIV201-20261007-011_load-rejected-test-already-running'; t='png'},
 @{s='w40_after_load';           d='screenshots/SMT-UI-UIV201-20261007-012_static-loaded'; t='png'},
 @{s='w41_static_spectrum';      d='screenshots/SMT-UI-UIV411-20261007-001_static-spectrum-up-down-range'; t='png'},
 @{s='w41_static_spectrum_uia';  d='uitree/SMT-UI-UIV411-20261007-001_static-spectrum-up-down-range_uitree'; t='txt'},
 @{s='w39_static_row';           d='screenshots/SMT-UI-UIV201-20261007-013_static-row-selected'; t='png'}
)
$miss=@()
foreach($m in $map){
  $srcfile=Join-Path $src ($m.s + '_' + $(if($m.t -eq 'png'){'screen.png'}else{'uia.txt'}))
  if(Test-Path $srcfile){ Copy-Item $srcfile (Join-Path $root ($m.d + '.' + $m.t)) -Force } else { $miss += $srcfile }
  if($m.t -eq 'png'){ $sm=Join-Path $src ($m.s+'_small.jpg'); if(Test-Path $sm){ Copy-Item $sm (Join-Path "$root\screenshots" ($m.d.Split('/')[-1]+'_small.jpg')) -Force } }
}
foreach($l in @('w7_log.txt','w8_log.txt','w9_log.txt','w10_log.txt','w12_log.txt','w13_log.txt')){
  $p=Join-Path 'C:\DE_ui\out' $l; if(Test-Path $p){ Copy-Item $p (Join-Path "$root\logs" $l) -Force }
}
Copy-Item 'C:\DE_ui\mdb_snapshot\SmarTEST_before_static.mdb' "$root\data\SmarTEST_before_static.mdb" -Force
Copy-Item 'C:\DE_ui\mdb_snapshot\SmarTEST_after_static.mdb'  "$root\data\SmarTEST_after_static.mdb" -Force
$lines=@()
Get-ChildItem $root -Recurse -File | Where-Object { $_.Name -ne 'SHA256SUMS' } | Sort-Object FullName | ForEach-Object {
  $rel=$_.FullName.Substring($root.Length+1).Replace('\','/')
  $lines += ((Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower() + '  ' + $rel)
}
[System.IO.File]::WriteAllLines("$root\SHA256SUMS",$lines,[System.Text.Encoding]::ASCII)
Write-Output ('E05 files=' + $lines.Count)
Write-Output ('missing=' + ($miss -join ' ; '))
$before=(Get-FileHash 'C:\DE_ui\mdb_snapshot\SmarTEST_before_static.mdb' -Algorithm SHA256).Hash
$after=(Get-FileHash 'C:\DE_ui\mdb_snapshot\SmarTEST_after_static.mdb' -Algorithm SHA256).Hash
Write-Output ('before=' + $before)
Write-Output ('after =' + $after)
Write-Output ('live  =' + (Get-FileHash 'C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Database\SmarTEST.mdb' -Algorithm SHA256).Hash)
