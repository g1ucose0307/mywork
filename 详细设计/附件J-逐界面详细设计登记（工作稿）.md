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
| 证据 | `SMT-UI-UIV206-20260930-001`；业务取证 `evidence/BR-SG-002`（参数表为空）；**`SMT-UI-UIV206-20261007-001`（带数据）** |
| 已观察（2026-10-07 带数据） | 左：`ControlGroup_1`（复选）→ Controllers：`CH_1`；右上：`Selected Controller: CH_1`，`Safeguarding Parameters` 表（Name=CH_1、Controller type=Pseudo）；右下：`Controller Signals` 分区；按钮 `Advanced properties`（打开通道属性对话框，见 UIV-403） |
| 动态待验证 | 参数列全量、Persistence/Hysteresis 字段、完整性检查与 Startup 门禁联动 |

### UIV-208 Define Spectrum

| 项 | 内容 |
|---|---|
| 进入条件 | 已加载测试（离线可进入） |
| 界面元素 | 页面已采集（`SMT-UI-UIV208-20260930-001`）；具体编辑区控件见该证据 |
| 动态待验证 | 三类谱的编辑结构与校验（Static/Dynamic/Endurance） |

### UIV-209 Define Dynamic Spectrum（动态谱）

**① 原版证据（证据：`SMT-UI-UIV209-20261007-001`，带数据）**

| 项 | 内容 |
|---|---|
| 进入条件 | 已加载 **Dynamic 型**测试（离线可进入） |
| 布局 | 左：「Add condition for the defined channels」树（`ControlSystem`→`ControlGroup_1`→`Conditions`→`Conditions -99999999 through 0`）；左下：「Conditions for: …」表（列 Name / Ch 1；行 `rest_condition`=0 [kN]、`Condition_0`=0 [kN]）；右：「And play them by step」树（`TestSpectrum`→`Level_1`→`Sequence_1`→`Level_0`→`Instruction_1`）；右下：`Levels` 表（列 Name / Level number / Number of blocks；行 Level_1(1,1)、Level_0(0,1)） |
| 操作 | 左区：`Add Condition` / `Delete` / `Advanced Properties`；右区：`Add` / `Delete` / `Advanced Properties` |
| 数据模型（页面可见） | 条件子节 `ConditionSubSection` 层次与首尾条件号；保留条件 `rest_condition`；层次 `Level_1/Level_0`、序列 `Sequence_1`、指令 `Instruction_1` |
| 动态待验证 | 编辑/校验/保存行为；Static/Endurance 型的页面差异（需对应测试样本，见 **UIV-208/411 缺口**） |

**② 新版设计（设计草案）**：按《样板_新建Rig》模板 A 展开（页面契约）；布局与命令待 7.4 阶段细化。

**③ 验证规则**：条件/序列/层次增删改 → 保存 → 重载一致性；与 test.db 的 `SpectrumCondition`/`InstructionBlock` 等表做映射对账（见 4.2.2）。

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

### UIV-506 导入/导出设置对话框

**① 原版证据（`SMT-UI-UIV506-20261007-001/002`）**

| 项 | 内容 |
|---|---|
| 入口 | 菜单 `Component → Import Settings / Export Settings`（菜单全项见 `SMT-UI-UIV102-20261007-001`） |
| Import | 系统文件打开对话框（`文件名(N):` + `Parameter Files (*.par)` + 打开/取消 + Shell 导航）；证据中其背后为当前选中对象的属性对话框（ConditionSubSection） |
| Export | 系统保存对话框（`文件名:` + `保存类型:` + 保存(S)/取消） |
| 待验证 | 导入/导出范围（当前对象 vs 全局）、冲突/合并处理、`.par` 文件内容格式 |

**② 新版设计（草案）**：导入/导出走稳定标识（ADR-006），文件格式与合并策略另立契约（与 TBD-007 样本联动）。

**③ 验证规则**：导出→导入往返一致；非法文件拒绝且不产生部分写入。

---

## J.5 配置与编辑器

### UIV-403 通道属性页（控制器/通道属性对话框）

**① 原版证据（`SMT-UI-UIV403-20261007-001~004`）**

| 项 | 内容 |
|---|---|
| 窗口 | 模态：`SmarTEST.<test>.<group>.<channel> Properties`（461×511；Tab 控件 id=1051） |
| Tab General | `Name`=CH_1；`Type`=Control Channel；`Owner`（空）；`Comment`（空）；`Sequence nr.`=1；`Controller type`=Pseudo（下拉）；`In service`=On（下拉）；`Address`=`10-30-208-200:7000.CONTROL_SYSTEM:1.CONTROL_GROUP:1.SINGLE_MODE_CONTROL_CHANNEL:1`；`Browser Type`=Control Channel；按钮 `Auto Apply`（复选）/`OK`/`Cancel`/`Apply` |
| Tab Execution Control | `Channel state`=Off（禁用）；`Integrator active`=Yes（禁用）；`Static value` 0 [kN]；`Amplitude` 0 [kN]；`Frequency` 0.3 [Hz]；`Phase shift` 0 [deg]；`Waveform`=Sine；`Rwf file name`；`Control method`=Cycle；`# of cycles`=10000；`Duration` 0:0:0:0；`Sweep end frequency` 1 [Hz] 等（130 节点） |
| Tab Channel Control | `Max./Min. channel range (f)`、`Dimension (f)`、`Max./Min. working range (f)` 等（131 节点） |
| Tab Tuning | `Special Function`：`Special Function Active`=Off 等（74 节点） |
| 动态待验证 | 字段取值范围/联动/校验；`Apply` 与 `Auto Apply` 语义；写入落点（test.db/MDB） |

**② 新版设计（草案）**：字段级清单进入附件 I；页面按模板 A 展开。

**③ 验证规则**：逐字段往返一致（保存→重载）；与 UIV-206 参数表联动一致。

### UIV-411 静态谱编辑页

**① 原版证据（`SMT-UI-UIV411-20261007-001`，静态样本 `de_static1`）**

| 项 | 内容 |
|---|---|
| 样本制备 | 用向导新建 Static 型测试（Template=Static，源目录 `…\TestTemplates\Static`，新建 `C:\FcsTests\DE_STATIC1`）；创建后名称在界面显示为 `de_static1`（小写） |
| 进入条件 | 已加载 **Static 型**测试（离线可进入） |
| 布局 | 左栏上下两个区间：**`up_range`** 与 **`down_range`**，各含表（列 Name / Factor (group 1)；行 `Step`=0 [%Ref]）与按钮 `Advanced Properties`/`Delete`/`Add`；右栏：`Condition Info` 树（`ControlSystem`→`ControlGroup_1`→`Conditions`→`Conditions -99999999 through 0`→`CH_1`（F8）） |
| 与 Dynamic 对比 | Static 无 `Sequence`/`Instruction` 层级，只有 `up_range`/`down_range` + `Factor`；Dynamic 为 `Level/Sequence/Instruction` 层级（见 UIV-209） |
| 与 test.db 映射 | 对应 4.2.2 分析结论：Static = `Level_1`+`StaticTestRange`、指令 `up_range`/`down_range` |
| 动态待验证 | 区间/步编辑与校验、`Advanced Properties` 内容（同族对话框）、保存与重载一致性 |

**② 新版设计（设计草案）**：与 UIV-209 共用页面模板，按测试类型分支渲染（Static/Dynamic/Endurance）。

**③ 验证规则**：三类测试各建一份样本跑同一用例集；类型差异（谱结构、字段集）逐项对照。

> 样本处理：静态样本为**受控写入实验**——前置快照 `SmarTEST_before_static.mdb`（哈希 `0D44DD7C…2CF53`）→ 新建/加载/采集 → 关闭应用回滚（哈希校验一致）+ 删除 `C:\FcsTests\DE_STATIC1`。证据包 `E-05-20261007-static-sample`（19 文件）。

### UIV-412 谱条件/子节与谱级属性

**① 原版证据（`SMT-UI-UIV412-20261007-001~003`）**

| 项 | 内容 |
|---|---|
| Spectrum Advanced Properties | 谱级属性对话框（证据 `...-001`，60 节点；字段清单见 uitree） |
| Execute command / New condition | 对话框「Execute command New condi…」Tab General：`Condition Number`=0（数字微调）；按钮 `Auto Apply`/`OK`/`Cancel`/`Apply`（证据 `...-002`） |
| ConditionSubSection 属性 | `Name`=Conditions -99999999 through 0；`Type`=ConditionSubSection；`Comment`="Setpoint conditions for group Conditions"；`Sequence nr.`=1；`Number of conditions in subsection`=2；`First condition number`=-99999999；`Last condition number`=0；`Address`=…`CONDITION_GROUP:1.ConditionSubSection:1`；`Browser Type`=ConditionSubSection（证据 `...-003`） |
| 待验证 | 条件新增/编辑的保存行为；值域与校验；与 `rest_condition(-99999999)` 保留值的交互 |

**② 新版设计（草案）**：条件/子节字段进入附件 I（与 4.2 领域对象对齐）。

**③ 验证规则**：条件增删改→保存→重载相等；保留条件不被误改。

---

## J.6 运行与监视

### UIV-601 Operator Window（FCSOP）

**① 原版证据（`SMT-UI-UIV601-20261007-001`）**

| 项 | 内容 |
|---|---|
| 入口 | 菜单 `Component → Operator Window`（另有 `Edit Operator Window`） |
| 离线行为 | 可打开独立窗口 `Operator window [SmarTEST.<test>.<group>.<conditions>]`；**离线内容为空壳**（无数据区域渲染）；关闭不影响主机 |
| 待验证 | 联机后的数据绑定、刷新、命令与权限（依赖联机（TBD-009）与样本（TBD-008）） |

**② 新版设计（草案）**：占位（迁移范围待 TBD-008）。

**③ 验证规则**：联机后逐项对照 UIV-301（监视内容）。

---

## J.7 服务与工具

### UIV-704 Security 权限管理界面

**① 原版证据（`SMT-UI-UIV704-20261007-001`）**：工具 `SmarTEST Tools\SecurityServer.exe` 启动后为「Security Server Console」（653×449 #32770）：Tab（id=1020）+ 用户/会话列表（List2 id=1001）+ 标签「Number of online users:」+ 按钮 `View Log File` / `Login...` / `Logout`（禁用）。**待验证**：用户/角色编辑入口、登录认证流程、与 `Users.ini`/`Roles.ini` 的关系（对照 DEC-006：新方案重建，不沿用）。

### UIV-705 导出工具与插件界面

**① 原版证据（文件级）**：`SmarTEST Export Tool\` 为 **Excel 模板式**工具：`SmarTEST_Export_Tool.xltm`（527,258 B）+ `mapping.tpl`（321 B）+ `parameters.tpl`（5,587 B）+ `SQLite3VB.dll`（372,736 B）。UI 未采（需 Excel 打开 xltm）。**待验证**：模板宏与数据库的交互、导出物格式（对应 TBD-015）。

### UIV-706 诊断包生成工具

**① 原版证据（`SMT-UI-UIV706-20261007-001`）**：工具 `SmarTEST Tools\AcsDump.exe` 启动后为「Acs Dump - Untitled」（1920×1017）：菜单栏 + `Items` 列表区（id=59422）+ `Ready` 状态栏（id=59393）。**待验证**：导入来源（诊断符号）、导出内容与格式、与日志/诊断包设计（16.3）的对应。

### UIV-701 Data 服务界面 / UIV-703 Backup 备份工具 —— 缺口

- `DataViewer\` 目录**为空**（未找到可执行/界面）；
- Backup 未找到独立界面；仅服务 `SmarTESTBackupServer.exe`（TCP 5924，见证据包 `E-03-20261007-ports`）。

两项均登记为**界面缺口**（原版可能仅提供命令行/服务语义），待与甲方确认验收口径。

### 附件 G 外发现：SMC Proxy Manager

工具 `SMC Proxy Manager\SmcProxyManager.exe`（控制台窗口，证据 `SMT-UI-EXTRA-SmcProxyManager-20261007-001`）**不在附件 G 的 52 项清单内**——登记为附件 G 更新候选（UIV-70x 待分配）。

---

## J.8 登记进度与下一步

| 批次 | 已完成登记 | 待补 |
|---|---|---|
| 1（2026-09-30） | UIV-101/102/103/104/105/201/202/206/208/501/502/503/507 | Tools/Network/Help 菜单转录；状态栏动态 |
| 2（2026-10-07） | **UIV-209、403、411、412、506、601、704、705、706**（本批新增）；UIV-206 补带数据证据 | UIV-701/703（未找到独立界面）、UIV-705 的 UI（需 Excel 打开 xltm）、SmcProxyManager 编号分配 |
| 3 | — | UIV-203/204/205/207/210/401/402/404~410/413（需解锁路径或健康联机） |
| 4 | — | UIV-301~307（监视与运行，需联机） |
| 5 | — | UIV-602/603（画面样本，需 TBD-008） |

**本批小结（2026-10-07）**：登录后加载 `newtest_2`（Dynamic）→ 采集 Safeguarding、Define Spectrum、通道属性 4 个选项卡、谱条件/子节属性、导入/导出、Operator Window；并启动 3 个工具（Security Server Console / Acs Dump / SmcProxyManager）取证。证据包 `E-04-20261007-uiwalk2`（46 文件）。**追加**：用向导新建 Static 型测试（`DE_STATIC1`）→ 重启清空已加载测试 → 加载后采集静态谱页（UIV-411）→ 快照回滚 + 删除样本目录；证据包 `E-05-20261007-static-sample`（19 文件）。

**本批新增发现**：
1. 通道属性对话框名含完整对象路径（`<test>.<group>.<channel>`），地址串可到叶节点（`...SINGLE_MODE_CONTROL_CHANNEL:1`）；
2. 谱条件子节属性含首/末条件号与条件数量——可作为 DBDD 字段来源；
3. `SMC Proxy Manager` 不在附件 G 的 52 项清单内（需补登记候选）；
4. `SmarTEST Export Tool` 为 Excel 模板（`SmarTEST_Export_Tool.xltm` + `mapping.tpl`/`parameters.tpl` + `SQLite3VB.dll`）；
5. `DataViewer` 目录为空、Backup 无独立界面 —— 二者作为缺口登记；
6. **登录已加载测试时无法直接换测试**：提示「A Test is already running…」（`SMT-UI-UIV201-20261007-011`）；需重启应用清空加载态——该行为纳入新版交互差异项（新版应提供“卸载/切换测试”显式入口）；
7. **新建测试的名称在界面显示为小写**（`DE_STATIC1` → `de_static1`），与 Rig 名称保留大小写的行为不同——纳入命名规则差异项。

> 说明：本稿只登记证据支持的内容；未列字段不是“不存在”，而是“待验证”。新增/变更界面条目时先更新技术方案附件 G，再回填本附件（保持编号继承，见详设 1.5）。
