# FCS Control Systems 注册表对比（SmarTEST 的真实注册表根）

> 说明：`05_registry_moog.txt` 当初只搜了 `Moog` 关键字，**会漏掉本软件真正的注册表根**。
> TestExplorer 启动日志显示 `ApplicationRegistryKey = Software\FCS Control Systems\SmarTEST\TestExplorer`，
> 故补采本文件。采集时间 2026-09-30。

## 1. 安装包版（测试机 DESKTOP-QIGSGG1）

### HKLM\SOFTWARE\WOW6432Node\FCS Control Systems  ← 移植版完全没有

```
HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\FCS Control Systems

HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\FCS Control Systems\Security Server
    Sound            REG_DWORD  0x0
    Log              REG_DWORD  0x0
    Log Path         REG_SZ     .\Server.log
    Version          REG_DWORD  0x0
    Version Number   REG_SZ     1.0
    User File        REG_SZ     .\Users.ini
    Role File        REG_SZ     .\Roles.ini
    Port             REG_DWORD  0x10d2          (= 4306)
    System Tray      REG_DWORD  0x1
    Maintenance      REG_DWORD  0x0
    Maintenance Days REG_DWORD  0x5a            (= 90)

HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\FCS Control Systems\SmarTEST
    ComputerName  REG_SZ  DESKTOP-QIGSGG1
    ProductKey    REG_SZ  5167-6019-6D75
    SmarTESTKey   REG_SZ  0000-188E-84D4
    InstallType   REG_SZ  0

HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\FCS Control Systems\SmarTEST\SmartBAR
    Broadcast     REG_SZ  10.13.31.255

HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\FCS Control Systems\SmarTEST\SmarTEST Database
    Binary        REG_SZ  \\DESKTOP-QIGSGG1\SmarTESTDB\SmarTEST.mdb

HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\FCS Control Systems\SmarTEST\SmarTEST Host
    Binary        REG_SZ  C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Host\smartest.exe

HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\FCS Control Systems\SmarTEST\TestExplorer
    Broadcast     REG_SZ  10.30.255.255
```

### HKCU\SOFTWARE\FCS Control Systems\SmarTEST（用户级 UI 状态）

子键：`TestExplorer\{ColSize, Settings\*}`、`TestManager\{Settings\*}`

## 2. 移植版（本机 YYY）

```
HKLM:\SOFTWARE\WOW6432Node\FCS Control Systems      → 不存在
HKLM:\SOFTWARE\FCS Control Systems                  → 不存在
```

仅存在用户级键：

```
HKEY_CURRENT_USER\SOFTWARE\FCS Control Systems\SmarTEST
    FcsExplorer\Graphics   （AutoScale/Precision/Padding/Representation/Sample Rate/Update Rate/…）
    KylinTest\{ColSize, Settings\*}
    SmartBAR\{ColSize, Settings\*}
    TestExplorer\{ColSize, Settings\*}
    TestManager\{Settings\*}
```

> 注意：移植版 HKCU 下的 `KylinTest` 键属于团队自身的麒麟移植工程，不是原厂组件。

## 3. 差异与影响

| 项 | 移植版 | 安装包版 | 影响 |
|---|---|---|---|
| `ProductKey` | **无** | `5167-6019-6D75` | 无产品授权标识 |
| `SmarTESTKey` | **无** | `0000-188E-84D4` | 无系统 Key |
| `InstallType` | **无** | `0` | 无安装类型记录 |
| `SmarTEST Database\Binary` | **无** | `\\DESKTOP-QIGSGG1\SmarTESTDB\SmarTEST.mdb` | 中央目录位置未配置 |
| `SmarTEST Host\Binary` | **无** | `…\SmarTEST Host\smartest.exe` | Host 路径未配置 |
| `TestExplorer\Broadcast` | **无** | `10.30.255.255` | 发现广播地址未配置 |
| `SmartBAR\Broadcast` | **无** | `10.13.31.255` | 同上 |
| `Security Server\Port` | **无** | `4306` | 安全服务端口未配置 |
| `Security Server\{User File, Role File}` | **无** | `.\Users.ini` / `.\Roles.ini` | 账户/角色来源未配置 |

→ 移植版只能依赖程序内置默认值启动，**不具备完整系统的配置面**。
