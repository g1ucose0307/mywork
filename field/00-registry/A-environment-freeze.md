# 附录 A 环境冻结清单

> 来源：方案 §2.2（E-01~E-14）。开工第一件事，未冻结不得进入后续域。
> **预采集说明**：2026-09-30 经 Tailscale SSH（`lab-test`）对基准机做只读预采集；以下为软件/主机部分，网络拓扑、账号内容、硬件实物、时间偏差、DMA/PXE 抓包等需现场或后续窗口补采。原始输出见同目录 `A-environment-freeze-detail_20260930.txt` 与 `A-environment-freeze-inventory_20260930.txt`。

## 关键确认（对应 DDR-001）

| 项 | 实测结果 |
|---|---|
| 上位机主程序 | `TestExplorer.exe v2022.1.2-b96`（2023-01-30，10,781,696 B） |
| Host / 仿真器 | `smartest.exe` / `ntsim_sbc.exe` = `2021.1.2.96`（2023-01-31） |
| 安装注册项 | `Moog Aerospace Test Suite 2022R1`，DisplayVersion `2022.1.2.96`，Publisher `Moog Inc.` |
| 安装包原件 | `C:\Users\Administrator\Downloads\MoogAeroTestSuite_v2022R1.2-b96.exe`（602,040,744 B） |
| 服务 | DHCP / TFTP / Data / Diary / Backup 共 5 个，全部 Running + Automatic |
| 注册表 | `HKLM\SOFTWARE\WOW6432Node\FCS Control Systems\SmarTEST`：ProductKey `5167-6019-6D75`、SmarTESTKey `0000-188E-84D4`、SmartBAR Broadcast `10.13.31.255`、TestExplorer Broadcast `10.30.255.255`、DB `\\DESKTOP-QIGSGG1\SmarTESTDB\SmarTEST.mdb` |
| 共享 | `SmarTESTDB` → `C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Database`；`FcsTests` → `C:\FcsTests` |
| 安装目录外数据 | `C:\ProgramData\Moog\AeroTEST` 65 文件（Bootmodules：RTFE.iso 270 MB、SMC-H1/M4.iso、TCU/MCU/GPIOU/BCU `*.opk`）；`C:\FcsTests` 78 文件；`C:\SmarTESTDB` 不存在 |
| 交互桌面会话 | **2026-09-30 采集时无**（无 explorer、无登录用户）；**2026-10-07 复查：存在已登录的 Administrator 桌面会话**（UI 走查与两轮实验均在其上执行）——以复查为准 |

## 采集状态表

| 编号 | 对象 | 内容摘要 | 证据文件 | 采集人 | 时间 | 状态 |
|---|---|---|---|---|---|---|
| E-01 | 主机与网络 | 主机 `DESKTOP-QIGSGG1`；Windows 10 专业版 19045；Tailscale `100.100.10.122`；SSH 用户 Administrator | detail | 远程 SSH | 2026-09-30 | 部分（网卡/路由待现场） |
| E-02 | 上位机安装包 | `MoogAeroTestSuite_v2022R1.2-b96.exe`，602,040,744 B；安装源 `%TEMP%\AerospaceTestInstaller\Aerospace Test Suite\` | detail | 远程 SSH | 2026-09-30 | 已采（哈希待补） |
| E-03 | 上位机程序 | 457 文件清单（排除 WebView2）含版本与 SHA-256；核心三件套见上表 | inventory | 远程 SSH | 2026-09-30 | 已采 |
| E-04 | 安装与运行目录 | 安装目录 `C:\Program Files (x86)\Moog\AeroTEST`；运行数据 `C:\ProgramData\Moog\AeroTEST`、`C:\FcsTests` | inventory | 远程 SSH | 2026-09-30 | 部分（WebView2 缓存未列） |
| E-05 | 注册表 | FCS Control Systems 全键值（SmarTEST/SmartBAR/TestExplorer/Host/Database/Security Server） | detail | 远程 SSH | 2026-09-30 | 已采 |
| E-06 | 配置文件 | `Users.ini` `C154B606…`、`Roles.ini` `7723F1A7…`、`hw_config.xml` `ABAA8D52…`、`dhcpsrv.ini` `D27FF44E…`、`tftpd32.ini` `B35BF6C8…`、`hosts` `03BA5F48…`（SHA-256） | detail | 远程 SSH | 2026-09-30 | 已采 |
| E-07 | 账号与权限 | 仅 Administrator（对比报告结论）；实际登录与角色待现场 | — | — | — | 待补 |
| E-08 | 下位机软件 | Bootmodules 内 RTFE.iso（270,346,240 B）、SMC-H1.iso（38,176,768 B）、SMC-M4.iso（37,365,760 B）；镜像内部版本待采 | inventory | 远程 SSH | 2026-09-30 | 部分 |
| E-09 | 固件与供应文件 | `nextGenModules`：bcu/gpiou/mcu/tcu `*_firmware.opk` 四套 + `upload_tcefirmware_and_reboot.exe` + `Hardware.xml` | inventory | 远程 SSH | 2026-09-30 | 部分（哈希待补） |
| E-10 | 硬件设备 | 板卡/控制器/传感器实物清单与槽位图 | — | — | — | 未采（需现场） |
| E-11 | 网络服务配置 | 5 服务运行；dhcpsrv.ini/tftpd32.ini 已采；DORA/PXE 抓包待现场 | — | — | — | 部分 |
| E-12 | 时间状态 | 上位机/RTFE/GPS 偏差 | — | — | — | 未采（需现场） |
| E-13 | 数据样本 | `C:\FcsTests` 78 文件（含测试工程与采样目录）；样本提取与哈希待做 | inventory | 远程 SSH | 2026-09-30 | 部分 |
| E-14 | 交付目录残留 | 汉化产物/Hook/候选包核对 | — | — | — | 待补（专项） |

## 备注

1. 本轮为**预采集**，不替代正式冻结；E-02/E-03 的完整哈希与 WebView2 排除说明见 `A-environment-freeze-inventory_20260930.txt`。
2. 证据目录与交付目录物理分离：如后续导出原始证据（截图/录屏/镜像），按方案 §8.1 落在交付目录之外。
3. UI 走查（界面盘点清单第 1 批）前置条件：机器需有已登录的交互桌面会话（**已于 2026-10-07 满足并复查登记**）。
