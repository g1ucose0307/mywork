# SmarTEST 安装包版 vs 移植版 · 静态与动态对比报告

> 编制日期：2026-09-30
> 对比对象：同一套 Moog SmarTEST（AeroTEST）软件的两个部署
> 证据口径：本报告所有结论均来自实际采集，标注「已验证 / 强推断 / 待验证」

---

## 0. 结论摘要

**两套软件不是同一版本，而是相差一个大版本（2023R1.4 vs 2022R1.2）**，并且**部署完整性差距极大**：
安装包版是注册表、服务、防火墙、共享、许可证配置齐备的完整安装；移植版是手工拷贝的**不完整部署**，
缺少安装期生成的机器级配置与全部系统服务。

按重要性排序的核心差异：

| # | 差异 | 性质 |
|---|---|---|
| 1 | **版本代差**：2023R1.4-b170（2024-04-23）vs 2022R1.2-b96（2023-01-30） | 已验证 |
| 2 | **移植版缺 HKLM 机器级配置**（ProductKey / SmarTESTKey / 数据库路径 / 广播地址） | 已验证 |
| 3 | **移植版缺 5 个 Moog 系统服务**（DHCP / TFTP / Data / Diary / Backup Server） | 已验证 |
| 4 | **2023R1.4 新引入 Sentinel RMS 浮动许可证校验**（移植版有，安装包版无） | 已验证 |
| 5 | **移植版缺 13 组 Moog 防火墙规则** | 已验证 |
| 6 | **RTFE 实时任务优先级重排 + 新增 UI_UPDATE_TASK** | 已验证 |
| 7 | **移植版缺 5 个功能组件目录**（Documentation / Export Tool / SMC Proxy Manager / Ringbuffer Analyzer / dhcpsrv.bck） | 已验证 |
| 8 | 移植版在 Program Files 下以非管理员运行会失败（DISKFILE 不可写） | 已验证 |
| 9 | 两侧全部二进制**无数字签名**、**无 CFG**、主程序 **ASLR 关闭** | 已验证 |
| 10 | 两侧均为 Moog 官方 Jenkins 构建，**无篡改迹象** | 已验证 |

---

## 1. 两套软件的定位

### 1.1 移植版（本机）

| 项 | 值 |
|---|---|
| 路径 | `C:\Program Files (x86)\Moog\AeroTEST` |
| 版本 | **v2023.1.4-b170**（2023R1.4） |
| 构建 | 2024-04-23，Jenkins 工作区 `d:\Jenkins\workspace\2023R1_SmarTEST\OS\win32-vs2022\Win32-bin-v143\` |
| 规模 | 429 文件 / 331 MB（排除 WebView2 缓存后 257 文件） |
| 主机 | `YYY`，Windows 11 家庭版 Build 26200，用户 `YYY\yyy`（**非管理员**） |
| 安装方式 | **无安装记录、无注册表项、无服务** → 人工拷贝部署 |

### 1.2 安装包版（测试机）

| 项 | 值 |
|---|---|
| 路径 | `C:\Program Files (x86)\Moog\AeroTEST`（测试机 `lab-test` / `DESKTOP-QIGSGG1`，100.100.10.122） |
| 版本 | **2022.1.2.96**（2022R1.2） |
| 构建 | 2023-01-30，Jenkins 工作区 `d:\Jenkins\workspace\2022R1_SmarTEST\...` |
| 规模 | 484 文件 / 237 MB（排除 WebView2 缓存后 312 文件） |
| 主机 | Windows 10 专业版 Build 19045，用户 `DESKTOP-QIGSGG1\Administrator`（管理员） |
| 安装方式 | 注册表 `Moog Aerospace Test Suite 2022R1`，`InstallSource = C:\Users\ADMINI~1\AppData\Local\Temp\AerospaceTestInstaller\Aerospace Test Suite\` |
| 额外安装 | `Moog Data Viewer v2024.1 x64`（MSI，24.1.4.76） |

**纯净性验证（已验证）**：安装包版 4 个核心二进制与 `原厂资料/SmarTEST_2022R1.2_原始二进制/` **逐字节一致**：

```
TestExplorer.exe       785e1cf89213b59ffa6e892b6809be43557315c5b2dd50b51d215e6fdcddbdbf  ✓
smartest.exe           837d3544953409f5cf6bf48d462735dd5cfeafca5d4b22568b14be2a865e749e  ✓
ntsim_sbc.exe          a09b68ba4094e0007b3ca05e00d08dc31f00c8172234ebb295b55fa447dd1feb  ✓
SmarTESTDataServer.exe e15dfbacacf1f4c2b53d6ffd504573533f58e70637323bf07b4f0722cb02a837  ✓
```

---

## 2. 静态对比

### 2.1 文件清单与内容差异

排除 WebView2 浏览器缓存后：

| 类别 | 数量 |
|---|---|
| 共同文件 | 248 |
| ├ 内容不同 | **26** |
| ├ 内容一致 | 222 |
| 移植版独有 | 9 |
| 安装包版独有 | 64 |

**移植版独有（9）**
- `TestExplorer\TestExplorer.exe.i64` —— **IDA Pro 数据库，151 MB**（占体积差主因）
- 8 个 TestExplorer 运行日志

**安装包版独有（64）** —— 移植版**整块缺失**：

| 组件 | 文件数 | 说明 |
|---|---|---|
| `Documentation\` | 23 | 原厂 PDF（含 `Software Release Information2022R1.2.pdf`、培训教材、板卡资料） |
| `TestExplorer\Logs\` | 31 | 运行日志（运行期数据，无功能意义） |
| `SmarTEST Export Tool\` | 4 | `SmarTEST_Export_Tool.xltm`、`mapping.tpl`、`parameters.tpl`、`SQLite3VB.dll` |
| `RTFE Ringbuffer Analyzer\` | 3 | `brtfe2csv.exe`、2 个 .xlsm |
| `SMC Proxy Manager\` | 1 | `SmcProxyManager.exe`（1.3 MB） |
| `DhcpServer\dhcpsrv.bck` | 1 | DHCP 服务配置备份 |

**已确认完全一致**（仅列代表性项）：`hw_config.xml`、`Roles.ini`、`Users.ini`、`SecurityServer.exe`、
`TFtpdeamon\`（9 文件）、`SmarTEST Host\TestTemplates\`（三类 test.db 结构+内容）、`Icons\`（102）、
`Help\`（8 个 .chm）、`SynopticComponents\`（18）、`SmarTEST Hardware Emulators\RTFE\{lsapiw64.dll, lspmgmtinit64.dll}`

### 2.2 PE 元数据（26 个差异文件中的可执行文件）

| 文件 | 移植版 | 安装包版 |
|---|---|---|
| TestExplorer.exe | 10,868,224 / v2023.1.4-b170 / CL 14.38 | 10,781,696 / v2022.1.2-b96 / CL 14.33 |
| smartest.exe | 25,597,522 / v2023.1.4-b170 / CL 2.40 | 27,796,217 / 2021.1.2.96 / CL 2.38 |
| ntsim_sbc.exe | 17,825,504 / v2023.1.4-b170 / CL 2.40 | 17,851,679 / 2021.1.2.96 / CL 2.38 |
| SmarTESTDataServer.exe | 766,976 / checksum 0x0 | 744,448 / checksum 0xc46c2 |
| SmarTESTBackupServer.exe | 488,448 / checksum 0x0 | 465,920 / checksum 0x7575f |
| SmarTESTDiaryServer.exe | 474,112 / checksum 0x0 | 453,632 / checksum 0x73039 |
| AcsDump.exe | 1,697,280 / checksum 0x0 | 1,667,584 / checksum 0x1a279e |
| 9 个 plugin | 均带 `abort` 导入，MSVCP140 多 26 项 | — |
| Uninstall.exe | 2023.1.4.170 / 2023R1.4 | 2022.1.2.96 / 2022R1.2 |

**PDB 路径（已验证，来自调试目录）**
```
移植版  : d:\Jenkins\workspace\2023R1_SmarTEST\OS\win32-vs2022\Win32-bin-v143\<name>.pdb
安装包版: d:\Jenkins\workspace\2022R1_SmarTEST\OS\win32-vs2022\Win32-bin-v143\<name>.pdb
```
→ 两者均为 Moog 官方发布构建，**非篡改/破解产物**。

**版权字符串**：移植版 `Copyright (C) 2023`，安装包版 `Copyright (C) 2014`。

### 2.3 工具链与运行时库（2023R1.4 的变化）

| 程序 | 2022R1.2 | 2023R1.4 |
|---|---|---|
| smartest.exe / ntsim_sbc.exe | **msvcrt.dll**（171~173 项） | **UCRT**（`api-ms-win-crt-*` 15 个 DLL，约 290 项），无 msvcrt |
| 构建器 | — | ntsim_sbc.exe 由 **GNU Ada 13.1.0 (GNAT) + GNU C99 13.1.0** 在 MSYS2 (`C:\msys64`) 构建 |
| MFC/C++ 程序 | Linker 14.33 | Linker 14.38 |
| 3 个 Server / 9 个 plugin | checksum 已计算 | **checksum = 0x0**（未计算） |

### 2.4 功能差异 —— 导入表函数级（已验证）

**① `SmarTEST Hardware Emulators\RTFE\ntsim_sbc.exe`（最重要）**

| 维度 | 移植版 2023R1.4 | 安装包版 2022R1.2 |
|---|---|---|
| `lsapiw64.dll` | **导入 15 个函数（按序号 ord156~ord184）** | **无** |
| `lspmgmtinit64.dll` | **导入 6 个函数（ord4~ord9）** | **无** |
| `msvcrt.dll` | 无 | 173 项 |
| KERNEL32 | 无 `LoadLibraryW` | 有 `LoadLibraryW` |

**② SmarTEST Server（3 个 Server + 9 个 plugin + AcsDump.exe）**

- 移植版**新增**：`AcquireSRWLockExclusive`、`ReleaseSRWLockExclusive`、`SleepConditionVariableSRW`、`WakeAllConditionVariable`（SRW 锁/条件变量 —— 同步原语现代化）
- 移植版**移除**：`CreateEventW`、`InitializeCriticalSectionAndSpinCount`、`ResetEvent`、`SetEvent`、`WaitForSingleObjectEx`、`SetEndOfFile`、`SetFilePointerEx`
- 所有 plugin 移植版多导入 `abort`

**③ TestExplorer.exe**

- 移植版新增 `SleepConditionVariableSRW`、`WakeAllConditionVariable`；移除 `ResetEvent`、`SetEndOfFile`、`SetFilePointerEx`
- MSVCP140 依赖从 95 项增至 123 项（iostream/streambuf 相关，代码量增长）

### 2.5 许可证库解析（已验证，重要）

`SmarTEST Hardware Emulators\RTFE\lsapiw64.dll`（4,285,367 字节，2021-06-08，Thales 构建）**两侧文件完全相同**，
但只有移植版的 ntsim_sbc.exe 会加载它。

**厂商指纹**
```
Copyright (C) 2021 Thales Group
SafeNet Sentinel\Sentinel RMS Development Kit\
<fingerprint type="SentinelRMS" ...>
<sentinelInfo>/<sentinelQuery query="statusInfo"/>/<sentinelLockCode>
```

**导出 API（172 个）**：`LSRequest` / `LSUpdate` / `LSRelease` / `LSGetMessage`（Sentinel RMS 核心）
+ `VLS*` 扩展组：`VLSdiscover` / `VLSdiscoverExt` / `VLSgetMachineID` / `VLSgetLicenseInfo` /
`VLSgetCommuterCode` / `VLSaddServerToPool` / `VLSgetPoolServerList` / `VLSgetHandleStatus` /
`VLScalculateLicenseHash` / `VLSchangeUsageLogFileName` …

→ 即 **SafeNet/Thales Sentinel RMS 浮动许可证（网络许可 + 借用/通勤 + 服务器池 + 用量日志）**。

`lspmgmtinit64.dll`（353,792 字节）为同套件的许可服务器池初始化组件：导入 `WS2_32!closesocket`、
`ADVAPI32` 的 `RegQueryValueA`/`LookupPrivilegeValueA`/`AdjustTokenPrivileges`/`SetNamedSecurityInfoA`
（提升特权并改安全描述符）。

> 注：`lspmgmt` 易被误读为 Winsock LSP。实测**两台机器均未把该 DLL 注册为 Winsock LSP**
> （`Protocol_Catalog9\Catalog_Entries(64)` 仅含 Windows 自带 mswsock/wshqos/Hyper-V/AF_UNIX/蓝牙项）。

**ntsim_sbc.exe（2023R1.4）中的许可证逻辑**

```
License::SafenetConstants::kServerNameStandAlone
License::SentinelLockCodeXmlConstants::{kSentinelInfo, kValue, kLockCode}
license__is_valid__2 / license__update_licenses__2
license__get_channel_count / license__get_frequency / license__get_host_sessions / license__get_max_io_cards
license__has_arinc_driver__2 / license__has_das_ethernet_driver__2 / license__has_debug_option__2
license__has_motion_controller__2 / license__has_raid_option__2 / license__has_smart_model__2
```
→ 许可证按 **feature 门控**：通道数、频率、主机会话数、最大 I/O 板卡数，以及 ARINC / DAS-Ethernet /
Debug / Motion Controller / RAID / Smart Model 等选项目。

**ntsim_sbc.exe（2022R1.2）**：无任何 Sentinel 引用，仅有
`Fatal RTFE key problem: RAID disk in use without a valid license.` / `RAID disk in use without a valid license.`

### 2.6 配置 / 数据文件差异

| 文件 | 移植版 | 安装包版 | 性质 |
|---|---|---|---|
| `SmarTEST Host\run\bin\hosts` | **0 字节（空）** | `10.30.208.220   rtfe    # FRONTEND` | 配置缺失 |
| `TestExplorer\OperatorWindows\SmarTEST.fcsop` | 8,042 字节 | 8,018 字节 | Objective Grid `CGXStylesMap` 序列化，**样式集合相同、顺序不同**（重新保存所致） |
| `LOG.TXT`（根 + RTFE） | 762 字节 | 762 字节 | 运行日志，**仅时间戳不同**，内容语义一致 |
| `SmartBAR.lnk` | 2,240 字节 | 2,240 字节 | 仅卷序列号/时间戳不同，目标路径都是 `…\AeroTEST\TestExplorer\TestExplorer.exe` |
| `SmarTEST.mdb` | 477,184 字节 | 477,184 字节 | 见 §2.7 |
| `DISKFILE`（根 + RTFE） | 51,200,000 | 51,200,000 | 仿真环盘；磁盘索引区结构完全一致（Area 布局 + chksum 5199），数据区内容不同 |
| 3 × `TestTemplates\*\test.db` | — | — | **SQLite 结构完全一致** |

### 2.7 `SmarTEST.mdb`（中央目录）

- 格式：**Jet 3（Access 97）**，页大小 2048，共 233 页
- **两侧均受数据库密码保护**（`Microsoft.Jet.OLEDB.4.0` 打开报 `Not a valid password`）。`AccessParser` 亦无法解析 MSysObjects → schema 未取得
- 字节级差异：**17 页 / 347 字节（0.073%）**，全部落在 Jet 内部记录编码与页计数，**无 schema 变化**
- 可打印字符串集合差异仅存在于"测试登记"记录：

| | 移植版 | 安装包版 |
|---|---|---|
| 测试条目 | 1 条：`AERO-HOST-64901` → `C:\FcsTests\AERO-HOST-64901` | 3 条：`NewTest` / `NewTest_2` / `NewTest_3` → `C:\FcsTests\<同名>` |
| 条件 | `Obsolete Field-1` | `Obsolete Field-1` |
| 类型 | Dynamic | Dynamic |

---

## 3. 动态对比

### 3.1 服务（Windows Service）—— 已验证

| 服务名 | 移植版（本机） | 安装包版（测试机） |
|---|---|---|
| SmarTEST DHCP Server | **无** | Running / Auto / LocalSystem（`DhcpServer\dhcpsrv.exe -service`） |
| TFTP Server | **无** | Running / Auto / LocalSystem（`TFtpdeamon\tftpd64_svc.exe`） |
| SmarTESTDataServer | **无** | Running / Auto / LocalSystem（`SmarTEST Server\SmarTESTDataServer.exe`） |
| SmarTESTDiaryServer | **无** | Running / Auto / LocalSystem（`SmarTEST Server\SmarTESTDiaryServer.exe`） |
| SmarTESTBackupServer | **无** | Running / Auto / LocalSystem（`SmarTEST Server\SmarTESTBackupServer.exe`） |
| SecurityServer | **未注册为服务** | **未注册为服务**（两侧一致） |
| 侧写 | 305 个服务，**Moog 相关 0 个** | 263 个服务，**Moog 相关 5 个（全部运行中）** |

> `SecurityServer.exe` 在两侧都不是服务，仅在 HKLM 有配置项（端口 4306 = 0x10d2）。

### 3.2 端口与网络端点 —— 已验证

**安装包版（测试机）**

| 协议 | 端点 | 进程 |
|---|---|---|
| UDP | `10.30.208.200:67` / `:69` | dhcpsrv.exe |
| UDP | `0.0.0.0:69` | tftpd64_svc.exe |
| TCP | `0.0.0.0:2994` Listen | tftpd64_svc.exe |
| TCP | `0.0.0.0:5000` Listen | dhcpsrv.exe |
| TCP | `0.0.0.0:5923` Listen | SmarTESTDiaryServer.exe |
| TCP | `0.0.0.0:5924` Listen | SmarTESTBackupServer.exe |
| TCP | `0.0.0.0:5925` Listen | SmarTESTDataServer.exe |

**移植版（本机）**：上述端点**全部为 0**。

**RTFE 仿真器 (ntsim_sbc.exe) 启动后的端口 —— 两侧完全一致**

| 协议 | 端点 |
|---|---|
| UDP | `0.0.0.0:8000` |
| UDP | `0.0.0.0:9000` |
| UDP | `0.0.0.0:5982` |
| TCP | `0.0.0.0:5719` Listen |

> 与既有资料对照：`8000`（RTFE 发现）、`9000`（RTFE 会话协商）吻合。
> **新增观察**：`UDP 5982` 与 `TCP 5719` 在现有资料中未登记，建议补入通信面登记表。
> 测试机另有 WAMP 的 `Apache.exe` 监听 80（第三方，与 Moog 无关，已排除）。

### 3.3 进程 —— 已验证

**常驻状态**
- 安装包版：5 个 Moog 服务进程常驻（dhcpsrv / tftpd64_svc / 3 个 Server），父进程均为 `services.exe`
- 移植版：**0 个 Moog 进程**

**TestExplorer.exe 启动测试（两侧同法，25 秒后终止）**

| 项 | 移植版 | 安装包版 |
|---|---|---|
| 进程存活 | 是（未退出） | 是（未退出） |
| 子进程 | **0 个** | **0 个** |
| 启动日志 | **未生成**（`Logs\` 目录无新文件，目录时间戳停在 Jul 30） | **已生成** `TestExplorer_2026-09-30_11:59:45.log` |

→ 移植版在非管理员下**无法写入安装目录日志**（同 §4.4 权限问题）。

**测试机 TestExplorer 启动日志摘录（2022R1.2）**
```
ApplicationName : TestExplorer        ApplicationMode : explorer
ApplicationRegistryKey : Software\FCS Control Systems\SmarTEST\TestExplorer
DefaultOperatorWindowPath : C:\Program Files (x86)\FCS Control Systems\TestExplorer\DefaultOperatorWindows
BuildDate : Jan 30 2023, 13:59:29     MscVersion : 1933     MfcVersion : E00
WebView2Version : (空)                InterfaceVersion : 4
UsedAdapter : Any
Adapter1 : 192.168.1.112  Adapter2 : 10.30.208.200  Adapter3 : 100.100.10.122
Watchdog : 10   DdeUpdateRate : 1     Language : English
```
> 注册表根为 **`Software\FCS Control Systems\...`**（Moog 收购 FCS Control Systems 前的命名），
> 不是 `Software\Moog\...`；`DefaultOperatorWindowPath` 仍指向已不存在的
> `C:\Program Files (x86)\FCS Control Systems\...` 历史路径（**两侧机器均无该目录**）。

### 3.4 注册表 —— 已验证（最关键差异之一）

**安装包版（测试机）—— `HKLM\SOFTWARE\WOW6432Node\FCS Control Systems`**

```
\SmarTEST
    ComputerName  = DESKTOP-QIGSGG1
    ProductKey    = 5167-6019-6D75
    SmarTESTKey   = 0000-188E-84D4
    InstallType   = 0
\SmarTEST\TestExplorer      Broadcast = 10.30.255.255
\SmarTEST\SmartBAR          Broadcast = 10.13.31.255
\SmarTEST\SmarTEST Host     Binary = C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Host\smartest.exe
\SmarTEST\SmarTEST Database Binary = \\DESKTOP-QIGSGG1\SmarTESTDB\SmarTEST.mdb   ← SMB 共享路径
\Security Server
    Port = 0x10d2 (4306)   User File = .\Users.ini   Role File = .\Roles.ini
    Log Path = .\Server.log   Sound = 0   Log = 0   Version = 0   Version Number = 1.0
    System Tray = 1   Maintenance = 0   Maintenance Days = 90
```

**移植版（本机）**：`HKLM\SOFTWARE\WOW6432Node\FCS Control Systems` **完全不存在**。
仅有 `HKCU\SOFTWARE\FCS Control Systems\SmarTEST\{FcsExplorer, SmartBAR, TestExplorer, TestManager, KylinTest}`（用户级 UI 状态）。

> **影响**：移植版没有 ProductKey / SmarTESTKey / 数据库路径 / 广播地址 / Security Server 端口，
> 上位机只能退回内置默认值 —— 无法作为完整系统运行。

### 3.5 自启动 —— 已验证

| 项 | 移植版 | 安装包版 |
|---|---|---|
| Moog 服务自启 | **0** | **5 个（Auto）** |
| 启动文件夹 | Tailscale.lnk、Ollama.lnk.bak | Run SmartPortal.lnk、RustDesk Tray.lnk、Tailscale.lnk |
| 计划任务 | 无 Moog 相关 | 无 Moog 相关 |

### 3.6 运行时行为对比 —— ntsim_sbc.exe（已验证）

两侧在可写目录中以相同方式启动，等待 30 秒后采集。

**相同项**
- 端口绑定：UDP 8000 / 9000 / 5982、TCP 5719
- DISK INDEX 结构：`FcsTestSystems index, Version 2, Number of Areas 9`，各 Area 起止块与 `chksum 5199` 完全一致
- `NUMBER OF RINGS 8` / `NUMBER OF ACUS/RING 8`
- 均正常初始化完成并进入运行态（`RTFE initialize completed`）

**不同项 ①：加载模块数与许可证**

| | 模块总数 | 许可证模块 |
|---|---|---|
| 移植版 2023R1.4 | **37** | `lsapiw64.dll`、`lspmgmtinit64.dll` **均已加载** |
| 安装包版 2022R1.2 | **31** | **无** |

→ 运行时证据与 §2.4 的导入表结论一致。

**不同项 ②：构建信息**
```
移植版  : BuildInfoGlue v2023.1.4-b170/ was built on Tue, Apr 23, 2024 4:29:05 PM by [release build]
安装包版: BuildInfoGlue v2022.1.2-b96/  was built on Mon, Jan 30, 2023 2:01:07 PM by [release build]
```

**不同项 ③：实时任务优先级（实时系统关键）**

| 任务 | 2023R1.4 | 2022R1.2 | 变化 |
|---|---|---|---|
| SCHEDULER_TASK | 30 | 30 | — |
| SMARTNET_RT_TASK | 28 | 28 | — |
| DISK_IO_TASK | **23** | **27** | ↓4 |
| GENERATION_TASK | **27** | **26** | ↑1 |
| STORAGE_TASK | **26** | **25** | ↑1 |
| FNET_TASK | **25** | **23** | ↑2 |
| SBC_TASK | **24** | **22** | ↑2 |
| **UI_UPDATE_TASK** | **22** | **不存在** | **新增** |
| SMARTNET_NRT_TASK | 21 | 21 | — |
| BACKUP_TASK | 20 | 20 | — |
| RTFE_SESSION_TASK_1..8 | 17 | 17 | — |
| SDS_EXPORT_STATE_TASK | 16 | 16 | — |
| SDS_CMD_HANDLER_TASK | 15 | 15 | — |
| RTFE_API_HANDLER_TASK | 14 | 14 | — |
| RTFE_CONFIG_WRITE_TASK | 13 | 13 | — |
| DIARY_IO_TASK | 10 | 10 | — |
| RAID_UPDATE_TASK | 9 | 9 | — |

**不同项 ④：初始化流程**

| 日志行 | 2023R1.4 | 2022R1.2 |
|---|---|---|
| `GETSETTINGS_XML_SUCCESS: TRUE` | — | **有** |
| `REPLY: GET_SETTINGS_REPLY_HANDLER : KSDSGETSETTINGSREPLY` | — | **有** |
| `Failed to connect to SDS server: 127.0.0.1` | **有** | — |
| `MAINTENANCE_SESSIONS read properties from RTFE disk.` | **有** | — |
| `Limit check interval value: 5` | **有** | — |
| `Process check interval value: 1` | **有** | — |
| `Download check interval value: 1` | **有** | — |
| `ESD/EXPORT_DATA_ABORT` | — | **有 ×2** |
| `Setting Controller properties finished` | **有** | — |

→ 2022R1.2 会与 SDS 做一次设置 XML 往返；2023R1.4 改为直接读本地 RTFE 盘属性，
并新增限制/进程/下载检查间隔参数。

**不同项 ⑤：Program Files 下的启动失败（移植版特有，已验证）**

```
移植版直接在 C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Hardware Emulators\RTFE 下运行：
    2026-09-30 11:39:02 | Diskfile already in use... Simulator is already running
复制到可写目录后：正常启动（见上）
```
根因：本机用户 `YYY\yyy` **非管理员**，对 `Program Files` 下的 `DISKFILE` **访问被拒绝**
（实测独占打开报「对路径的访问被拒绝」，而非共享冲突）→ 程序把写失败误报为"已在运行"。
`LOG.TXT` 亦无法写入。

---

## 4. 安全对比

### 4.1 数字签名 —— 两侧全部未签名（已验证）

对两侧全部 `*.exe` / `*.dll` 执行 `Get-AuthenticodeSignature`：**28 / 31 个全部为 `NotSigned`**。
包括 TestExplorer.exe、smartest.exe、ntsim_sbc.exe、SmarTEST Server 三件套、全部 plugin、
SecurityServer.exe、AcsDump.exe、Uninstall.exe、第三方 DhcpServer / TFtpdeamon 组件。

### 4.2 ASLR / DEP / CFG —— 两侧基本一致（已验证）

`DllCharacteristics` 汇总（两侧相同）：

| 文件 | 标志 |
|---|---|
| TestExplorer.exe | `NX_COMPAT, TERMINAL_SERVER_AWARE` → **无 DYNAMIC_BASE（ASLR 关闭）** |
| smartest.exe | `NX_COMPAT` → **ASLR 关闭** |
| ntsim_sbc.exe | `NX_COMPAT` → **ASLR 关闭** |
| AcsDump.exe | `NX_COMPAT, TERMINAL_SERVER_AWARE` → **ASLR 关闭** |
| SecurityServer.exe | **无任何标志**（无 NX / 无 ASLR / 无 SEH） |
| DhcpServer\dhcpsrv.exe、dhcpwiz.exe、sqlite3.dll | **无任何标志** |
| SmarTEST Server 三件套 + 9 个 plugin | `DYNAMIC_BASE, NX_COMPAT [, TERMINAL_SERVER_AWARE]` → ASLR 开启 |
| Tftpd64 系列 | `DYNAMIC_BASE, NX_COMPAT, TERMINAL_SERVER_AWARE` |
| Uninstall.exe | `DYNAMIC_BASE, NX_COMPAT, NO_SEH, TERMINAL_SERVER_AWARE` |

**两侧均无 `GUARD_CF`（CFG 控制流保护）**、**均无 `FORCE_INTEGRITY`**。

### 4.3 防火墙规则 —— 差异极大（已验证）

| | 移植版 | 安装包版 |
|---|---|---|
| 规则总数 | 912 | 602 |
| Moog 相关 | **0**（仅有 1 条来自团队 KylinTest 的规则） | **13 组 × 入/出方向，全部启用** |

安装包版的 13 组规则：
```
Moog TFTP Server        Moog TestExplorer      Moog SmarTEST Host
Moog Diary Server       Moog Data Server       Moog Backup Server
Moog Security Server    Moog Simulated RTFE    Moog SMC Proxy Manager
Moog Test Portal        Moog DhcpServer        DHCP Server for Windows (×12 条)
```

> 本机仅有的 `Simulated SmarTESTRtfe Application` 规则指向
> `D:\project\test_new\kylintest_trans\...\software\aerotest\smartest hardware emulators\rtfe\ntsim_sbc.exe`
> —— 是团队自身 KylinTest 交付物的遗留，**与移植版无关**。

### 4.4 目录权限 —— 已验证

| | 移植版 | 安装包版 |
|---|---|---|
| Owner | `BUILTIN\Administrators` | — |
| 权限 | `BUILTIN\Users = ReadAndExecute`（**无写权限**）；Administrators/SYSTEM/TrustedInstaller = FullControl | — |
| 采集结果 | 成功（1482 字节） | **采集为空**（脚本内并发调用未落地，需补采） |

实测后果（见 §3.6 ⑤）：非管理员用户在 `Program Files` 下无法写 `DISKFILE` / `LOG.TXT` / `Logs\`。

### 4.5 许可证机制现状（已验证）

| 检查项 | 移植版（本机） | 安装包版（测试机） |
|---|---|---|
| Sentinel RMS 服务/驱动 | **未安装** | **未安装** |
| `HKLM\SOFTWARE\{SafeNet Sentinel, Rainbow Technologies, Sentinel}` | **不存在** | **不存在** |
| 许可证文件（`.lic`/`lservrc`/`.v2c`/`.h2r`） | **无** | **无** |
| Winsock LSP 注册 | **无 Moog 项** | **无 Moog 项** |
| 许可证库文件 | `lsapiw64.dll` + `lspmgmtinit64.dll` 存在 | 同（**但为死文件，无程序引用**） |
| 许可证库运行时加载 | **加载（37 模块）** | **不加载（31 模块）** |
| 应用级 Key | `HKLM\...\SmarTEST\{ProductKey, SmarTESTKey}` **无** | `ProductKey=5167-6019-6D75`、`SmarTESTKey=0000-188E-84D4` |
| `hw_config.xml` 中 `<Key Value="…">` | 全 0（未设置），两侧一致 | 全 0（未设置） |

**结论（强推断）**：2023R1.4 的 RTFE 仿真器会去 Sentinel RMS 取许可证，但**当前两台机器都没有可用的
许可证服务端或授权文件**；程序仍能正常启动并进入运行态，说明其走 standalone 路径或校验失败不阻断。
**该结论需通过"阻断/移除 lsapiw64.dll 后观察行为"来最终确认 —— 本轮未做（会破坏基线）。**

### 4.6 网络共享 —— 差异（已验证）

| 共享名 | 移植版 | 安装包版 |
|---|---|---|
| `SmarTESTDB` | → **`C:\SmarTESTDB`** | → **`<安装目录>\SmarTEST Database`** |
| `FcsTests` | **无** | → `C:\FcsTests`（Test-Folder） |
| 默认共享 | `C$` `D$` `ADMIN$` `IPC$` | — |

**关键**：两侧 `SmarTESTDB` 指向**不同路径**，且是**两份独立的 MDB**：

| | 移植版 | 安装包版 |
|---|---|---|
| 安装目录内 MDB | `…\AeroTEST\SmarTEST Database\SmarTEST.mdb`，2024-04-26 | `…\AeroTEST\SmarTEST Database\SmarTEST.mdb`，2026-09-24 |
| `C:\SmarTESTDB\SmarTEST.mdb` | **存在**，2026-05-27 | — |
| `C:\FcsTests\` | **不存在** | `NewTest` / `NewTest_2` / `NewTest_3` |

→ 移植版的实际数据落在 `C:\SmarTESTDB`，而安装目录内那份是 2024-04 的旧副本；
安装包版的数据在安装目录并由服务共享，测试工程目录在 `C:\FcsTests`。

### 4.7 本地用户与组 —— 环境差异（已验证）

| | 移植版 | 安装包版 |
|---|---|---|
| 当前用户 | `YYY\yyy`（**非管理员**） | `DESKTOP-QIGSGG1\Administrator` |
| SmarTEST 相关专用账户 | **无** | **`Operator`（描述 "Operator for SmarTEST System"）** |
| 其他 | `CodexSandboxOffline/Online`、`WsiAccount` | `hfut` |
| Administrators 成员 | `YYY\Administrator`、`YYY\yyy` | `DESKTOP-QIGSGG1\Administrator`、`DESKTOP-QIGSGG1\hfut` |

→ 安装包版创建了业务用账户 **`Operator`**；移植版没有。

### 4.8 端口暴露面

安装包版的 5 个服务全部以 **LocalSystem** 运行并监听 `0.0.0.0`（全网卡）：
DHCP 67/69/5000、TFTP 69/2994、SmarTEST Server 5923/5924/5925。
移植版无此暴露面（但也没有对应功能）。

---

## 5. 差异总清单（按影响排序）

### A. 版本/功能代差（2023R1.4 相对 2022R1.2 的新增与变更）

| 编号 | 差异 | 影响 |
|---|---|---|
| A-1 | 新增 Sentinel RMS 浮动许可证校验 + feature 门控 | 授权模型变更，涉及通道/频率/会话/选项目 |
| A-2 | RTFE 实时任务优先级重排，新增 `UI_UPDATE_TASK` | 实时调度行为变更 |
| A-3 | 新增限制/进程/下载检查间隔参数 | 运行期策略参数 |
| A-4 | 去掉与 SDS 的 `GETSETTINGS_XML` 往返，改为读本地 RTFE 盘 | 初始化时序变更，影响与 DataServer 的交互 |
| A-5 | 运行时库 msvcrt → UCRT | 部署依赖变化（需 UCRT） |
| A-6 | RTFE 仿真器改用 GNU Ada 13.1 + MSYS2 工具链构建 | 构建链变更 |
| A-7 | SmarTEST Server / plugin 同步原语改为 SRW 锁 | 并发模型变更 |
| A-8 | 3 个 Server / AcsDump / plugin 的 PE checksum 置 0 | 构建配置变化 |
| A-9 | 移除 `SmarTEST Export Tool`、`SMC Proxy Manager`、`RTFE Ringbuffer Analyzer` | **功能被裁掉**（不再是安装内容） |
| A-10 | `Documentation\` 不再随包分发 | 交付形态变化 |

### B. 部署完整性差异（移植版缺什么）

| 编号 | 缺失内容 | 后果 |
|---|---|---|
| B-1 | `HKLM\...\FCS Control Systems` 全部机器级配置 | 无 ProductKey/SmarTESTKey/DB 路径/广播地址/SecurityServer 端口 |
| B-2 | 5 个 Moog 系统服务 | RTFE PXE/TFTP 启动、数据/日志/备份服务全部不可用 |
| B-3 | 13 组防火墙例外 | 网络发现与入站通信受限 |
| B-4 | `C:\FcsTests` 测试目录 + `FcsTests` 共享 | 无测试工程存放位置 |
| B-5 | 5 个功能组件目录（见 A-9/A-10） | 导出、SMC 代理、环盘分析、原厂文档不可用 |
| B-6 | `Operator` 本地账户 | 业务账户治理缺失 |
| B-7 | `SmarTESTDB` 共享指向 `C:\SmarTESTDB`（与安装目录不一致） | 存在两份 MDB，数据源不唯一 |
| B-8 | `hosts` 为空 | RTFE 主机名解析未配置 |
| B-9 | 注册表无卸载项 / 无 2022R1 安装记录 | 无法干净卸载/升级 |

### C. 共同问题（两套都有）

| 编号 | 问题 |
|---|---|
| C-1 | 全部二进制**无数字签名** |
| C-2 | **无 CFG**；TestExplorer / smartest / ntsim_sbc ASLR 关闭 |
| C-3 | `SecurityServer.exe` 为 2004-04-29 VC6 构建，**DEP/ASLR/SEH 全关** |
| C-4 | `dhcpsrv.exe` / `dhcpwiz.exe` / `sqlite3.dll` 无任何缓解标志 |
| C-5 | `SmarTEST.mdb` 受密码保护但默认账户为无盐 MD5（既有结论），共享给 Everyone |
| C-6 | `SmarTESTDB` 共享位于 Program Files 内，可写权限要求高 |
| C-7 | 两个主程序在 Program Files 下需要写权限，非管理员运行即失败 |

---

## 6. 对重构项目的启示

1. **不能用"移植版"当作 2023R1.4 的功能基线做端到端验证** —— 它缺少服务、注册表配置、
   防火墙例外、共享与测试目录，只能验证单个可执行文件的行为。
2. **真正的版本基线仍是安装包版 2022R1.2**（与原厂原始二进制逐字节一致）；
   移植版可作为 **2023R1.4 增量行为的证据源**（新功能、新许可证、新实时调度）。
3. **2023R1.4 引入 Sentinel RMS 是最需要盯住的增量**：它是 feature 门控型授权
   （通道数/频率/会话数/板卡数/选项目），会直接决定新上位机的功能边界。
4. **A-9 / A-10 表明 Moog 在 2023R1.4 收缩了交付物**（去掉导出工具、SMC 代理、环盘分析、文档）。
   需要向甲方确认这些能力是否仍属交付范围。
5. **实时任务优先级变更（A-2）必须纳入实时性需求**，不能沿用 2022R1.2 的时序假设。
6. 新增登记项建议：`UDP 5982`、`TCP 5719`、`SecurityServer 端口 4306`、
   `TCP 5923/5924/5925`（三个 Server）、`DHCP 5000`、`TFTP 2994`。

---

## 7. 未覆盖 / 待验证

| 项 | 说明 |
|---|---|
| 许可证阻断实验 | 未做（需移除/改名 `lsapiw64.dll` 观察行为，会破坏基线） |
| GUI 端到端流程 | 仅验证到"进程启动 + 写日志"，未走 SmartBAR / TestManager 流程 |
| 抓包对比 | 未做报文级对比（UDP 8000/9000/5982、TCP 5719、5923-5925） |
| `SmarTEST.mdb` schema | 受密码保护，未取得；仅比对字节与字符串集合 |
| 安装包版目录 ACL | 采集脚本在测试机上未落地结果，需补采 |
| 智能卡/加密狗实物 | 两台机器均未发现硬件锁；`hw_config.xml` 的 Key 全 0 |
| `FcsExplorer` DDE / 共享内存面 | 未做运行时观测 |
| 移植版来源 | `AERO-HOST-64901`（MDB 中的台架名）非本机名，说明数据来自另一台原机 —— 出处待确认 |

---

## 附录 A · 五个缺失服务详解（专项）

> 补充采集：2026-09-30。回答「移植版缺的那些服务都是干什么用的、有什么影响」。

### A.1 服务清单与自述

| 服务名 | 可执行文件 | 监听 | 二进制内自述字符串 | 数据目录（硬编码） |
|---|---|---|---|---|
| SmarTEST DHCP Server | `DhcpServer\dhcpsrv.exe -service` | UDP 67/69、TCP 5000 | 第三方 *DHCP Server for Windows*（2016-07-17） | `C:\ProgramData\Moog\AeroTEST\Bootmodules` |
| TFTP Server | `TFtpdeamon\tftpd64_svc.exe` | UDP 69、TCP 2994 | 第三方 *Tftpd64_SE* | 同上 `…\Bootmodules` |
| SmarTESTDataServer | `SmarTEST Server\SmarTESTDataServer.exe` | TCP 5925 | `SmarTEST Data Server` | `C:/FcsTests/_RTFE_datastorage` |
| SmarTESTDiaryServer | `SmarTEST Server\SmarTESTDiaryServer.exe` | TCP 5923 | `Diary Server, stores diary data from SmarTEST RTFE's.` | `C:\FcsTests\_RTFE_diary` |
| SmarTESTBackupServer | `SmarTEST Server\SmarTESTBackupServer.exe` | TCP 5924 | `Backup Server, stores configuration data from SmarTEST RTFE's.` | `C:\FcsTests\_RTFE_backup` |

三个 SmarTEST Server 共同点：
- 都由 `Win32ServiceFramework` 实现（`InstallServer` / `ConfigServer`），**自身支持安装为服务**
- 共用 FoS socket 框架（`FSocketManager`、`AddSessionManager added FsocketManger on port %d`）
- 统一日志路径 `C:\Fcstests\SmarTESTServerLog.txt`
- `SmarTESTBackupServer.exe` 内**同时嵌入** `DiaryServer` 类与 `SecurityServer` 类
  （含 `Security Server, handles secure connections to the SmarTEST RTFE's.`、`Security Test`、`SmarTEST Security Server`）

### A.2 SmarTEST DHCP Server 的配置内容（`dhcpsrv.ini`，两侧文件一致）

```
BaseDir="C:\ProgramData\Moog\AeroTEST\Bootmodules"
IPPOOL_1=192.168.123.1-199     IPBIND_1=192.168.123.200
  └ [GENERAL_1] SUBNETMASK=255.255.255.0  BOOTFILE=SMC-M4\pxelinux.0
IPPOOL_2=10.30.208.220-221     IPBIND_2=10.30.208.200
  └ [GENERAL_2] SUBNETMASK=255.255.0.0    BOOTFILE=RTFE\pxelinux.0
                OPTION_28=10.30.255.255            ; broadcast
                OPTION_42=10.30.145.2, 10.30.208.200  ; PTP/NTP grandmaster + PC-0
SERVICENAME=SmarTEST DHCP Server      InstallAsService=7
Database=…\dhcpserver\clients.ini     TraceFile=…\dhcpserver\dhcptrc.txt
PORT_80=5000                          ; 内建 HTTP 改到 5000
[TFTP-SETTINGS] EnableTFTP=1  ROOT=$(BaseDir)  WritePermission=1
[HTTP-SETTINGS] EnableHTTP=1  ROOT=…\dhcpserver\wwwroot
[GENERAL] LEASETIME=infinite   NODETYPE=8   ExpiredLeaseTimeout=3600
```

→ 一个程序同时承担 **DHCP + PXE + TFTP + HTTP**，即**真实 RTFE / SMC 控制硬件的网络引导服务器**。

### A.3 `C:\ProgramData\Moog\AeroTEST`（安装目录之外，移植版整个缺失）

测试机实测存在，移植版**完全不存在**：

```
C:\ProgramData\Moog\AeroTEST\
├── Bootmodules\                     ← DHCP/TFTP 要分发的引导内容
│   ├── RTFE\        RTFE.iso (270,346,240 B) + linux_rtfe (17 MB) + pxelinux.0 + isolinux
│   ├── SMC\         SMC-H1.iso (38 MB) + SMC-M4.iso (37 MB)
│   ├── SMC-H1\ SMC-M4\             各自的 pxelinux 引导树
│   ├── nextGenModules\  bcu/gpiou/mcu/tcu_firmware.opk (各 16~17 MB)
│   │                    upload_tcefirmware_and_reboot.exe
│   └── Hardware.xml
└── DhcpServer\
    ├── clients.ini       租赁/已知客户端数据库
    ├── dhcptrc.txt       租约跟踪日志
    └── wwwroot\          内建 HTTP 根
```

> **`原厂资料/Moog/AeroTEST/` 正是这份目录的副本**（53 文件 / 489 MB，含 `moog 镜像` 中的 RTFE.iso、SMC-H1.iso、SMC-M4.iso）。

### A.4 缺失的实际影响

| # | 影响 | 证据 |
|---|---|---|
| 1 | **真实硬件起不来**：无 DHCP/PXE/TFTP/HTTP 引导服务，且无引导镜像 → RTFE、SMC-H1/M4、TCU/MCU/BCU 板卡的网络引导与固件上传全部不可用 | `dhcpsrv.ini` 三个路径在本机**全部不存在**；服务未注册 |
| 2 | **仿真器成为唯一可跑的形态**：只能运行 `ntsim_sbc.exe`，无法对接真实硬件 | §3.6 实测仿真器可跑；服务面为 0 |
| 3 | **数据/日记/备份三个服务面缺失**：测试采样数据、各 RTFE 日记事件、RTFE 配置备份/恢复都无服务侧收集 | 硬编码目录 `_RTFE_datastorage` / `_RTFE_diary` / `_RTFE_backup` 均不存在 |
| 4 | **导出功能不可用**：DataServer 是导出插件的宿主（`PluginManager` / `ExportType`），缺服务则该路径上的 CSV/DATS/FSTRM/RBFR/RPC3 导出不工作 | 8 个 plugin DLL 齐全但无宿主进程 |
| 5 | **单元级工作目录缺失**：`C:\FcsTests\<测试名>\{samples, diary, host_scripts, rtfe_scripts, random_waveforms, WorkSpaces, test.db}` 是服务的落盘位置 | 移植版 `C:\FcsTests` **不存在** |
| 6 | **安全服务无配置**：`HKLM\…\FCS Control Systems\Security Server`（端口 4306、`Users.ini`、`Roles.ini`）在移植版不存在 | §3.4 注册表对比 |
| 7 | **中央目录位置未配置**：`SmarTEST Database\Binary` = `\\主机\SmarTESTDB\SmarTEST.mdb` 缺失 | §3.4 |

### A.5 关键澄清：移植版其实**不缺程序，缺的是「安装动作」**

实测移植版已具备全部相关可执行文件：

| 文件 | 大小 | 存在 |
|---|---|---|
| `SmarTEST Server\SmarTESTDataServer.exe` | 766,976 | ✓ |
| `SmarTEST Server\SmarTESTDiaryServer.exe` | 474,112 | ✓ |
| `SmarTEST Server\SmarTESTBackupServer.exe` | 488,448 | ✓ |
| `DhcpServer\dhcpsrv.exe` | 114,688 | ✓ |
| `TFtpdeamon\tftpd64_svc.exe` | 253,440 | ✓ |
| `SmarTEST Tools\SecurityServer.exe` | 2,433,112 | ✓（与安装包版逐字节相同） |
| `SmarTEST Server\plugins\*` + `plugins-optional\*` | 8 个 | ✓ |

真正缺的只有三样：
1. **服务注册**（没有任何人执行过 `Win32ServiceFramework::InstallServer`，也没有导入 `.reg`/安装脚本）
2. **安装目录之外的运行数据目录** `C:\ProgramData\Moog\AeroTEST`
3. **HKLM 机器级配置** `HKLM\SOFTWARE\WOW6432Node\FCS Control Systems\*`

→ 移植版属于「程序文件拷贝到位、安装期动作全部没做」的状态。

### A.6 补充：SecurityServer 的定位

`SecurityServer.exe`（2004-04-29 VC6 构建，DEP/ASLR/SEH 全关）在**两侧都不是 Windows 服务**，
而是按需启动；其配置读取 `Software\FCS Control Systems\Security Server` 注册表键与 `.\Users.ini` / `.\Roles.ini`。
同一套 `SecurityServer` 代码也编入了 `SmarTESTBackupServer.exe`。
移植版**有该 exe 文件但没有其注册表配置**。

### A.7 建议补入登记表的新增项

| 项 | 值 | 来源 |
|---|---|---|
| SecurityServer 端口 | **4306** (0x10d2) | HKLM `Security Server\Port` |
| SmarTESTDataServer 端口 | 5925 | 运行期实测 |
| SmarTESTDiaryServer 端口 | 5923 | 运行期实测 |
| SmarTESTBackupServer 端口 | 5924 | 运行期实测 |
| DHCP 内建 HTTP 端口 | 5000（非 80） | `dhcpsrv.ini PORT_80` |
| DHCP 地址池 / PXE 引导文件 | `192.168.123.1-199`→`SMC-M4\pxelinux.0`；`10.30.208.220-221`→`RTFE\pxelinux.0` | `dhcpsrv.ini` |
| DHCP 时间同步 Option | `OPTION_42 = 10.30.145.2, 10.30.208.200` | `dhcpsrv.ini` |
| 服务统一日志路径 | `C:\Fcstests\SmarTESTServerLog.txt` | 二进制字符串 |
| 三个服务数据目录 | `C:/FcsTests/_RTFE_datastorage`、`C:\FcsTests\_RTFE_diary`、`C:\FcsTests\_RTFE_backup` | 二进制字符串 |

---

## 附录 · 原始数据位置

本机临时目录 `%TEMP%\cmp\`：

```
reports\S1_inventory.txt / .json      文件清单与哈希全量
reports\S2_pe.json                    全部 PE 文件元数据
reports\S2_pe_diff.txt                PE 差异报告
reports\S3_imports.txt                函数级导入表差异
reports\S4_text.txt                   文本/结构化文件差异
dyn\local\   dyn\remote\              两侧动态采集（服务/进程/端口/注册表/自启动/ACL/防火墙/用户组/LSP）
dyn\run_local\  dyn\app_local\        本机运行期采集
dyn\app_remote\                       测试机运行期采集
mdb\                                  两份 SmarTEST.mdb 副本
mirror_remote\AeroTEST\               安装包版镜像（221 MB，312 文件）
remote_ntsim_stdout.txt               安装包版模拟器启动日志
```

测试机 `C:\Windows\Temp\`：`cmp_dyn\`（动态采集）、`run_installed\`、`app_installed\` 及采集脚本。
