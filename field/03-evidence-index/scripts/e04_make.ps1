$ErrorActionPreference='Continue'
$src='C:\DE_ui\shots'
$root='D:\DE-evidence\E-04-20261007-uiwalk2'
New-Item -ItemType Directory -Force -Path "$root\screenshots","$root\uitree","$root\logs" | Out-Null
$map=@(
 @{s='w2_after_load';        d='screenshots/SMT-UI-UIV201-20261007-001_select-test-loaded'; t='png'},
 @{s='w2_after_load_uia';    d='uitree/SMT-UI-UIV201-20261007-001_select-test-loaded_uitree'; t='txt'},
 @{s='w3_safeguarding';      d='screenshots/SMT-UI-UIV206-20261007-001_safeguarding-with-data'; t='png'},
 @{s='w3_safeguarding_uia';  d='uitree/SMT-UI-UIV206-20261007-001_safeguarding-with-data_uitree'; t='txt'},
 @{s='w5_spectrum';          d='screenshots/SMT-UI-UIV209-20261007-001_dynamic-spectrum-with-data'; t='png'},
 @{s='w5_spectrum_uia';      d='uitree/SMT-UI-UIV209-20261007-001_dynamic-spectrum-with-data_uitree'; t='txt'},
 @{s='w9_spec_advanced';     d='screenshots/SMT-UI-UIV412-20261007-001_spectrum-advanced-properties'; t='png'},
 @{s='w9_spec_advanced_uia'; d='uitree/SMT-UI-UIV412-20261007-001_spectrum-advanced-properties_uitree'; t='txt'},
 @{s='w10_addcond';          d='screenshots/SMT-UI-UIV412-20261007-002_execute-command-new-condition'; t='png'},
 @{s='w10_addcond_uia';      d='uitree/SMT-UI-UIV412-20261007-002_execute-command-new-condition_uitree'; t='txt'},
 @{s='w7_advanced';          d='screenshots/SMT-UI-UIV403-20261007-001_channel-properties-general'; t='png'},
 @{s='w7_advanced_uia';      d='uitree/SMT-UI-UIV403-20261007-001_channel-properties-general_uitree'; t='txt'},
 @{s='w11_ExecutionControl';  d='screenshots/SMT-UI-UIV403-20261007-002_tab-execution-control'; t='png'},
 @{s='w11_ExecutionControl_uia'; d='uitree/SMT-UI-UIV403-20261007-002_tab-execution-control_uitree'; t='txt'},
 @{s='w11_ChannelControl';   d='screenshots/SMT-UI-UIV403-20261007-003_tab-channel-control'; t='png'},
 @{s='w11_ChannelControl_uia'; d='uitree/SMT-UI-UIV403-20261007-003_tab-channel-control_uitree'; t='txt'},
 @{s='w19_tab3';             d='screenshots/SMT-UI-UIV403-20261007-004_tab-tuning'; t='png'},
 @{s='w19_tab3_uia';         d='uitree/SMT-UI-UIV403-20261007-004_tab-tuning_uitree'; t='txt'},
 @{s='w15_properties';       d='screenshots/SMT-UI-UIV412-20261007-003_condition-subsection-properties'; t='png'},
 @{s='w15_properties_uia';   d='uitree/SMT-UI-UIV412-20261007-003_condition-subsection-properties_uitree'; t='txt'},
 @{s='w15_importsettings';   d='screenshots/SMT-UI-UIV506-20261007-001_import-settings-dialog'; t='png'},
 @{s='w15_importsettings_uia'; d='uitree/SMT-UI-UIV506-20261007-001_import-settings-dialog_uitree'; t='txt'},
 @{s='w15_exportsettings';   d='screenshots/SMT-UI-UIV506-20261007-002_export-settings-dialog'; t='png'},
 @{s='w15_exportsettings_uia'; d='uitree/SMT-UI-UIV506-20261007-002_export-settings-dialog_uitree'; t='txt'},
 @{s='w14_menu_open';        d='screenshots/SMT-UI-UIV102-20261007-001_menu-component-full'; t='png'},
 @{s='w18_operator';         d='screenshots/SMT-UI-UIV601-20261007-001_operator-window-offline'; t='png'},
 @{s='t_secsrv';             d='screenshots/SMT-UI-UIV704-20261007-001_security-server-console'; t='png'},
 @{s='t_secsrv_uia';         d='uitree/SMT-UI-UIV704-20261007-001_security-server-console_uitree'; t='txt'},
 @{s='t_acsdump';            d='screenshots/SMT-UI-UIV706-20261007-001_acs-dump-untitled'; t='png'},
 @{s='t_acsdump_uia';        d='uitree/SMT-UI-UIV706-20261007-001_acs-dump-untitled_uitree'; t='txt'},
 @{s='t_smcmgr';             d='screenshots/SMT-UI-EXTRA-SmcProxyManager-20261007-001_console'; t='png'},
 @{s='w0_state';             d='screenshots/SMT-UI-UIV201-20261007-002_before-load-nav-disabled'; t='png'},
 @{s='w1_row_selected';      d='screenshots/SMT-UI-UIV201-20261007-003_test-row-selected'; t='png'}
)
$miss=@()
foreach($m in $map){
  $srcfile=Join-Path $src ($m.s + '_' + $(if($m.t -eq 'png'){'screen.png'}else{'uia.txt'}))
  $dstfile=Join-Path $root ($m.d + '.' + $m.t)
  if(Test-Path $srcfile){ Copy-Item $srcfile $dstfile -Force } else { $miss += $srcfile }
}
foreach($l in @('w1_log.txt','w2_log.txt','w3_log.txt','w4_log.txt','w5_log.txt','w6_log.txt','tools_log.txt')){
  $p=Join-Path 'C:\DE_ui\out' $l
  if(Test-Path $p){ Copy-Item $p (Join-Path "$root\logs" $l) -Force }
}
# 小图（审阅用）
foreach($m in $map){ if($m.t -eq 'png'){ $p=Join-Path $src ($m.s + '_small.jpg'); if(Test-Path $p){ Copy-Item $p (Join-Path "$root\screenshots" ($m.d.Split('/')[-1] + '_small.jpg')) -Force } } }
$lines=@()
Get-ChildItem $root -Recurse -File | Where-Object { $_.Name -ne 'SHA256SUMS' } | Sort-Object FullName | ForEach-Object {
  $rel=$_.FullName.Substring($root.Length+1).Replace('\','/')
  $lines += ((Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower() + '  ' + $rel)
}
[System.IO.File]::WriteAllLines("$root\SHA256SUMS",$lines,[System.Text.Encoding]::ASCII)
Write-Output ('E04 files=' + $lines.Count)
Write-Output ('missing=' + ($miss -join ' ; '))
