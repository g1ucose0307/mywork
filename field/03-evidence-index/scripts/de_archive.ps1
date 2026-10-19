$ErrorActionPreference='Continue'
$src='C:\DE_ui\out'
$dst='D:\DE-evidence\E-01-20260930'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
$map=@(
 @('b1_menu_c_screen.png','SMT-UI-UIV102-20260930-001_menu-component_screenshot.png','UIV-102 菜单栏-Component 下拉（Change User/Login/Logout/Operator Window/Properties/Import/Export/Load/Activate Test/Start Host/Delete/Delete All/Save As Template/Exit）'),
 @('b1_menu_v_screen.png','SMT-UI-UIV102-20260930-002_menu-view_screenshot.png','UIV-102 菜单栏-View 下拉'),
 @('b1_menu_t_screen.png','SMT-UI-UIV102-20260930-003_menu-tools_screenshot.png','UIV-102 菜单栏-Tools 下拉'),
 @('b1_menu_w_screen.png','SMT-UI-UIV102-20260930-004_menu-window_screenshot.png','UIV-102 菜单栏-Window 下拉'),
 @('b1_menu_n_screen.png','SMT-UI-UIV102-20260930-005_menu-network_screenshot.png','UIV-102 菜单栏-Network 下拉'),
 @('b1_menu_h_screen.png','SMT-UI-UIV102-20260930-006_menu-help_screenshot.png','UIV-102 菜单栏-Help 下拉'),
 @('uiv201_select_test_screen.png','SMT-UI-UIV201-20260930-001_select-test-preload_screenshot.png','UIV-201 Select Test：加载前（导航除 Overview/Select TEST 外均禁用）'),
 @('uiv201_select_test_uia.txt','SMT-UI-UIV201-20260930-001_select-test-preload_uitree.txt','UIV-201 加载前 UIA 树（52 节点）'),
 @('step1c_select_row_screen.png','SMT-UI-UIV201-20260930-002_select-row_screenshot.png','UIV-201 选中测试行 NewTest_2（高亮）'),
 @('step1c_select_row_uia.txt','SMT-UI-UIV201-20260930-002_select-row_uitree.txt','UIV-201 选中行 UIA 树'),
 @('step2_load_screen.png','SMT-UI-UIV201-20260930-003_loading-dialog_screenshot.png','UIV-201 点击 Load 后出现 Loading and connecting test... 进度框'),
 @('step2_load_uia.txt','SMT-UI-UIV201-20260930-003_loading-dialog_uitree.txt','UIV-201 加载中 UIA 树（55 节点）'),
 @('step4_after_load_screen.png','SMT-UI-UIV201-20260930-004_after-load_screenshot.png','UIV-201 加载完成：Selected Test=newtest_2；导航解锁 Select RTFE/Setup Safeguarding/Define Spectrum'),
 @('step4_after_load_uia.txt','SMT-UI-UIV201-20260930-004_after-load_uitree.txt','UIV-201 加载完成 UIA 树（含导航可用矩阵）'),
 @('b1_uiv201_select_test_screen.png','SMT-UI-UIV201-20260930-005_select-test-loaded_screenshot.png','UIV-201 加载后返回本页（底部按钮行完整可见）'),
 @('b1_uiv201_select_test_uia.txt','SMT-UI-UIV201-20260930-005_select-test-loaded_uitree.txt','UIV-201 加载后 UIA 树'),
 @('uiv202_select_rtfe_screen.png','SMT-UI-UIV202-20260930-001_select-rtfe_screenshot.png','UIV-202 Select RTFE：Hardware 列表 + Connect 按钮'),
 @('uiv202_select_rtfe_uia.txt','SMT-UI-UIV202-20260930-001_select-rtfe_uitree.txt','UIV-202 UIA 树（41 节点）'),
 @('b1_uiv105_overview_screen.png','SMT-UI-UIV105-20260930-001_overview_screenshot.png','UIV-105 SmartBAR Overview 页面'),
 @('b1_uiv105_overview_uia.txt','SMT-UI-UIV105-20260930-001_overview_uitree.txt','UIV-105 Overview UIA 树'),
 @('b1_uiv206_safeguarding_screen.png','SMT-UI-UIV206-20260930-001_safeguarding_screenshot.png','UIV-206 Setup Safeguarding 页面（离线可进入）'),
 @('b1_uiv206_safeguarding_uia.txt','SMT-UI-UIV206-20260930-001_safeguarding_uitree.txt','UIV-206 UIA 树'),
 @('b1_uiv208_spectrum_screen.png','SMT-UI-UIV208-20260930-001_define-spectrum_screenshot.png','UIV-208 Define Spectrum 页面（离线可进入）'),
 @('b1_uiv208_spectrum_uia.txt','SMT-UI-UIV208-20260930-001_define-spectrum_uitree.txt','UIV-208 UIA 树'),
 @('b1_uiv501_new_rig_screen.png','SMT-UI-UIV501-20260930-001_new-rig-dialog_screenshot.png','UIV-501 新建 Rig 对话框（Name/OK禁用/Cancel）'),
 @('b1_uiv501_new_rig_uia.txt','SMT-UI-UIV501-20260930-001_new-rig-dialog_uitree.txt','UIV-501 UIA 树'),
 @('b1_uiv502_new_config_screen.png','SMT-UI-UIV502-20260930-001_new-config-dialog_screenshot.png','UIV-502 新建 Configuration 对话框'),
 @('b1_uiv502_new_config_uia.txt','SMT-UI-UIV502-20260930-001_new-config-dialog_uitree.txt','UIV-502 UIA 树'),
 @('b1_uiv503_new_test_screen.png','SMT-UI-UIV503-20260930-001_new-test-wizard_screenshot.png','UIV-503 新建/加载测试向导'),
 @('b1_uiv503_new_test_uia.txt','SMT-UI-UIV503-20260930-001_new-test-wizard_uitree.txt','UIV-503 UIA 树'),
 @('b1_uiv507_delete_prompt_screen.png','SMT-UI-UIV507-20260930-001_warn-delete-config-first_screenshot.png','UIV-507 警告对话框：Delete included configuration(s) first（确定按钮为系统中文）'),
 @('b1_uiv507_delete_prompt_uia.txt','SMT-UI-UIV507-20260930-001_warn-delete-config-first_uitree.txt','UIV-507 主窗口 UIA 树（模态框为独立窗口）')
)
$log=@()
$log += ('# 证据包索引 E-01-20260930（界面走查 批次1）')
$log += ''
$log += ('- 采集时间：2026-09-30 17:26~17:52')
$log += ('- 基准机：DESKTOP-QIGSGG1（Tailscale 100.100.10.122），安装版 2022R1.2（2022.1.2.96）')
$log += ('- 采集方式：SSH → 计划任务（交互会话）→ 截图/UIA/点击（脚本见 C:\DE_ui\）')
$log += ('- 原始证据位置：D:\DE-evidence\E-01-20260930\（与交付目录物理分离）')
$log += ('- 命名：SMT-UI-<UIV>-<yyyyMMdd>-<序号>_<说明>_<类型>.<扩展名>')
$log += ''
$log += ('| 文件 | 界面 | 说明 | 字节 | SHA-256 |')
$log += ('|---|---|---|---|---|')
$ok=0; $miss=0
foreach($m in $map){
  $s=Join-Path $src $m[0]
  if(Test-Path $s){
    Copy-Item $s (Join-Path $dst $m[1]) -Force
    $f=Get-Item (Join-Path $dst $m[1])
    $h=(Get-FileHash $f.FullName -Algorithm SHA256).Hash
    $log += ('| {0} | {1} | {2} | {3} | {4} |' -f $m[1],($m[2] -split ' ')[0],$m[2],$f.Length,$h)
    $ok++
  } else { $log += ('| MISSING | {0} | 源文件不存在：{1} | | |' -f $m[2],$s); $miss++ }
}
$log += ''
$log += ('合计：{0} 个文件（缺失 {1}）' -f $ok,$miss)
$log | Out-File (Join-Path $dst 'INDEX.md') -Encoding utf8
Get-ChildItem $dst -File | Where-Object { $_.Name -ne 'INDEX.md' -and $_.Name -ne 'SHA256SUMS' } | ForEach-Object { $h=(Get-FileHash $_.FullName -Algorithm SHA256).Hash; ('{0} *{1}' -f $h,$_.Name) } | Out-File (Join-Path $dst 'SHA256SUMS') -Encoding utf8
('ARCHIVE_DONE ok={0} miss={1}' -f $ok,$miss) | Out-File "$src\archive_done.txt" -Encoding utf8
