# 附件 J 逐界面详细设计登记（工作稿 V0.1）

> 用途：《详细设计》第 7 章配套的逐界面登记。按技术方案附件 G 的 `UIV-*` 编号组织，一条一界面，滚动补全。
> 字段契约见《界面盘点走查清单》第 3 节；本工作稿仅登记**已采集证据**支持的内容，未取证项标记“待验证/预留”。
> 证据引用：`SMT-UI-*` 文件位于基准机 `D:\DE-evidence\E-01-20260930\` 与 `...-menus\`、`...-rtfe-sim\`；UIA 文本副本见工作区 `field/03-evidence-index/UI-20260930/uitree/`。
> 采集环境：基准机安装版 2022R1.2（2022.1.2.96），屏幕 2560×1440@125%（脚本 DPI 感知），2026-09-30。

---

## J.1 主壳与导航

### UIV-101 主窗口（SmartBAR 主框架）

| 项 | 内容 |
|---|---|
| 类别/归属 | 主壳与导航 / Desktop |
| 进入条件 | 启动 `TestExplorer.exe /workspaces /mode manager /group "SmarTEST" /app "SmartBAR"`（SmartBAR.lnk 快捷方式） |
| 布局（已确认） | 标题栏 → 菜单栏（y≈40-58）→ 工具条（y≈64-90，含 Stop 按钮 id=34985）→ SmartBAR Info 横幅（页面标题 + 副标题 + Selected Test / Selected Hardware 字段）→ 左侧 SmartBAR 导航（SmartBAR Window id=23456，宽 127）→ 主视图区（SmartBAR View id=11122）→ 状态栏（"For Help, press F1" id=59393） |
| 窗口行为 | 启动后恢复上次尺寸（实测 2578×1408 超出屏幕 → 需手工/程序调整为 2020×1290 后底行按钮可见）；标题随状态变化：加载测试后为 `SmartBAR [Default] - SmarTEST` |
| 状态显示 | Selected Test / Selected Hardware 横幅字段（id=100006/100007，含图标 id=101/102 与文本 id=102） |
| 证据 | `SMT-UI-UIV201-*`、`SMT-UI-UIV202-*` 等截图（含主窗口全貌） |
| 迁移/重建 | 新版主壳按《界面设定基线》三层布局重建；本项仅作行为基线 |
| 动态待验证 | 窗口记忆策略、多显示器行为（待专项） |

### UIV-102 菜单栏与工具栏

| 项 | 内容 |
|---|---|
| 类别/归属 | 主壳与导航 / Desktop |
| 菜单栏（BCG 自绘，无标准 HMENU，`GetMenuItemCount` 返回 -1） | 六个菜单，像素测量标签区间（物理 x）：Component `28-102`、View `112-140`、Tools `150-183`、Window `194-243`、Network `253-306`、Help `315-341`；菜单栏文本带 y≈44-58 |
| Component 菜单（已确认） | Change User... / Login... / Logout / Operator Window（子菜单）/ Edit Operator Window / Properties (Ctrl+Enter) / Import Settings / Export Settings / Load / Activate Test / Start Host / **Delete** / **Delete All** / Save As Template / Shortcut to Desktop / Exit |
| View 菜单（已确认） | New Graphics Window... / New View / Operator View / Workspaces / Toolbars / Messages / Status Bar（勾选）/ Split Horizontal（勾选）/ Split / Expand Tree / Collapse Tree / Choose Columns... / SmartBAR（勾选） |
| Window 菜单（已确认） | Close All / Cascade / Next / Prev |
| Tools / Network / Help | **待补采**（本次会话菜单点击命中不稳定；Network 菜单与工具条 “Broadcast Settings” 按钮预计相关） |
| 工具栏 | 含 Broadcast Settings 按钮（悬停提示已见）；左侧第一组为文件/编辑类图标；右上 Stop（id=34985） |
| 命令映射 | 菜单项 → 稳定命令 ID（引用《详细设计》3.3 命令目录，唯一权威）：`CMD.APP.ChangeUser`、`CMD.APP.Login`、`CMD.APP.Logout`、`CMD.APP.OperatorWindow`、`CMD.APP.Properties`、`CMD.APP.ImportSettings`、`CMD.APP.ExportSettings`、`CMD.APP.StartHost`、`CMD.APP.SaveAsTemplate`、`CMD.APP.ShortcutToDesktop`、`CMD.APP.Exit`；**目录/测试生命周期类统一用 `CMD.CAT.*`**：`CMD.CAT.LoadTest`、`CMD.CAT.ActivateTest`、`CMD.CAT.Delete`、`CMD.CAT.DeleteAll`；View 组 `CMD.VIEW.*`；Window 组 `CMD.WIN.*`（旧草案 `CMD.APP.LoadTest/ActivateTest/Delete/DeleteAll` 作废，见详设 3.3 评审整改） |
| 证据 | `SMT-UI-UIV102-20260930-001/101_menu-component`、`-102_menu-view`、`-103_menu-window` |
| 动态待验证 | Tools/Network/Help 菜单内容；工具栏按钮全集与快捷键 |

### UIV-103 状态栏与全局状态区

| 项 | 内容 |
|---|---|
| 已知 | 状态栏左侧 “For Help, press F1”（id=59393）；右侧显示当前用户（Administra…）与 NUM/功能键提示；顶栏区域有 Selected Test / Selected Hardware |
| 状态字段 | 实测未见独立连接/运行状态文字（未联机状态）；横幅与工具栏含绿色进度条状元素（加载完成后的状态条） |
| 动态待验证 | 连接态/运行态/数据时效在界面中的具体承载（需健康联机后复核） |

### UIV-104 对象树（Rig / Configuration / Test）

| 项 | 内容 |
|---|---|
| 现有形态 | SmartBAR 内以三栏列表形式出现（Rigs / Configurations / Tests，见 UIV-201），非 Explorer 对象树；Explorer 模式对象树待走查 |
| 证据 | `SMT-UI-UIV201-*` 截图与 UIA（列表控件 id=1100/1110/1120） |

### UIV-105 SmartBAR 导航与页面容器

| 项 | 内容 |
|---|---|
| 导航项（10 个，id/启用态） | Overview `2000`；Select TEST `2001`；Select RTFE `2002`；Select Controllers `2003`；Select I/O Boards `2004`；Calibrate Controllers `2005`；Setup Safeguarding `2006`；Tune Controllers `2007`；Define Spectrum `2008`；Operate Test `2009` |
| 尺寸 | 每项 114×102（物理），纵向间距 ~102；导航列宽 127 |
| 可用性矩阵（Dynamic 测试 `newtest_2`） | 加载前：仅 Overview、Select TEST 可用；加载后：+ Select RTFE、Setup Safeguarding、Define Spectrum 可用；Select Controllers / I/O / Calibrate / Tune / Operate 仍禁用（未联机） |
| Overview 页 | 已采集截图（`SMT-UI-UIV105-20260930-001`） |
| 证据 | `SMT-UI-UIV201-20260930-001/004/005`、`SMT-UI-UIV105-20260930-001` |
| 迁移/重建 | 新版按业务顺序导航重建（UI-001/UI-005）；启用态由 Host 判定（不可用原因可见） |

---

## J.2 工作流页面

### UIV-201 Select Test

| 项 | 内容 |
|---|---|
| 进入条件 | 工作流首步；选择/加载测试 |
| 界面元素 | 横幅标题 “Select Test / Select a test to Manage”；三栏列表：**Rigs**（id=1100，含表头 Name）、**Configurations**（id=1110）、**Tests**（id=1120，表头 Name/TestType）；每栏底部 **Create**/**Delete** 按钮（如 Rigs：Create id=1101 @370,1208；Delete id=1102 @492,1208），Tests 栏另有 **Load** 按钮（id=1124 @1881,1208，实测 2020×1290 窗口下 y=1224） |
| 数据实例（2022R1.2 安装版 MDB） | Rigs：`Example Rig`、`123`、`321`、`234`；Configurations：`Example Configuration`；Tests：`NewTest_2`（Dynamic） |
| 交互流程（已取证） | 单击行选中（高亮）→ 单击 Load → 模态进度框 “Loading and connecting test...” → 完成后 “Selected Test: newtest_2” 显示、导航解锁（见 UIV-105 矩阵） |
| 命令 ID 草案 | `CMD.CAT.Create(Rig/Configuration/Test)`、`CMD.CAT.Delete`、`CMD.CAT.LoadTest` |
| 证据 | `SMT-UI-UIV201-20260930-001~005`（含加载前/选中行/加载框/加载后） |
| 动态待验证 | 加载期间是否尝试连接（进度框文案 “Loading and connecting test...” 提示可能包含连接尝试）；失败路径表现 |

### UIV-202 Select RTFE

| 项 | 内容 |
|---|---|
| 进入条件 | 已加载测试（加载后导航解锁） |
| 界面元素 | 横幅 “Select RTFE / Select a RTFE to use for the test”；Hardware 列表（id=1100，表头：**Name / RTFE IP Address / Browser Type**）；底部 **Connect** 按钮（id=1101 @1874,1215） |
| 状态 | 未发现 RTFE 时列表为空；收到 RTFE 广播告警时弹出 GLOBAL ALERT 窗口（实测，见 RTFE 证据包） |
| 命令 ID 草案 | `CMD.CON.Refresh/Discover`（待确认入口）、`CMD.CON.Connect` |
| 证据 | `SMT-UI-UIV202-20260930-001` |
| 动态待验证 | 发现触发方式（自动/按钮/广播设置）、Connect 的前置校验与结果反馈；不健康 RTFE 的列表呈现 |

### UIV-206 Setup Safeguarding

| 项 | 内容 |
|---|---|
| 进入条件 | 已加载测试（离线可进入） |
| 界面元素 | 横幅 “Setup Safeguarding / Select a controller to setup safeguarding”；左侧列表（id=59648 @149,199,460,1047，通道/控制器列表）；右侧参数区（实测空表状态，见 9 月业务取证） |
| 提示 | 悬停导航项提示 “Setup the safetly limits for the current test”（原文拼写 “safetly”） |
| 证据 | `SMT-UI-UIV206-20260930-001`；业务取证 `evidence/BR-SG-002`（参数表为空） |
| 动态待验证 | 参数列全量、Persistence/Hysteresis 字段、完整性检查与 Startup 门禁联动 |

### UIV-208 Define Spectrum

| 项 | 内容 |
|---|---|
| 进入条件 | 已加载测试（离线可进入） |
| 界面元素 | 页面已采集（`SMT-UI-UIV208-20260930-001`）；具体编辑区控件见该证据 |
| 动态待验证 | 三类谱的编辑结构与校验（Static/Dynamic/Endurance） |

---

## J.3 对话框与向导

### UIV-501 新建 Rig 对话框

> 按评审 #10 整改：原版证据、新版设计、验证规则三类内容分区登记；后续页面同此。

**① 原版证据（适用于 2022R1.2 安装版；证据：`SMT-UI-UIV501-20260930-001`）**

| 项 | 内容 |
|---|---|
| 窗口 | 模态：`New rig`（454×139） |
| 控件 | 标签 `Name`；文本输入（id=1047 @808,656,286,26）；`OK`（id=1 @1114,628，**初始禁用**）；`Cancel`（id=2 @1114,662） |
| 已观察行为 | 空名称时 OK 禁用；ESC/Cancel 关闭；取消无副作用；**名称上限 50 字符**（50 通过；51/64/80 失败，且**超限静默关闭、无提示、不落库**）；**无字符校验**（`\ / : * ? " < > \|` 与中文均可创建）；**允许重名与大小写变体**；成功后对话框关闭 → 新对象追加至列表末尾并选中（无成功提示） |
| 未观察（待验证） | 空白名称、超长中文名（字节/字符边界）、多工作站并发同名、重名对象含配置/测试时的删除——“重名记录删除不持久化”已列入新版回归项 NR-16 |
| 备注（原版缺陷） | **重名记录删除不可靠**：确认框可完成、行消失，但重启后复现；本次实验最终以库快照回滚恢复基线（详见《原版实验记录_新建Rig（D1-D2-D5）》，证据包 `SMT-UI-RIGEXP`） |

**② 新版设计（设计草案）**：不照搬原版物理坐标；按《样板_新建Rig（端到端规格示例）》§2《页面行为契约》执行（入口/前置/字段规则/校验与唯一性/权限/提交/成功/失败与未知/取消与并发/可访问性）。

**③ 验证规则**：按样板 §7 用例 NR-01—NR-18（正常/边界/异常）执行；用例编号纳入《工程实施篇》用例库并与附件 A 的 PM-01 等映射。

**命令**：`CMD.CAT.CreateRig`（权威定义见详设 3.3；完整接口契约见样板 §3）。

### UIV-502 新建 Configuration 对话框

| 项 | 内容 |
|---|---|
| 控件 | 与 UIV-501 同构：`Name` 输入（id=1047 @808,656）、`OK`（id=1 @1114,628，初始禁用）、`Cancel`（id=2 @1114,662）；预计含归属 Rig 上下文（横幅 Selected Test 字段） |
| 证据 | `SMT-UI-UIV502-20260930-001` |
| 待验证 | 归属关系字段与模板选择（如有） |

### UIV-503 新建/加载测试向导

| 项 | 内容 |
|---|---|
| 控件 | `Name` 输入（id=1043 @715,574,124,22）；`OK`（id=1 @1093,750，**可用**——有默认名）；`Cancel`（id=2 @1195,750）；尺寸/步骤条未在 UIA 暴露（待截图转录） |
| 证据 | `SMT-UI-UIV503-20260930-001` |
| 待验证 | 测试类型/模板选择步骤、初始参数 |

### UIV-507 确认与警告对话框

| 项 | 内容 |
|---|---|
| 实测样本 | 对含 Configuration 的 Rig 执行 Delete → 消息框：标题 `TestExplorer`；文本 `Delete included configuration(s) first`；按钮 `确定`（系统中文按钮） |
| 行为 | 阻止破坏性删除（引用保护），操作未发生 |
| 证据 | `SMT-UI-UIV507-20260930-001` |
| 命令 ID 草案 | `DLG.WarnBlockedDelete`（通用确认/警告框机制 `DLG.Confirm`） |
| 设计对齐 | 对应新版 BR-010/FR-CAT-007（引用清单与阻止）、UI-021/024（确认与危险操作） |

---

## J.4 登记进度与下一步

| 批次 | 已完成登记 | 待补 |
|---|---|---|
| 1 | UIV-101/102/103/104/105/201/202/206/208/501/502/503/507 | Tools/Network/Help 菜单转录；状态栏动态；UIV-504（复制）、505（发布/验证）、506（导入/导出）入口与内容 |
| 2 | — | UIV-203/204/205/207/401~413（需解锁路径或健康联机） |
| 3 | — | UIV-210/301~307（监视与运行，需联机） |
| 4 | — | UIV-601~603（画面样本）、701~706（服务与工具） |

> 说明：本稿只登记证据支持的内容；未列字段不是“不存在”，而是“待验证”。新增/变更界面条目时先更新技术方案附件 G，再回填本附件（保持编号继承，见详设 1.5）。
