$ErrorActionPreference='Continue'
$dst='D:\DE-evidence\E-01-20260930-rtfe-sim'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
$map=@(
 @('C:\DE_ui\out\sim1_select_rtfe_screen.png','SMT-RTFE-SIMDISK-20260930-001_alert-error-reading-contents_screenshot.png','RTFE 仿真器磁盘告警 1：Error reading the contents from RTFE disk. No HOST connections allowed...（Select RTFE 页 Hardware 列表为空）'),
 @('C:\DE_ui\out\b2_select_rtfe_freshdisk_screen.png','SMT-RTFE-SIMDISK-20260930-002_alert-freshdisk_screenshot.png','删除 DISKFILE 后重启仿真器：仍报 Error reading the contents（新盘状态）'),
 @('C:\DE_ui\out\b4_uiv102_menu-network_screen.png','SMT-RTFE-SIMDISK-20260930-003_alert-index-backup-failed_screenshot.png','磁盘告警 2：Both Index and Index backup read failed. (Re)Intalize disk.（0 字节新盘）'),
 @('C:\DE_ui\rtfe-sim\out.txt','SMT-RTFE-SIMDISK-20260930-004_simulator-startup_log.txt','仿真器启动日志（v2022.1.2-b96，初始化到 Getting uLan devices）')
)
$log=@()
$log += '# 证据包索引 E-01-20260930-rtfe-sim（RTFE 仿真器磁盘状态）'
$log += ''
$log += '- 采集时间：2026-09-30 18:32~18:53'
$log += '- 基准机：DESKTOP-QIGSGG1，安装版 2022R1.2（2022.1.2.96）'
$log += '- 场景：启动交付物自带 RTFE 仿真器 ntsim_sbc.exe（可写目录副本 C:\DE_ui\rtfe-sim）'
$log += '- 关键结论：仿真器可启动并绑定 UDP 8000/9000/5982、TCP 5719，但处于磁盘故障态并广播 GLOBAL ALERT，拒绝 HOST 连接；与 2026-09-07 真机 Go Online 失败（Fatal RTFE harddisk problem）同源'
$log += '- 软件自述修复路径：Use ''Import settings'' via FcsExplorer to restore configuration from BACKUP. Save configuration and Reboot RTFE.'
$log += '- 命令行选项（二进制字符串）：-? -r(环数) -c(每环控制器数) -t(类型 1=98049/2=04200/3=TCU) -d/-i/-o(数字IO/模拟输入/模拟输出板数) -l(日志)'
$log += '- 备注：仿真器运行会改写其副本 DISKFILE；删除后自动新建（0 字节）并提示 Please reconfigure rtfe'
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
$log += ''
$log += '原始 DISKFILE 哈希变化（用于说明运行期改写）：'
$log += '- E-03 记录（2026-09-30 16:44）：RTFE\DISKFILE = A2F3CAEAD523A80E570EB75CB1159DEBC595A6B3C6A2C245988D69956385FE97'
$log += '- 失败启动后（2026-09-30 18:31）：E17F20A3A7CB0982BEFCFAD53F3FD9441D07727B9FE7CCDF61E19C9DC31F30D4'
$log += '- 成功启动后再改：61AA25DBD82A4D0DC1D12872400CBD8337ABE8BAC11729D45AE1FAC9CF9DA9C1（C:\DE_ui\rtfe-sim 副本）'
$log += '- 说明：DISKFILE 属运行期数据（启动即读并写），其哈希变化不作为程序基线差异；LOG.TXT 亦被失败启动截断（762→0 字节）'
$log | Out-File (Join-Path $dst 'INDEX.md') -Encoding utf8
Get-ChildItem $dst -File | Where-Object { $_.Name -ne 'INDEX.md' -and $_.Name -ne 'SHA256SUMS' } | ForEach-Object { $h=(Get-FileHash $_.FullName -Algorithm SHA256).Hash; ('{0} *{1}' -f $h,$_.Name) } | Out-File (Join-Path $dst 'SHA256SUMS') -Encoding utf8
'ARCH2_DONE' | Out-File 'C:\DE_ui\out\arch2_done.txt' -Encoding utf8
