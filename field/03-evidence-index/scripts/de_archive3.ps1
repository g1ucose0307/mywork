$ErrorActionPreference='Continue'
$dst='D:\DE-evidence\E-01-20260930-menus'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
$map=@(
 @('C:\DE_ui\out\b5_uiv102_menu-component_screen.png','SMT-UI-UIV102-20260930-101_menu-component_screenshot.png','UIV-102 Component 菜单（干净环境复查；Change User/Login/Logout/Operator Window/Edit Operator Window/Properties/Import Settings/Export Settings/Load/Activate Test/Start Host/Delete/Delete All/Save As Template/Shortcut to Desktop/Exit）'),
 @('C:\DE_ui\out\b6_uiv102_menu-view_screen.png','SMT-UI-UIV102-20260930-102_menu-view_screenshot.png','UIV-102 View 菜单（New Graphics Window.../New View/Operator View/Workspaces/Toolbars/Messages/Status Bar(勾选)/Split Horizontal(勾选)/Split/Expand Tree/Collapse Tree/Choose Columns.../SmartBAR(勾选)）'),
 @('C:\DE_ui\out\b2_uiv102_menu-tools_screen.png','SMT-UI-UIV102-20260930-103_menu-window_screenshot.png','UIV-102 Window 菜单（Close All/Cascade/Next/Prev；注：该文件名 tools 为采集命名误差，实际为 Window 菜单，点击坐标 211 落在 Window 标签 194-243 内）')
)
$log=@()
$log += '# 证据包索引 E-01-20260930-menus（UIV-102 菜单补充）'
$log += ''
$log += '- 采集时间：2026-09-30 18:44~17:50 与 18:5x（见文件时间）'
$log += '- 说明：菜单栏为 BCG 自绘；Tools/Network/Help 三项在本次会话中点击命中不稳定，待后续无干扰会话补采'
$log += ''
$log += '| 文件 | 说明 | 字节 | SHA-256 |'
$log += '|---|---|---|---|'
foreach($m in $map){
  if(Test-Path $m[0]){
    Copy-Item $m[0] (Join-Path $dst $m[1]) -Force
    $f=Get-Item (Join-Path $dst $m[1])
    $h=(Get-FileHash $f.FullName -Algorithm SHA256).Hash
    $log += ('| {0} | {1} | {2} | {3} |' -f $m[1],$m[2],$f.Length,$h)
  } else { $log += ('| MISSING | {0} | | |' -f $m[0]) }
}
$log | Out-File (Join-Path $dst 'INDEX.md') -Encoding utf8
Get-ChildItem $dst -File | Where-Object { $_.Name -ne 'INDEX.md' -and $_.Name -ne 'SHA256SUMS' } | ForEach-Object { $h=(Get-FileHash $_.FullName -Algorithm SHA256).Hash; ('{0} *{1}' -f $h,$_.Name) } | Out-File (Join-Path $dst 'SHA256SUMS') -Encoding utf8
'ARCH3_DONE' | Out-File 'C:\DE_ui\out\arch3_done.txt' -Encoding utf8
