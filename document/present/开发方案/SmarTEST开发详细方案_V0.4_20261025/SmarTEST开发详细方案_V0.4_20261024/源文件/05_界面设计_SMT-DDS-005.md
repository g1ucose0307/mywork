# SmarTEST 上位机软件重构开发详细方案 · 分册：界面详细设计

> 文档编号：SMT-DDS-005 | 版本：**V0.3（界面体系设计 + 逐界面登记整合）** | 编制日期：2026-10-21
> **本文档的由来（按甲方意见）**：由原《分册-界面体系设计》与《附件 J 逐界面详细设计登记（工作稿）》**整合为一个文档**——界面设计"独立开展，关键是定义好和功能模块的接口"（甲方业务部门意见），因此体系规则与逐页登记必须同处一册，避免两处分头维护。
> 上级文档：总方案 SMT-DDS-001 V0.4；模块设计 SMT-DDS-002 V0.4；界面实现算法、视觉规格和接口矩阵见本文件第 7.12 节。
> 依据：甲方"界面设计（图纸级）"要求（界面组成架构图 / 每界面用途 / 界面类型表（主界面·子界面·对话框·icon·通知）/ 级联关系 / 界面对应功能一览表）；GB/T 8567-2006（软件用户手册结构 + 设计说明界面章）。

---

## 7 Desktop 与界面详细设计

> 章号沿用《开发详细方案》V0.2 第 7 章，便于与旧版引用对齐。**V0.3 结构**：7.0 方法 → 7.1 架构与类型表 → 7.2 界面—功能反向映射 → 7.3—7.10 体系设计 → 7.11 逐界面登记（原附件 J 全量并入）。

### 7.0 离线界面设计方法与走查分级

界面设计是当前“无整套系统”约束下可脱机推进的主要部分。其证据来源不依赖 RTFE 与硬件：

| 依据 | 支撑内容 | 状态 |
|---|---|---|
| 原版 GUI 离线运行（基准机安装版） | 页面结构、导航、菜单/工具栏、对话框、向导、静态属性 | 已确认可用 |
| 用户手册与内置帮助 | 每页功能、操作顺序、字段含义、术语 | 已有 |
| 反编译/IDA 数据库 | 消息处理、控件资源绑定、命令映射、状态字段、自绘路径 | 持续分析 |
| 汉化项目资产 | 点击路线图、8239 条候选文本分级、UIA+OCR 审计、深层 UI 问题 | 已有 |
| 已采截图（业务逻辑取证 `_session/`） | 主界面、SmartBAR 各页、控制器页现状 | 已有 |

**走查分级（贯穿本章与 7.11 逐界面登记）**：

| 分级 | 含义 | 设计处理 |
|---|---|---|
| L-A 离线直达 | 不连机即可打开并完成登记 | 可升为设计冻结 |
| L-B 离线可达（需步骤/样本/账户） | 离线条件下按路径可达；动态部分需标注 | 静态结构可冻结；动态部分设计草案 |
| L-C 在线依赖 | 需 RTFE/硬件/运行态触发 | 仅登记入口与骨架；动态项接口预留并登记 DSGAP |

**方法**：先按 `UIV-*` 逐页盘点和登记（7.11 逐界面登记），同步完成体系设计（7.1~7.3、7.6、7.8）；两侧汇合后再展开逐页设计（7.4、7.5）。离线能确认的按“已确认”冻结；依赖在线的按“接口预留 + DSGAP”管理，不阻塞框架冻结。

**离线验收判据**：界面模块的验收判据见《界面离线验收判据（工作稿）》（`AC-UI-*` 系列：通用判据 22 条 + 逐页判据）——界面是当前唯一可离线完整流程验收的模块（有基础/有证据/有完整度三条件均满足），该判据是 GB/T 25000.51“可验证证据”在界面侧的载体。

### 7.1 界面组成架构与界面类型表（52 项，含级联关系）

**① 界面组成架构（壳层 + 分区）**

```text
壳层（Shell）
├─ 顶栏：试验上下文 / 连接态 / 运行态 / 数据时效 / 用户
├─ 菜单与工具栏（应用级命令入口，6 组菜单）
├─ 左导航（工作流顺序链，10 步）+ 对象树（Rig/Config/Test）
├─ 主任务区（页面承载：30 项子界面）
├─ 右详情区（随选中联动；M 档折叠、S 档抽屉）
├─ 底状态栏（帮助提示 / 用户 / 输入法状态）
└─ 浮层：严重告警抽屉（最高 z 序）/ Toast / 模态对话框
```

**② 界面类型表**（落实"界面类型表 + 级联关系"；图标与通知的登记口径见 7.5.4）

| # | 代号 | UIV | 名称 | 类型 | 级联（上级 → 本界面 → 下级） | 用途 |
|---|---|---|---|---|---|---|
| 1 | `F-101` | UIV-101 | 主窗口（SmartBAR 主框架） | 主界面 | — → **F-101** → F-102/F-103/F-104/F-105 | 全局容器：承载顶栏、导航、任务区、详情区与状态栏，区分工程视图与操作员视图 |
| 2 | `F-102` | UIV-102 | 菜单栏与工具栏 | 主界面 | F-101 → **F-102** → D-505/D-506/T-701—T-706 | 六组菜单（Component/View/Tools/Window/Network/Help）与工具栏，命令与快捷键唯一映射 |
| 3 | `F-103` | UIV-103 | 状态栏与全局状态区 | 主界面 | F-101 → **F-103** → P-306/P-307 | 常驻显示试验上下文、连接态、运行态、数据时效与严重告警计数 |
| 4 | `F-104` | UIV-104 | 对象树（Rig/Configuration/Test） | 主界面 | F-101 → **F-104** → P-401/D-507 | 层级浏览与选择试验对象，联动列表与详情，提供对象级右键命令 |
| 5 | `F-105` | UIV-105 | SmartBAR 导航与页面容器 | 主界面 | F-101 → **F-105** → P-201—P-210 等 30 项 | 以工作流顺序链组织页面跳转，表达步骤可用性与不可用原因 |
| 6 | `P-201` | UIV-201 | Select Test（测试目录管理页） | 子界面 | F-105 → **P-201** → D-501—D-505/D-507 | 选择/创建/加载/卸载/删除测试，显示 Selected Test 与发布状态 |
| 7 | `P-202` | UIV-202 | Select RTFE（实时机选择页） | 子界面 | F-105 → **P-202** → — | 发现并连接实时机，显示设备身份、版本与连接结果 |
| 8 | `P-203` | UIV-203 | Select Controllers（控制器选择页） | 子界面 | F-105 → **P-203** → P-401 | 选择控制器与参数来源（模板/Pseudo），表达在线映射 |
| 9 | `P-204` | UIV-204 | Select I/O Boards（I/O 板卡选择页） | 子界面 | F-105 → **P-204** → P-402/P-404/P-405 | 选择板卡与监视组，展示通道清单与取样入口 |
| 10 | `P-205` | UIV-205 | Calibrate Controllers（标定入口页） | 子界面 | F-105 → **P-205** → P-406/P-407/P-408/P-409 | 进入四类标定子页并显示各子页状态 |
| 11 | `P-206` | UIV-206 | Setup Safeguarding（安全组与限值配置） | 子界面 | F-105 → **P-206** → P-410/P-403 | 按控制组与通道配置安全限值并执行完整性检查，表达阻断原因 |
| 12 | `P-207` | UIV-207 | Tune Controllers（实时调参页） | 子界面 | F-105 → **P-207** → — | 运行态控制参数在线调整（依赖联机，当前骨架） |
| 13 | `P-208` | UIV-208 | Define Static Spectrum（静态谱） | 子界面 | F-105 → **P-208** → P-411 | 编辑静态谱层级与区间/步，配置生效条件 |
| 14 | `P-209` | UIV-209 | Define Dynamic Spectrum（动态谱） | 子界面 | F-105 → **P-209** → P-412 | 编辑动态谱层次/序列/指令与条件 |
| 15 | `P-210` | UIV-210 | Operator View 入口 | 子界面 | F-105 → **P-210** → V-601 | 进入操作员视图（运行态），进入前校验运行态与权限 |
| 16 | `P-301` | UIV-301 | 操作员监视画面 | 子界面 | F-101/V-601 → **P-301** → P-302/P-303/P-304 | 以对象摘要、主曲线、控制带、告警摘要与关键量看板呈现运行态 |
| 17 | `P-302` | UIV-302 | 运行控制带 | 子界面 | P-301 → **P-302** → — | Startup/Start/Step/Hold/Continue/Stop/Shutdown 命令带与状态表达（含门禁原因） |
| 18 | `P-303` | UIV-303 | 实时曲线与趋势 | 子界面 | P-301 → **P-303** → — | 通道与时间窗选择、缩放、游标测量、暂停跟随，展示数据质量 |
| 19 | `P-304` | UIV-304 | 图形定义（曲线/仪表配置） | 子界面 | P-301 → **P-304** → — | 配置曲线与仪表绑定的对象与属性，形成画面显示元素 |
| 20 | `P-305` | UIV-305 | 消息/时间窗口 | 子界面 | F-101 → **P-305** → — | 按时间序列展示系统与设备消息，支持级别、筛选与历史滚动 |
| 21 | `P-306` | UIV-306 | 严重告警抽屉与 Toast | 子界面 | F-101/F-103 → **P-306** → — | 第一视觉层级承载严重告警与 Failsafe 提示，确认不删除事实 |
| 22 | `P-307` | UIV-307 | Failsafe 提示与受限状态 | 子界面 | F-101/F-103 → **P-307** → — | 表达 Failsafe 进入/恢复过程与受限命令集合，给出恢复指引 |
| 23 | `P-401` | UIV-401 | 控制器参数页 | 子界面 | F-104/P-203 → **P-401** → — | 按分组编辑控制器对象参数，对齐安全列族字段 |
| 24 | `P-402` | UIV-402 | I/O 板配置页 | 子界面 | P-204 → **P-402** → — | 编辑 I/O 板卡配置项并校验通道映射 |
| 25 | `P-403` | UIV-403 | 通道属性页（四页签） | 子界面 | P-206/P-401 → **P-403** → — | General/Execution Control/Channel Control/Tuning 四页签维护通道属性 |
| 26 | `P-404` | UIV-404 | 监视器组页 | 子界面 | P-204 → **P-404** → — | 定义监视组及其成员通道 |
| 27 | `P-405` | UIV-405 | 取样通道页 | 子界面 | P-204 → **P-405** → — | 定义采集组与取样通道，关联采样落盘 |
| 28 | `P-406` | UIV-406 | 力标定页 | 子界面 | P-205 → **P-406** → — | 编辑标定点表并保存/回读，逐字段校验容差 |
| 29 | `P-407` | UIV-407 | 硬件增益与灵敏度页 | 子界面 | P-205 → **P-407** → — | 维护增益与灵敏度字段，表达取值范围与权限要求 |
| 30 | `P-408` | UIV-408 | 位置校准页 | 子界面 | P-205 → **P-408** → — | 按标定方法（V-to-EU/ADC%）编辑点表并校验 |
| 31 | `P-409` | UIV-409 | 保护校准设置页 | 子界面 | P-205 → **P-409** → — | 设置保护校准参数并与安全关联校验 |
| 32 | `P-410` | UIV-410 | 安全组与限值配置页 | 子界面 | P-206 → **P-410** → — | 配置安全项字段全量、Persistence/Hysteresis、动作与使能，做完整性检查 |
| 33 | `P-411` | UIV-411 | 静态谱编辑页 | 子界面 | P-208 → **P-411** → — | 编辑静态谱层级/区间/步，校验区间与步长合法性 |
| 34 | `P-412` | UIV-412 | 动态/耐力谱编辑页 | 子界面 | P-209 → **P-412** → — | 编辑序列/指令层级与耐力参数，维护条件子节首末条件号 |
| 35 | `P-413` | UIV-413 | 表达式与脚本编辑器 | 子界面 | P-401 → **P-413** → — | 编辑表达式与脚本，提供变量/命令引用与语法校验提示 |
| 36 | `D-501` | UIV-501 | 新建 Rig 对话框 | 对话框 | P-201 → **D-501** → — | 创建 Rig：名称校验、成功/失败显式反馈（端到端样板） |
| 37 | `D-502` | UIV-502 | 新建 Configuration 对话框 | 对话框 | P-201 → **D-502** → — | 在指定 Rig 下创建 Configuration |
| 38 | `D-503` | UIV-503 | 新建/加载测试向导 | 对话框 | P-201 → **D-503** → — | 选择测试类型与模板、设置初始参数并创建测试 |
| 39 | `D-504` | UIV-504 | 复制测试对话框 | 对话框 | P-201 → **D-504** → — | 按选项全集（标定/安全/脚本/谱/采样/画面）复制既有测试 |
| 40 | `D-505` | UIV-505 | 发布/验证对话框 | 对话框 | P-201/F-102 → **D-505** → — | 发布前验证并展示结果清单与发布对象 |
| 41 | `D-506` | UIV-506 | 导入/导出设置对话框 | 对话框 | F-102 → **D-506** → — | 以 .par 文件导入/导出当前对象设置，处理格式不匹配与冲突 |
| 42 | `D-507` | UIV-507 | 确认与警告对话框 | 对话框 | 全局（F-101 层） → **D-507** → — | 危险操作二次确认与阻断提示（如"被引用对象不可删除"） |
| 43 | `D-508` | UIV-508 | 数据下载与后处理对话框 | 对话框 | P-301 → **D-508** → — | 选择下载 Session 并执行后处理（依赖联机与数据服务） |
| 44 | `V-601` | UIV-601 | Operator Window（FCSOP） | 虚拟画面 | P-210 → **V-601** → V-602 | 操作员独立窗口；离线为空壳，联机后呈现监视与控制 |
| 45 | `V-602` | UIV-602 | HTML Synoptic 组态画面 | 虚拟画面 | V-601 → **V-602** → V-603 | 组态画面呈现（声明式绑定 + 受控命令） |
| 46 | `V-603` | UIV-603 | WebView2 消息桥 | 虚拟画面 | V-602 → **V-603** → — | 承载画面与宿主之间的受控消息通信 |
| 47 | `T-701` | UIV-701 | Data 服务界面 | 工具界面 | F-102 → **T-701** → — | 数据服务可见入口与状态展示（原版无独立界面，缺口已登记） |
| 48 | `T-702` | UIV-702 | Diary 日记查看 | 工具界面 | F-102 → **T-702** → — | 查询运行日记与事件记录 |
| 49 | `T-703` | UIV-703 | Backup 备份工具 | 工具界面 | F-102 → **T-703** → — | 备份配置、执行与恢复（原版仅服务） |
| 50 | `T-704` | UIV-704 | Security 权限管理界面 | 工具界面 | F-102 → **T-704** → — | 用户/角色/会话管理与登录审计 |
| 51 | `T-705` | UIV-705 | 导出工具与插件界面 | 工具界面 | F-102/D-508 → **T-705** → — | Excel 模板式数据导出与插件交互 |
| 52 | `T-706` | UIV-706 | 诊断包生成工具（Acs Dump） | 工具界面 | F-102 → **T-706** → — | 采集与导出诊断数据，供故障定位与支持 |

**③ 图标清单（按类别；图标不单独成界面，按"类型"登记）**

| 类别 | 语义 | 标识规则 `ICO.<语义>` | 尺寸档位 | 使用位置 |
|---|---|---|---|---|
| 导航 | 工作流步骤 10 个 | `ICO.NAV.<STEP>` | 24 / 32 | F-105 导航项 |
| 对象 | Rig / Configuration / Test | `ICO.OBJ.<TYPE>` | 16 / 20 | F-104 对象树、列表 |
| 状态 | 连接态 5 / 运行态 6 / 数据态 4 | `ICO.ST.<STATE>` | 16 | F-103 状态区、列表状态列 |
| 运行控制 | 启动/开始/步进/保持/继续/停止/安全停机 | `ICO.RUN.<CMD>` | 24（主操作用 32） | P-302 控制带 |
| 编辑 | 新建/复制/删除/编辑/应用/重置 | `ICO.EDIT.<ACTION>` | 16 / 20 | 各页动作区 |
| 文件 | 导入/导出/下载/打印 | `ICO.FILE.<ACTION>` | 20 | F-102、D-506、T-705 |
| 查看 | 刷新/筛选/列设置/缩放 | `ICO.VIEW.<ACTION>` | 16 / 20 | 列表页工具条 |
| 告警 | 信息/警告/严重/Failsafe | `ICO.ALM.<LEVEL>` | 16 / 20 / 24 | P-305/306、状态区 |
| 安全 | 权限/锁定/审核 | `ICO.SEC.<ACTION>` | 16 / 20 | T-704、权限相关按钮 |
| 工具 | 备份/日记/诊断/语言 | `ICO.TOOL.<NAME>` | 20 | F-102 工具菜单 |

> 规则：① 图标一律 SVG 源 + 多档栅格（禁止截图缩放）；② 同一语义只有一个图标，同一命令在菜单/工具栏/按钮复用同一图标；③ 关键操作（删除/停机/发布）**图标必须配文字**；④ 禁用态通过透明度与描边表达，不得改变图形语义。

**④ 通知清单（六级消息；不单独成界面）**

| 级别 | 用途 | 呈现 | 停留 | 是否需确认 | 示例 |
|---|---|---|---|---|---|
| 成功 | 操作完成 | Toast + 状态区一闪 | 3 s 自动消失 | 否 | "已创建 Rig：Rig_01" |
| 进行中 | 长任务进度 | 任务面板 + 进度条 | 任务结束 | 可取消 | "正在加载测试…（35%）" |
| 警告 | 可继续但需注意 | Toast（警告色）+ 消息窗 | 8 s 或手动关闭 | 否 | "标定容差接近上限" |
| 阻断错误 | 操作未执行 | 消息窗 + 字段标错 | 常驻至处理 | 是（确认已读） | "名称重复，未创建。（CAT.RIG.NAME_DUPLICATE）" |
| 安全事件 | Failsafe / 断线 / 状态未知 | 告警抽屉（第一层级） | 常驻 | 是（确认不删除事实） | "已进入 Failsafe：超限" |
| 需决策 | 需用户选择后继续 | 模态对话框 | 直至选择 | 是 | "有未保存修改，保存后继续？" |

**⑤ 级联关系统计**：一级 5 项、二级 30 项、三级（对话框/属性页）17 项；**用户可达最深 3 次跳转**（F-101 → P-209 → P-412）。完整层级树与"到叶子"的调用层级图见界面设计 7.11。

**⑥ 类型与模板的对应**：主界面→壳层模板；子界面→列表页/表单页/监视页/对照页模板；对话框→`D-MODAL`/`D-CONFIRM`；虚拟画面→声明式绑定模板；工具界面→列表+表单混合模板（模板装配算法见界面设计 7.12.2 ALG-UI-01）。

### 7.2 界面对应的功能一览表（功能域 → 界面，反向映射）

> 甲方要求"界面对应的功能一览表"。**两个方向都要有**：界面→功能（逐界面的功能编号、主命令、Host 方法与下游模块）见界面设计 7.2/5.6；本表给功能域→界面的**反向视图**，用于回答"某功能由哪些界面承载、界面之间如何分工"。功能与界面是多对多（口径见模块设计 19.1）。

| 功能域 | 承载界面（代号） | 功能编号 | 界面数 |
|---|---|---|---|
| A 目录与测试对象 | `F-104`、`P-201`、`D-501`、`D-502`、`D-503`、`D-504`、`D-505`、`D-506` | FN-01-03、FN-02-01、FN-02-01/02、FN-02-03/04、FN-02-05 | 8 |
| B 实时机与硬件配置 | `P-202`、`P-203`、`P-204` | FN-03-01/02、FN-03-03 | 3 |
| C 安全配置 | `P-206`、`P-410` | FN-02-02 | 2 |
| D 标定 | `P-205`、`P-406`、`P-407`、`P-408`、`P-409` | FN-05-05 | 5 |
| E 谱编辑 | `P-208`、`P-209`、`P-411`、`P-412`、`P-413` | FN-02-05 | 5 |
| F 通道与 I/O | `P-401`、`P-402`、`P-403`、`P-404`、`P-405` | FN-04-01、FN-05-02 | 5 |
| G 运行与监视 | `P-207`、`P-210`、`P-301`、`P-302`、`P-303`、`P-304`、`P-305`、`P-306`、`P-307`、`V-601`、`V-602`、`V-603` | FN-01-02、FN-01-04、FN-01-09、FN-02-02、FN-02-03、FN-04-01 | 12 |
| H 数据与导出 | `D-508`、`T-701`、`T-702`、`T-703`、`T-705` | FN-05-01、FN-05-04、FN-06-03、FN-07-04 | 5 |
| I 系统·画面·工具 | `F-101`、`F-102`、`F-103`、`F-105`、`D-507`、`T-706` | FN-01-01、FN-01-01/02、FN-01-02、FN-01-09、FN-02-02、FN-06-05 | 6 |
| J 平台服务（权限） | `T-704` | FN-06-02 | 1 |
| **合计** | — | — | **52** |

### 7.3 界面内部结构与状态流

Desktop 按五个内部模块组织（与技术方案表 3-6 一致），本设计细化到组件与职责：

| 内部模块 | 设计组件（工作名） | 职责 |
|---|---|---|
| 主壳与导航 | ShellFrame、MenuToolbarController、NavigationService、ObjectTreeView、GlobalStatusBar、AlertDock、CommandRegistry、DialogService、MessageService | 主窗口与全局区域；导航；命令注册与分发；对话框/消息统一入口 |
| 界面布局与自适应 | LayoutManager、BreakpointController、SizeTokens、DirectionController、DpiFontService、SplitterStateStore | 三层布局、断点、尺寸令牌、RTL 方向、DPI 与字体回退、Splitter 记忆 |
| 多语言与资源 | LanguageService、ResourceResolver、LanguagePackManager、TermDictionary、UnitFormatter | 语言包扫描/切换/回退；资源键解析；术语与单位；不改变业务状态 |
| 业务功能页 | 按功能域的页面模块（CAT/HW/CAL/SAFE/TUNE/SPEC/RUN/MON/DATA/LOG/BAK/HELP） | 只表达业务意图与展示状态；页面内不复制判定逻辑 |
| 通用组件与展示模型 | TableComponent、FormComponent、TreeComponent、TrendComponent、GaugeComponent、WizardComponent、NotificationComponent、TaskPanel、ViewModelBase、CommandBinding | 统一交互与状态呈现；页面与 Host 契约之间的展示模型 |

**单向状态流（硬约束）**：

```text
用户操作 → 类型化命令（CMD-*，稳定 ID + 参数）→ ViewModel → Host 接口
Host → 事件/命令结果（EVT-* / 结果码）→ ViewModel → 视图状态更新
```

- 视图不得直接访问数据库、设备协议或平台专用接口（技术方案 3.2.1）；
- 命令可用性由 Host 判定，页面只查询与展示（含不可用原因）；
- 长任务异步执行，界面线程不阻塞；任务带进度、取消与终态（UI-040~042）；
- 命名约定：资源键 `<域>.<页面>.<元素>.<用途>`；命令 ID `CMD.<域>.<动作>`；事件码 `EVT.<域>.<序号>`；图标 ID `ICO.<语义>`；同一命令在菜单/工具栏/按钮使用同一 ID 与图标。

### 7.4 主壳、导航与全局状态

布局沿《界面设定基线》6.1/6.2：工程师视图为“顶栏 + 左导航/对象树 + 中主任务 + 右详情 + 底状态栏 + 严重告警抽屉”；操作员视图为“顶栏（关键状态更大一档）+ 对象摘要 + 主曲线/主监视 + 运行控制带/告警摘要/关键量看板”。两视图共用组件与规则。

**全局状态区（壳层永久保留）**：

| 状态位 | 内容 | 表达规则 |
|---|---|---|
| 试验上下文 | Rig / Configuration / Test（含版本/发布态） | 点击可切换；切换前处理未保存与在线状态（FR-APP-005） |
| 连接状态 | Offline / Connecting / Online / Degraded / Disconnected | 文字 + 图标 + 颜色；降级与未知必须明示 |
| 运行状态 | Off / Ready / Active / Hold / Failsafe / Unknown | 文字 + 图标 + 颜色；Failsafe 进第一视觉层级 |
| 数据时效 | Current / Stale / Unavailable / Inconsistent | 过期不可信赖必须明示（UI-022、FR-MON-002） |
| 严重告警 | 最高级别 + 计数 | 任意页面可达；不得埋入二级页 |

**导航模型**：工作流顺序链（Select Test → RTFE → Controllers → I/O → Calibrate → Safeguarding → Tune → Spectrum → Operator View）+ 工程师直接导航；不满足前置条件的步骤显示不可用原因（UI-005）；返回/前进不丢失已录入内容。

**上下文与安全退出**：切换测试/断开连接/退出时统一检查未保存修改、活动运行态、未完成任务（FR-APP-005/006、UI-015）；异常退出后提供诊断与草稿恢复入口（FR-APP-007）。

### 7.5 页面模板、通用组件与视觉图例

**标准页面模板（五类 + 对照页）**：列表+详情、表单页、向导页、监视页、对照页（原版/新版或下发前后，工程态）。模板以《界面设定基线》6.3 为准，本设计固定其结构契约：标题区（上下文 + 状态）、动作区（命令按钮 + 可用性与原因）、内容区（布局管理）、反馈区（校验/消息/进度）。

**通用组件清单与设计要点**：

| 组件 | 设计要点 | 关联门禁 |
|---|---|---|
| 表格 | 列标题/单位/排序/筛选/键盘导航；虚拟化；行内状态非纯颜色；长文本省略+悬停全文 | UI-012、I18N-024 |
| 表单 | 七态字段表达（7.8）；输入格式/范围/精度与单位就近提示；联动与继承 | UI-010/011 |
| 树/对象树 | 层级、筛选、右键命令、选中态与上下文；不承载判定逻辑 | UI-006 |
| 曲线/趋势 | 通道选择、时间窗、缩放、游标、暂停/恢复跟随；绘图区不随 RTL 镜像；长时间运行资源受控 | FR-MON-004、UI-043 |
| 仪表/看板 | 关键量数值 + 单位 + 质量标识；显示形式不改变存储语义 | FR-MON-003 |
| 对话框/确认 | 统一确认模式：普通确认、危险操作二次确认、需重认证；取消无副作用 | UI-024、UI-035 |
| 消息/通知 | 六级消息（成功/进行中/警告/阻断错误/安全事件/需决策）；错误含“发生什么/影响/是否已执行/可做什么/稳定错误码” | FR-HELP-003/004 |
| 任务面板 | 下载/导出/验证/备份等长任务：进度、阶段、取消、终态与部分结果处置 | UI-040~042 |
| 谱/脚本编辑器 | 结构化编辑 + 校验定位（对象/字段）；类型专用字段不跨型混用 | FR-SPEC-002/004 |

**实现落点**：主框架、树、表格、表单、向导与运行控制用 Qt Widgets；实时曲线、组态画面与复杂可视化放入边界明确的独立组件（Qt Quick 或经批准的跨平台绘图库）；图标 SVG 源文件按档位栅格化；禁止截图缩放充当图标。

#### 7.5.4 图标与通知的登记口径

| 对象 | 是否独立界面 | 登记位置 | 规格要点 |
|---|---|---|---|
| 图标 `ICO.<语义>` | 否 | 界面设计 7.5③（尺寸档位）+ 本节（组件规范） | SVG 源 + 多档栅格（16/20/24/32，每档 1×—2×）；禁用态不得改变语义；关键操作图标必须配文字 |
| 通知 `T-TOAST` | 否 | 本节（六级消息）+ 界面设计 7.12.2 ALG-UI-06 | 六级：成功/进行中/警告/阻断错误/安全事件/需决策；错误四段式 + 稳定错误码 |
| 告警抽屉 `D-DRAWER` | 是（`P-306`） | 7.1② | 不可被普通页面遮挡；确认只清未读、不删除事实 |

### 7.6 业务功能页设计（框架，随盘点展开）

按功能域逐页展开（CAT/HW/CAL/SAFE/TUNE/SPEC/RUN/MON/DATA/LOG/BAK/APP），每页固定登记：进入条件、角色、输入输出、控件与状态、操作与命令 ID、异常与反馈、关联功能条目（FR-*）与用例。产出直接登记入 7.11。

**首个端到端样板（评审批次②）**：新建 Rig（UIV-501）已按 GB/T 8567 的 SDD 5.x / IDD / DBDD 三种模板贯通编写，见《新建 Rig 样板》——包含页面行为契约、接口契约、Host 处理、数据字段、异常恢复与用例（NR-01—NR-18）。后续页面按该样板结构推广，并与 7.11 的“原版证据 / 新版设计 / 验证规则”三分结构配套。

**原版行为实验（2026-10-07）**：在基准机（2022R1.2 安装版）上用受控实验关闭了样板的 D-1/D-2/D-5：原版名称上限 50 字符、无字符校验、超限静默失败、允许重名与大小写变体、重名记录删除不持久化、成功后追加并选中（无提示）。结论已回写样板 §1/§2/§7/§8 与 7.11.3；新旧差异统一登记于 DDR-002（差异项），证据包 `D:\DE-evidence\E-02-20261007-rig-create\`（基线已回滚校验）。

### 7.7 布局、自适应、DPI 与 RTL

数值与规则以《界面设定基线》第 3、4、5、7 节为准，本设计补充实现规则：

1. **尺寸令牌化**：间距、行高、图标、热区、顶栏/状态栏高度、侧栏宽度全部由 SizeTokens 提供，禁止页面内写死像素；布局使用布局管理器，禁止绝对坐标拼装（布局禁则）。
2. **断点行为**：L≥1600 三栏完整；M 1360~1599 详情折叠；S 1280~1359 导航窄栏、详情抽屉；<1280 不作为正常工作尺寸。压缩顺序固定，**顶栏关键状态、严重告警入口、Stop/Shutdown 入口永不压缩**。
3. **缩放**：100%/125%/150% 必保，200% 兼容；图标与热区随逻辑像素放大，不允许缩小图标凑密度。
4. **对齐与方向**：对齐使用 Leading/Trailing 语义；RTL 下壳层与标准模板整体镜像，技术字段（路径、通道 ID、IP、公式、版本号、事件码、命令 ID）局部强制 LTR，曲线坐标系与状态/安全图标不镜像（附件 E 局部 LTR 清单）。
5. **长文本**：预留 ≥30% 文本膨胀；导航与表头省略+Tooltip，表单标签可换行，危险操作按钮禁止因省略失去语义（UI-043、I18N-024）。
6. **Splitter**：按视图记忆宽度，恢复时按压缩顺序安全回裁（基线 7.5）。
7. **双平台显示与输入差异**：显式选择跨平台样式（QStyle/QSS，避免目标系统默认主题覆盖）；文件对话框明确采用 Qt 自绘或原生并接受差异；输入法（Windows IME 与麒麟 fcitx 等）的组合输入、焦点与候选窗行为纳入验证；窗口管理器行为（最大化、多显示器、置顶告警、dock/任务栏）与桌面集成（快捷键/快捷方式/文件关联，对应原版 Component 菜单 “Shortcut to Desktop”）按 14.2 与 D14-09/14-17 逐项设计（附件 E 门禁）。
8. **字体链与度量**：按《界面设定基线》第 3.4 节的平台字体表（Windows：Microsoft YaHei UI/Segoe UI/Consolas；麒麟：Noto Sans CJK/Noto Sans Mono 等）定义回退链；布局容忍两平台字体度量差异，不以 Windows 字体度量固定控件宽度。

### 7.8 多语言资源与语言包（机制见②ALG-01-08）

Desktop 内部多语言模块是固定组成（7.1）；语言包格式、资源键规范、切换/回退硬约束、RTL 与图标策略、术语与单位管理按附件 E 执行。本设计仅固定两条：语言资源不参与业务判定（DP-01）；语言切换不重置试验状态、连接、未保存输入与后台任务（I18N-013）。

### 7.9 界面状态、权限表达与跨平台一致性

**字段七态（UI-010，非仅颜色）**：必填未填 / 只读 / 继承值 / 默认值 / 已修改未应用 / 无效 / 未保存。每态固定“颜色 + 图标或边框 + 文字说明”三要素；中英文、灰度与 RTL 下均可区分。

**命令呈现态（UI-020/021）**：

| 态 | 表达 | 规则 |
|---|---|---|
| 可用 | 正常态 | 点击即执行 |
| 不可用 | 禁用 + 可查原因 | 原因来自 Host 判定；不得“外观正常、点击后报错” |
| 待确认 | 明确确认对话 | 危险与高风险操作显示对象、状态与后果（FR-RUN-005） |
| 执行中 | 进度/忙碌态 | 防重复提交；可取消时提供取消（FR-RUN-006） |
| 成功 | 结果 + 状态刷新 | 以有效反馈确认，不以点击推定（DP-08） |
| 失败/未知 | 失败或“状态未知” | 超时不得假定成功或失败；提供重查或人工确认入口（FR-RUN-007） |

**告警层级与确认**：四级（信息/警告/严重/Failsafe）固定视觉层级；Failsafe、断线、状态未知、数据过期进第一视觉层级（UI-022），不得仅写日志或短暂 Toast；确认告警不得删除事实（FR-MON-007）。

**危险操作**：Stop（受控停止）、Shutdown（安全停机类命令）与物理急停三者名称、图标与行为明确区分（UI-023、安全模型）；全局确认规则一致（UI-024）。

**权限表达**：按角色表达“可见/可用/只读/禁用+原因”，不以隐藏按钮作为权限控制（IAM-002）；执行时由 Host 重新校验（FR-RUN-003）。

---

#### 7.9.3 跨平台一致性（Windows ↔ 银河麒麟）

> 落实业务部门"保持双操作系统，Window 和麒麟功能和界面及操作的一致性"。

| 维度 | 必须一致 | 允许差异（须登记批准） | 验证判据 |
|---|---|---|---|
| 功能 | 同一操作的结果、状态变化、错误码 | 无 | `AC-XPLAT-01` |
| 界面 | 页面结构、控件顺序、文案、语义色、图标含义 | 字体（平台字体链）、文件对话框样式、窗口装饰 | `AC-XPLAT-02`（截图对照） |
| 操作 | 步骤数、快捷键、确认流程 | 平台保留快捷键（文件管理器/输入法切换） | `AC-XPLAT-03` |
| 数据 | 测试/标定/谱/交换包互相可读 | 无 | `AC-XPLAT-04` |
| 身份与审计 | 登录、越权、审计字段一致 | 无 | `AC-XPLAT-05` |

**实现约束**：① 显式选择跨平台样式（QStyle/QSS），避免目标系统默认主题覆盖控件外观；② 不以 Windows 字体度量固定控件宽度（用布局管理器）；③ 文件对话框明确采用 Qt 自绘或原生，并登记差异；④ 窗口管理器行为（最大化、多显示器、置顶告警、dock/任务栏）逐项设计（模块分册 14.2）；⑤ **麒麟环境缺位期间，本表结论一律标"条件不足"，不以 Windows 结果代替**（NEW-02 口径）。

**一致性差异清单（模板）**：`差异编号 / 维度 / 现象 / 平台 / 影响 / 处置（归零｜批准差异） / 批准人 / 日期`——仅"批准差异"可留存至验收。

### 7.10 Operator View 与组态画面（框架）

沿用受控声明式画面模型（技术方案 3.3.3）：稳定对象绑定 + 受控命令绑定；组件只获得批准范围内的数据与命令能力；FCSOP/Synoptic 按批准样本分级转换或人工重建（TBD-008）。

### 7.11 逐界面详细设计登记（原附件 J 全量并入）

> 本节是 52 项界面的**逐页登记**（原《附件 J 逐界面详细设计登记（工作稿）》）。三分结构：① 原版证据（2022R1.2 实测/截图）→ ② 新版设计 → ③ 验证规则。已完成 22 项字段级登记，其余按 7.11.8 的进度表滚动补全。
> 证据引用：`SMT-UI-*` 文件位于基准机 `D:\DE-evidence\E-01-20260930\`；采集环境：2022R1.2（2022.1.2.96），2560×1440@125%，2026-09-30。

#### 7.11.1 主壳与导航

##### UIV-101 主窗口（SmartBAR 主框架）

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

##### UIV-102 菜单栏与工具栏

| 项 | 内容 |
|---|---|
| 类别/归属 | 主壳与导航 / Desktop |
| 菜单栏（BCG 自绘，无标准 HMENU，`GetMenuItemCount` 返回 -1） | 六个菜单，像素测量标签区间（物理 x）：Component `28-102`、View `112-140`、Tools `150-183`、Window `194-243`、Network `253-306`、Help `315-341`；菜单栏文本带 y≈44-58 |
| Component 菜单（已确认） | Change User... / Login... / Logout / Operator Window（子菜单）/ Edit Operator Window / Properties (Ctrl+Enter) / Import Settings / Export Settings / Load / Activate Test / Start Host / **Delete** / **Delete All** / Save As Template / Shortcut to Desktop / Exit |
| View 菜单（已确认） | New Graphics Window... / New View / Operator View / Workspaces / Toolbars / Messages / Status Bar（勾选）/ Split Horizontal（勾选）/ Split / Expand Tree / Collapse Tree / Choose Columns... / SmartBAR（勾选） |
| Window 菜单（已确认） | Close All / Cascade / Next / Prev |
| Tools / Network / Help | **待补采**（本次会话菜单点击命中不稳定；Network 菜单与工具条 “Broadcast Settings” 按钮预计相关） |
| 工具栏 | 含 Broadcast Settings 按钮（悬停提示已见）；左侧第一组为文件/编辑类图标；右上 Stop（id=34985） |
| 命令映射 | 菜单项 → 稳定命令 ID（引用《详细设计》3.3 命令目录，唯一权威）：`CMD.APP.ChangeUser`、`CMD.APP.Login`、`CMD.APP.Logout`、`CMD.APP.OperatorWindow`、`CMD.APP.Properties`、`CMD.APP.ImportSettings`、`CMD.APP.ExportSettings`、`CMD.APP.StartHost`、`CMD.APP.SaveAsTemplate`、`CMD.APP.ShortcutToDesktop`、`CMD.APP.Exit`；**目录/测试生命周期类统一用 `CMD.CAT.*`**：`CMD.CAT.LoadTest`、`CMD.CAT.ActivateTest`、`CMD.CAT.Delete`、`CMD.CAT.DeleteAll`；View 组 `CMD.VIEW.*`；Window 组 `CMD.WIN.*`（旧草案 `CMD.APP.LoadTest/ActivateTest/Delete/DeleteAll` 作废，见接口设计 3.3 评审整改） |
| 证据 | `SMT-UI-UIV102-20260930-001/101_menu-component`、`-102_menu-view`、`-103_menu-window` |
| 动态待验证 | Tools/Network/Help 菜单内容；工具栏按钮全集与快捷键 |

##### UIV-103 状态栏与全局状态区

| 项 | 内容 |
|---|---|
| 已知 | 状态栏左侧 “For Help, press F1”（id=59393）；右侧显示当前用户（Administra…）与 NUM/功能键提示；顶栏区域有 Selected Test / Selected Hardware |
| 状态字段 | 实测未见独立连接/运行状态文字（未联机状态）；横幅与工具栏含绿色进度条状元素（加载完成后的状态条） |
| 动态待验证 | 连接态/运行态/数据时效在界面中的具体承载（需健康联机后复核） |

##### UIV-104 对象树（Rig / Configuration / Test）

| 项 | 内容 |
|---|---|
| 现有形态 | SmartBAR 内以三栏列表形式出现（Rigs / Configurations / Tests，见 UIV-201），非 Explorer 对象树；Explorer 模式对象树待走查 |
| 证据 | `SMT-UI-UIV201-*` 截图与 UIA（列表控件 id=1100/1110/1120） |

##### UIV-105 SmartBAR 导航与页面容器

| 项 | 内容 |
|---|---|
| 导航项（10 个，id/启用态） | Overview `2000`；Select TEST `2001`；Select RTFE `2002`；Select Controllers `2003`；Select I/O Boards `2004`；Calibrate Controllers `2005`；Setup Safeguarding `2006`；Tune Controllers `2007`；Define Spectrum `2008`；Operate Test `2009` |
| 尺寸 | 每项 114×102（物理），纵向间距 ~102；导航列宽 127 |
| 可用性矩阵（Dynamic 测试 `newtest_2`） | 加载前：仅 Overview、Select TEST 可用；加载后：+ Select RTFE、Setup Safeguarding、Define Spectrum 可用；Select Controllers / I/O / Calibrate / Tune / Operate 仍禁用（未联机） |
| Overview 页 | 已采集截图（`SMT-UI-UIV105-20260930-001`） |
| 证据 | `SMT-UI-UIV201-20260930-001/004/005`、`SMT-UI-UIV105-20260930-001` |
| 迁移/重建 | 新版按业务顺序导航重建（UI-001/UI-005）；启用态由 Host 判定（不可用原因可见） |

---

#### 7.11.2 工作流页面

##### UIV-201 Select Test

| 项 | 内容 |
|---|---|
| 进入条件 | 工作流首步；选择/加载测试 |
| 界面元素 | 横幅标题 “Select Test / Select a test to Manage”；三栏列表：**Rigs**（id=1100，含表头 Name）、**Configurations**（id=1110）、**Tests**（id=1120，表头 Name/TestType）；每栏底部 **Create**/**Delete** 按钮（如 Rigs：Create id=1101 @370,1208；Delete id=1102 @492,1208），Tests 栏另有 **Load** 按钮（id=1124 @1881,1208，实测 2020×1290 窗口下 y=1224） |
| 数据实例（2022R1.2 安装版 MDB） | Rigs：`Example Rig`、`123`、`321`、`234`；Configurations：`Example Configuration`；Tests：`NewTest_2`（Dynamic） |
| 交互流程（已取证） | 单击行选中（高亮）→ 单击 Load → 模态进度框 “Loading and connecting test...” → 完成后 “Selected Test: newtest_2” 显示、导航解锁（见 UIV-105 矩阵） |
| 命令 ID 草案 | `CMD.CAT.Create(Rig/Configuration/Test)`、`CMD.CAT.Delete`、`CMD.CAT.LoadTest` |
| 证据 | `SMT-UI-UIV201-20260930-001~005`（含加载前/选中行/加载框/加载后） |
| 动态待验证 | 加载期间是否尝试连接（进度框文案 “Loading and connecting test...” 提示可能包含连接尝试）；失败路径表现 |

##### UIV-202 Select RTFE

| 项 | 内容 |
|---|---|
| 进入条件 | 已加载测试（加载后导航解锁） |
| 界面元素 | 横幅 “Select RTFE / Select a RTFE to use for the test”；Hardware 列表（id=1100，表头：**Name / RTFE IP Address / Browser Type**）；底部 **Connect** 按钮（id=1101 @1874,1215） |
| 状态 | 未发现 RTFE 时列表为空；收到 RTFE 广播告警时弹出 GLOBAL ALERT 窗口（实测，见 RTFE 证据包） |
| 命令 ID 草案 | `CMD.CON.Refresh/Discover`（待确认入口）、`CMD.CON.Connect` |
| 证据 | `SMT-UI-UIV202-20260930-001` |
| 动态待验证 | 发现触发方式（自动/按钮/广播设置）、Connect 的前置校验与结果反馈；不健康 RTFE 的列表呈现 |

##### UIV-206 Setup Safeguarding

| 项 | 内容 |
|---|---|
| 进入条件 | 已加载测试（离线可进入） |
| 界面元素 | 横幅 “Setup Safeguarding / Select a controller to setup safeguarding”；左侧列表（id=59648 @149,199,460,1047，通道/控制器列表）；右侧参数区（实测空表状态，见 9 月业务取证） |
| 提示 | 悬停导航项提示 “Setup the safetly limits for the current test”（原文拼写 “safetly”） |
| 证据 | `SMT-UI-UIV206-20260930-001`；业务取证 `evidence/BR-SG-002`（参数表为空）；**`SMT-UI-UIV206-20261007-001`（带数据）** |
| 已观察（2026-10-07 带数据） | 左：`ControlGroup_1`（复选）→ Controllers：`CH_1`；右上：`Selected Controller: CH_1`，`Safeguarding Parameters` 表（Name=CH_1、Controller type=Pseudo）；右下：`Controller Signals` 分区；按钮 `Advanced properties`（打开通道属性对话框，见 UIV-403） |
| 动态待验证 | 参数列全量、Persistence/Hysteresis 字段、完整性检查与 Startup 门禁联动 |

##### UIV-208 Define Spectrum

| 项 | 内容 |
|---|---|
| 进入条件 | 已加载测试（离线可进入） |
| 界面元素 | 页面已采集（`SMT-UI-UIV208-20260930-001`）；具体编辑区控件见该证据 |
| 动态待验证 | 三类谱的编辑结构与校验（Static/Dynamic/Endurance） |

##### UIV-209 Define Dynamic Spectrum（动态谱）

**① 原版证据（证据：`SMT-UI-UIV209-20261007-001`，带数据）**

| 项 | 内容 |
|---|---|
| 进入条件 | 已加载 **Dynamic 型**测试（离线可进入） |
| 布局 | 左：「Add condition for the defined channels」树（`ControlSystem`→`ControlGroup_1`→`Conditions`→`Conditions -99999999 through 0`）；左下：「Conditions for: …」表（列 Name / Ch 1；行 `rest_condition`=0 [kN]、`Condition_0`=0 [kN]）；右：「And play them by step」树（`TestSpectrum`→`Level_1`→`Sequence_1`→`Level_0`→`Instruction_1`）；右下：`Levels` 表（列 Name / Level number / Number of blocks；行 Level_1(1,1)、Level_0(0,1)） |
| 操作 | 左区：`Add Condition` / `Delete` / `Advanced Properties`；右区：`Add` / `Delete` / `Advanced Properties` |
| 数据模型（页面可见） | 条件子节 `ConditionSubSection` 层次与首尾条件号；保留条件 `rest_condition`；层次 `Level_1/Level_0`、序列 `Sequence_1`、指令 `Instruction_1` |
| 动态待验证 | 编辑/校验/保存行为；Static/Endurance 型的页面差异（需对应测试样本，见 **UIV-208/411 缺口**） |

**② 新版设计（设计草案）**：按《样板_新建Rig》模板 A 展开（页面契约）；布局与命令待 7.6 阶段细化。

**③ 验证规则**：条件/序列/层次增删改 → 保存 → 重载一致性；与 test.db 的 `SpectrumCondition`/`InstructionBlock` 等表做映射对账（见 4.2.2）。

---

#### 7.11.3 对话框与向导

##### UIV-501 新建 Rig 对话框

> 按评审 #10 整改：原版证据、新版设计、验证规则三类内容分区登记；后续页面同此。

**① 原版证据（适用于 2022R1.2 安装版；证据：`SMT-UI-UIV501-20260930-001`）**

| 项 | 内容 |
|---|---|
| 窗口 | 模态：`New rig`（454×139） |
| 控件 | 标签 `Name`；文本输入（id=1047 @808,656,286,26）；`OK`（id=1 @1114,628，**初始禁用**）；`Cancel`（id=2 @1114,662） |
| 已观察行为 | 空名称时 OK 禁用；ESC/Cancel 关闭；取消无副作用；**名称上限 50 字符**（50 通过；51/64/80 失败，且**超限静默关闭、无提示、不落库**）；**无字符校验**（`\ / : * ? " < > \|` 与中文均可创建）；**允许重名与大小写变体**；成功后对话框关闭 → 新对象追加至列表末尾并选中（无成功提示） |
| 未观察（待验证） | 空白名称、超长中文名（字节/字符边界）、多工作站并发同名、重名对象含配置/测试时的删除——“重名记录删除不持久化”已列入新版回归项 NR-16 |
| 备注（原版缺陷） | **重名记录删除不可靠**：确认框可完成、行消失，但重启后复现；本次实验最终以库快照回滚恢复基线（详见《原版实验记录_新建Rig（D1-D2-D5）》，证据包 `SMT-UI-RIGEXP`） |

**② 新版设计（设计草案）**：不照搬原版物理坐标；按《新建 Rig 样板》§2《页面行为契约》执行（入口/前置/字段规则/校验与唯一性/权限/提交/成功/失败与未知/取消与并发/可访问性）。

**③ 验证规则**：按样板 §7 用例 NR-01—NR-18（正常/边界/异常）执行；用例编号纳入《工程实施篇》用例库并与附件 A 的 PM-01 等映射。

**命令**：`CMD.CAT.CreateRig`（权威定义见接口设计 3.3；完整接口契约见样板 §3）。

##### UIV-502 新建 Configuration 对话框

| 项 | 内容 |
|---|---|
| 控件 | 与 UIV-501 同构：`Name` 输入（id=1047 @808,656）、`OK`（id=1 @1114,628，初始禁用）、`Cancel`（id=2 @1114,662）；预计含归属 Rig 上下文（横幅 Selected Test 字段） |
| 证据 | `SMT-UI-UIV502-20260930-001` |
| 待验证 | 归属关系字段与模板选择（如有） |

##### UIV-503 新建/加载测试向导

| 项 | 内容 |
|---|---|
| 控件 | `Name` 输入（id=1043 @715,574,124,22）；`OK`（id=1 @1093,750，**可用**——有默认名）；`Cancel`（id=2 @1195,750）；尺寸/步骤条未在 UIA 暴露（待截图转录） |
| 证据 | `SMT-UI-UIV503-20260930-001` |
| 待验证 | 测试类型/模板选择步骤、初始参数 |

##### UIV-507 确认与警告对话框

| 项 | 内容 |
|---|---|
| 实测样本 | 对含 Configuration 的 Rig 执行 Delete → 消息框：标题 `TestExplorer`；文本 `Delete included configuration(s) first`；按钮 `确定`（系统中文按钮） |
| 行为 | 阻止破坏性删除（引用保护），操作未发生 |
| 证据 | `SMT-UI-UIV507-20260930-001` |
| 命令 ID 草案 | `DLG.WarnBlockedDelete`（通用确认/警告框机制 `DLG.Confirm`） |
| 设计对齐 | 对应新版 BR-010/FR-CAT-007（引用清单与阻止）、UI-021/024（确认与危险操作） |

---

##### UIV-506 导入/导出设置对话框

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

#### 7.11.4 运行与监视页面（UIV-301—307，登记缺口）

> 本节为**已识别但未完成字段级登记**的页面。原《附件 J》未覆盖（原 J 编号序列跳过 J.4），此处按缺口登记，不写推测内容。

| 页面 | 编号 | 缺口原因 | 当前可写内容 | 关闭条件 |
|---|---|---|---|---|
| 操作员监视画面 | UIV-301 | 需联机运行态触发 | 布局骨架（界面设计 7.11 层级）、组件（曲线/看板/控制带）规格 | 联机（D4-12）后补登记 |
| 运行控制带 | UIV-302 | 命令集与门禁语义待取证 | 命令清单（Startup/Start/Step/Hold/Continue/Stop/Shutdown）与状态表达 | 门禁矩阵签认（AQ-11）+ 联机 |
| 实时曲线与趋势 | UIV-303 | 依赖真实数据速率 | 交互规格与降采样算法（界面设计 7.12.2 ALG-UI-05） | 联机后验证帧率与丢帧 |
| 图形定义 | UIV-304 | 原版入口未定位 | 对象/属性绑定模型 | 原版走查补采 |
| 消息/时间窗口 | UIV-305 | 消息码表未全 | 六级消息与四段式文案 | 事件码表冻结 |
| 严重告警抽屉 | UIV-306 | 需真实告警触发 | 分级路由与确认规则（界面设计 7.12.2 ALG-UI-06） | 联机 |
| Failsafe 提示 | UIV-307 | 需 Failsafe 场景 | 受限命令集合表达 | 安全模型确认（AQ-11） |

> 缺口统一登记于《附件 M》；本节随联机取证逐页替换为正式登记（格式同 7.11.1—7.11.3）。

#### 7.11.5 配置与编辑器

##### UIV-403 通道属性页（控制器/通道属性对话框）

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

##### UIV-411 静态谱编辑页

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

##### UIV-412 谱条件/子节与谱级属性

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

#### 7.11.6 运行与监视

##### UIV-601 Operator Window（FCSOP）

**① 原版证据（`SMT-UI-UIV601-20261007-001`）**

| 项 | 内容 |
|---|---|
| 入口 | 菜单 `Component → Operator Window`（另有 `Edit Operator Window`） |
| 离线行为 | 可打开独立窗口 `Operator window [SmarTEST.<test>.<group>.<conditions>]`；**离线内容为空壳**（无数据区域渲染）；关闭不影响主机 |
| 待验证 | 联机后的数据绑定、刷新、命令与权限（依赖联机（TBD-009）与样本（TBD-008）） |

**② 新版设计（草案）**：占位（迁移范围待 TBD-008）。

**③ 验证规则**：联机后逐项对照 UIV-301（监视内容）。

---

#### 7.11.7 服务与工具

##### UIV-704 Security 权限管理界面

**① 原版证据（`SMT-UI-UIV704-20261007-001`）**：工具 `SmarTEST Tools\SecurityServer.exe` 启动后为「Security Server Console」（653×449 #32770）：Tab（id=1020）+ 用户/会话列表（List2 id=1001）+ 标签「Number of online users:」+ 按钮 `View Log File` / `Login...` / `Logout`（禁用）。**待验证**：用户/角色编辑入口、登录认证流程、与 `Users.ini`/`Roles.ini` 的关系（对照 DEC-006：新方案重建，不沿用）。

##### UIV-705 导出工具与插件界面

**① 原版证据（文件级）**：`SmarTEST Export Tool\` 为 **Excel 模板式**工具：`SmarTEST_Export_Tool.xltm`（527,258 B）+ `mapping.tpl`（321 B）+ `parameters.tpl`（5,587 B）+ `SQLite3VB.dll`（372,736 B）。UI 未采（需 Excel 打开 xltm）。**待验证**：模板宏与数据库的交互、导出物格式（对应 TBD-015）。

##### UIV-706 诊断包生成工具

**① 原版证据（`SMT-UI-UIV706-20261007-001`）**：工具 `SmarTEST Tools\AcsDump.exe` 启动后为「Acs Dump - Untitled」（1920×1017）：菜单栏 + `Items` 列表区（id=59422）+ `Ready` 状态栏（id=59393）。**待验证**：导入来源（诊断符号）、导出内容与格式、与日志/诊断包设计（16.3）的对应。

##### UIV-701 Data 服务界面 / UIV-703 Backup 备份工具 —— 缺口

- `DataViewer\` 目录**为空**（未找到可执行/界面）；
- Backup 未找到独立界面；仅服务 `SmarTESTBackupServer.exe`（TCP 5924，见证据包 `E-03-20261007-ports`）。

两项均登记为**界面缺口**（原版可能仅提供命令行/服务语义），待与甲方确认验收口径。

##### 附：附件 G 外发现 —— SMC Proxy Manager

工具 `SMC Proxy Manager\SmcProxyManager.exe`（控制台窗口，证据 `SMT-UI-EXTRA-SmcProxyManager-20261007-001`）**不在附件 G 的 52 项清单内**——登记为附件 G 更新候选（UIV-70x 待分配）。

---

#### 7.11.8 登记进度与下一步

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

> 说明：本稿只登记证据支持的内容；未列字段不是“不存在”，而是“待验证”。新增/变更界面条目时先更新技术方案附件 G，再回填本附件（保持编号继承，见总方案 1.7）。


### 7.12 界面实现接口与验证补充

> 本节整合原综合详细设计中的界面—模块接口矩阵、Qt 与多语言实现算法、Mock 验证和界面交付自检内容。界面类型、级联关系和逐界面登记仍以本文件第 7.1—7.11 节为准。

#### 7.12.1 界面—模块接口调用关系


> 落实甲方"界面和功能模块接口调用关系一览表"。**调用链**：界面 → `CMD.*`（契约封套）→ Host 服务方法 → 下游模块 → 返回 `EVT.*`/结果五态。**界面不得绕过此链**（`DP-07`）。命令契约的字段级定义见 IDD 分册。

| # | 界面 | 主要命令 | Host 服务方法 | 下游模块 | 返回事件（含五态） |
|---|---|---|---|---|---|
| 1 | `F-101` | `CMD.APP.*` | AppService | Platform Service | `EVT.APP.*` |
| 2 | `F-102` | `CMD.APP.* / CMD.CAT.*` | AppService | Platform Service | `EVT.APP.*` |
| 3 | `F-103` | `Q.APP.Status` | AppService | Platform Service | `EVT.APP.*` |
| 4 | `F-104` | `Q.CAT.Tree / CMD.CAT.Select` | CatalogService | Data Service（PostgreSQL / test.db） | `EVT.CAT.*` |
| 5 | `F-105` | `Q.PAGE.Availability` | AppService | Platform Service | `EVT.APP.*` |
| 6 | `P-201` | `CMD.CAT.LoadTest / Unload / Delete` | CatalogService | Data Service（PostgreSQL / test.db） | `EVT.CAT.*` |
| 7 | `P-202` | `CMD.CON.Discover / Connect` | ConnectionService | Device Gateway → RTFE | `EVT.CON.*` |
| 8 | `P-203` | `CMD.CON.SetControllers` | ConnectionService | Device Gateway → RTFE | `EVT.CON.*` |
| 9 | `P-204` | `CMD.CON.SetBoards` | ConnectionService | Device Gateway → RTFE | `EVT.CON.*` |
| 10 | `P-205` | `Q.CAL.Status` | CalibrationService | Gateway + Data Service | `EVT.CAL.*` |
| 11 | `P-206` | `CMD.SAFE.Save / Check` | SafeguardService | Data Service + Gateway | `EVT.SAFE.*` |
| 12 | `P-207` | `CMD.TUNE.Apply` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 13 | `P-208` | `CMD.SPC.SetStatic` | SpectrumService | Data Service + Gateway | `EVT.SPC.*` |
| 14 | `P-209` | `CMD.SPC.SetDynamic` | SpectrumService | Data Service + Gateway | `EVT.SPC.*` |
| 15 | `P-210` | `CMD.RUN.EnterOperatorView` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 16 | `P-301` | `Q.RUN.Snapshot` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 17 | `P-302` | `CMD.RUN.Startup/Start/Hold/Stop/Shutdown` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 18 | `P-303` | `CMD.RUN.Subscribe` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 19 | `P-304` | `CMD.RUN.SetGraphics` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 20 | `P-305` | `Q.MSG.List` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 21 | `P-306` | `CMD.MSG.Ack` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 22 | `P-307` | `Q.STATE.Failsafe` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 23 | `P-401` | `CMD.CH.SaveController` | ChannelService | Data Service + Gateway | `EVT.CH.*` |
| 24 | `P-402` | `CMD.CH.SaveBoard` | ChannelService | Data Service + Gateway | `EVT.CH.*` |
| 25 | `P-403` | `CMD.CH.Save` | ChannelService | Data Service + Gateway | `EVT.CH.*` |
| 26 | `P-404` | `CMD.CH.SaveMonitorGroup` | ChannelService | Data Service + Gateway | `EVT.CH.*` |
| 27 | `P-405` | `CMD.CH.SaveAcqGroup` | ChannelService | Data Service + Gateway | `EVT.CH.*` |
| 28 | `P-406` | `CMD.CAL.SaveForce / Readback` | CalibrationService | Gateway + Data Service | `EVT.CAL.*` |
| 29 | `P-407` | `CMD.CAL.SaveGain` | CalibrationService | Gateway + Data Service | `EVT.CAL.*` |
| 30 | `P-408` | `CMD.CAL.SavePosition` | CalibrationService | Gateway + Data Service | `EVT.CAL.*` |
| 31 | `P-409` | `CMD.CAL.SaveProtection` | CalibrationService | Gateway + Data Service | `EVT.CAL.*` |
| 32 | `P-410` | `CMD.SAFE.Save / Check` | SafeguardService | Data Service + Gateway | `EVT.SAFE.*` |
| 33 | `P-411` | `CMD.SPC.SaveStatic` | SpectrumService | Data Service + Gateway | `EVT.SPC.*` |
| 34 | `P-412` | `CMD.SPC.SaveDynamic` | SpectrumService | Data Service + Gateway | `EVT.SPC.*` |
| 35 | `P-413` | `CMD.SPC.SaveScript` | SpectrumService | Data Service + Gateway | `EVT.SPC.*` |
| 36 | `D-501` | `CMD.CAT.CreateRig` | CatalogService | Data Service（PostgreSQL / test.db） | `EVT.CAT.*` |
| 37 | `D-502` | `CMD.CAT.CreateConfig` | CatalogService | Data Service（PostgreSQL / test.db） | `EVT.CAT.*` |
| 38 | `D-503` | `CMD.CAT.CreateTest` | CatalogService | Data Service（PostgreSQL / test.db） | `EVT.CAT.*` |
| 39 | `D-504` | `CMD.CAT.CopyTest` | CatalogService | Data Service（PostgreSQL / test.db） | `EVT.CAT.*` |
| 40 | `D-505` | `CMD.CAT.Verify / Publish` | CatalogService | Data Service（PostgreSQL / test.db） | `EVT.CAT.*` |
| 41 | `D-506` | `CMD.APP.ImportSettings / ExportSettings` | CatalogService | Data Service（PostgreSQL / test.db） | `EVT.CAT.*` |
| 42 | `D-507` | `（本地确认，无命令）` | （Host 复核权限与状态） | — | `—` |
| 43 | `D-508` | `CMD.DATA.Download / PostProcess` | DataJobService | Data Service + 导出工作进程 | `EVT.DATA.*` |
| 44 | `V-601` | `CMD.RUN.*` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 45 | `V-602` | `CMD.VIEW.Synoptic` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 46 | `V-603` | `（内部消息桥）` | RunControlService | Gateway + DAQ | `EVT.RUN.*` |
| 47 | `T-701` | `Q.DATA.Status` | DataJobService | Data Service + 导出工作进程 | `EVT.DATA.*` |
| 48 | `T-702` | `Q.LOG.Diary` | DataJobService | Data Service + 导出工作进程 | `EVT.DATA.*` |
| 49 | `T-703` | `CMD.DATA.Backup / Restore` | DataJobService | Data Service + 导出工作进程 | `EVT.DATA.*` |
| 50 | `T-704` | `CMD.IAM.*` | IamFacade | Platform Service（IAM） | `EVT.IAM.*` |
| 51 | `T-705` | `CMD.DATA.Export` | DataJobService | Data Service + 导出工作进程 | `EVT.DATA.*` |
| 52 | `T-706` | `CMD.APP.DumpDiagnostics` | AppService | Platform Service | `EVT.APP.*` |

**三条硬性约束**（与上表配套）：

1. 表中"下游模块"为空者，表示该命令在 Host 内闭口（不触达设备/库）；
2. 任何界面新增写操作，必须在表中新增一行并经接口评审，**不得"先写页面后补接口"**；
3. 表中命令 ID 与 IDD 命令目录必须完全一致（构建期校验，不一致即失败）。

---


#### 7.12.2 界面实现算法


> 说明：本节给出**界面侧通用实现算法**——每个界面按所属模板套用对应算法，只填"差异参数"（字段集、命令集、文案键），不重复写算法。模板与界面的对应关系见 5.4"类型"列。技术栈：Qt 6 Widgets（主框架/表格/表单/向导）+ Qt Quick（曲线/看板）+ 自研 `LanguageService`（见 ALG-01-08）。

**ALG-UI-01｜页面模板装配（列表页 / 表单页 / 向导页 / 监视页）**

- 【功能简述】按模板骨架装配页面四区（标题区/动作区/内容区/反馈区），注入 ViewModel 与资源键前缀。
- 【输入】`template ∈ {LIST, FORM, WIZARD, MONITOR, COMPARE}`；`pageSpec{id, titleKey, cmdSet[], fieldSet[], stateSet[]}`；`context`。
- 【输出】页面实例（`QWidget`/`QQuickItem`）+ 绑定表（控件 ↔ 命令 ↔ 资源键）。
- 【前置条件】`pageSpec` 已登记（5.4）；资源键存在（构建期校验）。
- 【后置条件】页面可独立运行于 Mock 与真实链路；绑定表可用于自动化检查。
- 【算法步骤】
  1. 校验 `pageSpec` 完整（七项齐全，缺项即构建失败）。
  2. 创建模板骨架：标题区（T1 标题 + T4 副标题 + 上下文徽标）、动作区（按钮按 `cmdSet` 顺序生成）、内容区（布局管理器，无绝对坐标）、反馈区（校验条/消息条/进度条）。
  3. 按 `fieldSet` 生成字段控件：类型 → 控件映射（文本/数值/枚举/复选/地址串只读/时间）；绑定资源键与校验器（仅格式提示，业务校验在 Host）。
  4. 注入 `IXxxViewModel`（构造注入，禁止页面 `new` 服务）。
  5. 绑定命令：`CommandBinding(commandId, widget)` → ALG-01-09；初始可用性来自 Host 快照。
  6. 首屏数据异步拉取（骨架屏），完成后填表（ALG-01-05）。
  7. 注册 `retranslate()`（语言切换时重取文案，不重建控件）与 `onEnter/onLeave`（生命周期）。
- 【分支与异常】`pageSpec` 缺项 → 构建期失败（不带病上线）；资源键缺失 → 运行时显示键名 + 诊断；`ViewModel` 注入失败 → 页面显示"服务不可用"占位（不崩溃）。
- 【性能与约束】页面构造 ≤100 ms；首帧 ≤300 ms（`AC-PERF-02`）；控件数 >300 时启用延迟创建（虚拟化）。
- 【验证】`AC-UI-01—22` 通用判据；用例 `UI-TPL-01—05`（每模板一条）。
- 【状态】自主设计 · 已确认 · 冻结 · 已验证（样板 UIV-501）。

**ALG-UI-02｜字段错误定位与提示渲染**

- 【功能简述】把 Host 返回的 `field_errors[]` 精确映射到控件，聚焦首个错误字段并保留用户输入。
- 【输入】`fieldErrors[{field, code, expected, actual}]`；`fieldMap{field → widget}`。
- 【输出】控件错误态 + 汇总校验条（"共 N 项需修正"）+ 焦点。
- 【前置条件】页面已装配；`fieldMap` 完整。
- 【后置条件】输入未被清空；错误态随用户修改即时解除。
- 【算法步骤】
  1. 遍历 `fieldErrors`，按 `fieldMap` 找到控件；找不到 → 归入"页面级错误"（不丢）。
  2. 控件置 INVALID 态（ALG-01-06），附 `tr(code)` 文案与 `expected` 提示。
  3. 滚动到首个错误字段并 `setFocus()`；若在折叠页签内 → 先切页签再聚焦。
  4. 汇总条显示错误计数与"上一处/下一处"导航。
  5. 用户修改该字段 → 清除该字段错误态（重新校验由下一次提交触发）。
- 【分支与异常】错误码无资源键 → 显示码本身 + 通用文案；同一字段多错 → 显示首条 + 计数；页面级错误 → 反馈区常驻（不随滚动消失）。
- 【性能与约束】≤50 ms 完成全部定位；焦点移动不触发提交。
- 【验证】`AC-UI-10`；用例 `UI-ERR-01—06`。
- 【状态】自主设计 · 已确认 · 冻结 · 已验证（样板 §7）。

**ALG-UI-03｜导航流程链渲染（步骤可用性与原因）**

- 【功能简述】按工作流顺序链渲染 10 个导航项，表达"哪些步骤现在可用、为什么不可用"。
- 【输入】`steps[]`（顺序、依赖）；`gateSnapshot[]`（每步 allow/deny + reason）。
- 【输出】导航项状态（可用/当前/不可用+原因/已完成）+ 顺序高亮。
- 【前置条件】Host 已下发可用性快照（`EVT.GATE.Changed` 驱动刷新）。
- 【后置条件】用户可见"下一步该做什么"；不出现"看起来能点但点了报错"。
- 【算法步骤】
  1. 渲染 10 项（固定顺序：Overview → Select Test → Select RTFE → Controllers → I/O → Calibrate → Safeguarding → Tune → Spectrum → Operate）。
  2. 每项按 `gateSnapshot` 置态：allow → 正常；deny → 禁用 + 图标 + 原因（悬停气泡与点击提示）。
  3. 标记"当前步骤"（上下文高亮）与"已完成步骤"（勾选语义，非仅颜色）。
  4. 上下文变化（切测试/断开）→ 重新拉取快照并整体刷新（一次重绘）。
  5. 点击不可用项 → 显示原因 + 修复建议（不静默）。
- 【分支与异常】快照缺失 → 全部置"不可用（状态未知）"并提示重试；快照与点击时判定不一致 → 以点击时 Host 判定为准（界面不缓存为授权）。
- 【性能与约束】刷新 ≤50 ms；不得因刷新导致页面跳转或输入丢失。
- 【验证】`AC-UI-05`；用例 `UI-NAV-07—10`。
- 【状态】原版兼容（10 项实测） · 已确认（`E-01`） · 冻结 · 已验证（离线）。

**ALG-UI-04｜多步向导状态机（含草稿与取消）**

- 【功能简述】向导类界面（新建测试、复制测试、发布验证）的步进、校验、草稿与取消一致性。
- 【输入】`stepSpec[]`（每步字段与校验）、`initialData`、`draftPolicy`。
- 【输出】最终 `payload` 或取消；过程中草稿。
- 【前置条件】第一步字段已就绪（可含默认值）。
- 【后置条件】成功后进入终态页（结果摘要）；取消后无副作用。
- 【算法步骤】
  1. 初始化：`currentStep=0`，若存在草稿且上下文匹配 → 询问是否恢复。
  2. 每步"下一步"先做**本地格式校验**（非业务校验），失败停留并标错（ALG-UI-02）。
  3. 步骤切换更新步骤条（已完成/当前/未到达），"上一步"保留已填值。
  4. 到达末步 → "完成"触发 `CMD.*`（ALG-01-09）；提交期间禁用步骤条与按钮。
  5. 成功 → 终态页（对象名、后续动作入口）；失败 → 回到出错步骤并标错（不关闭向导）。
  6. 任意时刻取消/ESC → 确认（有输入才确认）→ 清理草稿（按 `draftPolicy` 保留本地草稿 24 h）。
- 【分支与异常】草稿版本不兼容 → 丢弃并提示；提交"结果未知" → 停留终态页并显示核对入口（不重放）；跨步依赖字段被外部修改 → 重新校验并提示。
- 【性能与约束】步进切换 ≤100 ms；草稿仅存本地且不含敏感信息。
- 【验证】用例 `WIZ-01—08`；样板 `NR-01—18` 覆盖 UIV-503。
- 【状态】自主设计 · 已确认（UIV-503 已采） · 冻结 · 已验证（离线）。

**ALG-UI-05｜曲线刷新与降采样渲染**

- 【功能简述】运行监视曲线在 1 kHz 采样、8 通道下保持 ≥10 Hz 刷新且不丢帧、不堆积。
- 【输入】`series[]`（通道、采样率）、`window{span, mode=paged|rolling}`、`viewportWidth`。
- 【输出】绘制帧 + 质量标识（正常/过期/降采样）。
- 【前置条件】数据源已连接（真实或 Mock）；绘图后端（Qt Quick）已就绪。
- 【后置条件】显示与数据时间对齐；暂停时不消费新帧（避免内存增长）。
- 【算法步骤】
  1. 按视口宽度确定**每像素聚合**：`pointsPerPx = samplesPerSec × span / width`；>1 时按 min/max 双点降采样（保峰谷），否则逐点。
  2. 数据到达 → 写入环形缓冲（容量 = span × rate × 1.2），**不在采集线程绘图**。
  3. 定时器（默认 100 ms）触发一帧：取环形缓冲增量 → 聚合 → 更新 `QAbstractSeries`（只替换变更段）。
  4. 滚动/缩放 → 只改变窗口参数并重建可见段（不清空历史）。
  5. 数据时效：超过阈值未见新数据 → 曲线置"过期"样式（虚线/灰化 + 图例角标），不显示假数据。
  6. 暂停跟随 → 冻结时间窗，停止消费（缓冲仍写但不累积到绘图）。
- 【分支与异常】缓冲溢出 → 丢弃最旧段并记"缺口"标记（图上显示断点）；绘图异常 → 该帧跳过并降级为文本表；时间戳乱序 → 丢弃并计数。
- 【性能与约束】≥10 Hz 刷新；单帧 ≤50 ms；内存增量 ≤100 MB/8 通道；暂停时无增长。
- 【验证】`AC-PERF-04`；用例 `MON-01—06`。
- 【状态】自主设计 · 已确认（结构） · 冻结 · 条件不足（真实速率待联机）。

**ALG-UI-06｜告警分级呈现（抽屉 / Toast / 消息窗）**

- 【功能简述】按级别选择呈现通道，保证 Failsafe、断线、状态未知、数据过期进第一视觉层级且不可被遮挡。
- 【输入】`alert{level ∈ 信息|警告|严重|Failsafe, code, textKey, objectRef, needsAck}`。
- 【输出】呈现通道 + 确认状态；确认后事实保留。
- 【前置条件】壳层告警服务可用；资源键存在。
- 【后置条件】告警入消息历史（可检索）；确认写入审计。
- 【算法步骤】
  1. 分级路由：信息 → Toast（3 s 自动消失）；警告 → 状态区 + 消息窗条目；严重 → 告警抽屉（常驻）+ 状态区计数；Failsafe → 抽屉置顶 + 顶栏红条 + 控制按钮受限表达。
  2. 同 `code + objectRef` 合并计数（防刷屏），保留首次与最近时间。
  3. 需确认者显示"确认"按钮；确认只清除"未读"，**不删除事实**。
  4. 抽屉不可被普通页面遮挡（壳层 z 序最高除模态确认框）。
  5. 告警点击 → 跳转关联对象（上下文带参）。
- 【分支与异常】Toast 过多 → 折叠为"另有 N 条"；抽屉渲染失败 → 降级为状态区文字（不丢告警）；告警服务不可用 → 本地缓冲并重试（不静默）。
- 【性能与约束】告警呈现 ≤100 ms（严重级 ≤50 ms）；抽屉列表虚拟化（>500 条）。
- 【验证】`AC-UI-22`（第一视觉层级）；用例 `ALM-01—07`。
- 【状态】自主设计 · 已确认 · 冻结 · 条件不足（Failsafe 真实触发待联机）。

**ALG-UI-07｜危险操作二次确认与执行时二次校验**

- 【功能简述】Stop/Shutdown/删除/发布等危险操作：确认框展示对象与后果，执行前由 Host 再次校验权限与状态。
- 【输入】`commandId`（危险级）、`target`、`consequenceKey`。
- 【输出】已确认/取消；执行结果。
- 【前置条件】命令元数据标记 `dangerous=true`；对象已选中。
- 【后置条件】取消 → 无副作用；确认 → 走正常命令链路并留审计。
- 【算法步骤】
  1. 点击 → 打开 `D-507` 确认框：显示对象全路径、当前状态、后果说明（`tr(consequenceKey)`）、不可撤销提示。
  2. 高风险项（Shutdown/删除测试）要求输入对象名或勾选确认（防误触）。
  3. 确认 → 发起命令；**Host 在执行时重新校验权限与状态**（界面确认不作为授权）。
  4. 结果：成功 → 关闭确认框 + 提示；失败 → 关闭确认框 + 显示原因（不重复弹确认）。
- 【分支与异常】确认框打开期间对象被删除/状态变化 → 关闭并提示"对象已变化，请重新确认"；权限在执行时失效 → `AUTH_DENIED` 并提示重新登录；ESC/点外部 → 等同取消。
- 【性能与约束】确认框 ≤100 ms 打开；不得记忆"本次不再提示"（危险操作每次确认）。
- 【验证】`AC-UI-24/35`；用例 `DGR-01—06`。
- 【状态】自主设计 · 已确认（UIV-507 已采） · 冻结 · 已验证（离线）。

**ALG-UI-08｜多语言资源键解析与伪本地化自检**

- 【功能简述】界面侧资源键解析、`retranslate()` 与"零硬编码"自检，保证新增语言不改代码。
- 【输入】`key`（`<域>.<页面>.<元素>.<用途>`）、参数 `{0},{1}`、当前语言。
- 【输出】本地化文本（含参数插值、单位格式化）；缺失时回退。
- 【前置条件】`LanguageService` 已装载（ALG-01-08）；键在构建期已登记。
- 【后置条件】不产生新的硬编码文本；切换语言后全部文案更新。
- 【算法步骤】
  1. `tr(key, args…)` → 查当前语言 → 缺失查基线语言 → 再缺失返回 `⟦key⟧` 并计数诊断。
  2. 参数插值：数值按 `UnitFormatter` 格式化（千分位、小数位、单位位置随语言）。
  3. `retranslate()`：页面遍历绑定表，按 key 重新取文本；**不重建控件、不清输入、不重置状态**。
  4. 构建期自检：扫描界面源码中的中文字面量（排除日志/注释/资源文件），非零即失败（`AC-I18N-01`）。
  5. 运行期自检（伪语言包模式）：投放 `lang/qps-ploc/`（原文加 `⟦⟧`），未标记文本即硬编码。
- 【分支与异常】键缺失 → 键名 + 诊断（不显示空白）；插值参数数量不符 → 显示原模板 + 记诊断；RTL 语言 → 同步 `LayoutDirection`，技术字段（路径/命令/IP/版本）强制 LTR。
- 【性能与约束】`tr()` ≤10 μs；整页 `retranslate()` ≤50 ms；语言包纯数据（禁脚本）。
- 【验证】`AC-I18N-01—05`；用例 `I18N-01—06`。
- 【状态】自主设计 · 已确认 · 冻结 · 条件不足（RTL 与第三方包待实测）。


#### 7.12.3 Mock 验证方法与联调门禁


> 落实甲方"用 mock 验证方法"与"界面与功能并行开发"的要求。Mock 的定位：**让界面在后端未完成时可完整验证，但绝不进入发布包**。

**① 四级 Mock（与主方案六（四）一致，此处给界面侧执行细节）**

| 层级 | 实现方式（Qt） | 覆盖什么 | 何时使用 | 退出条件 |
|---|---|---|---|---|
| M1 契约桩 | `MockContractClient` 由 IDD 契约自动生成；按 `command_id` 返回样例（成功/各类错误码） | 命令封套、五态渲染、字段错误定位 | 页面开发全程 | 真实 `ContractClient` 接入 |
| M2 数据 Mock | 固定数据集（JSON）：空集、1 条、1 万条、超长文本、特殊字符、中文/英文/日文 | 布局、截断、分页、虚拟化、字号适配 | 布局与视觉走查 | 保留为回归夹具 |
| M3 场景 Mock | 注入延迟（100 ms—30 s）、超时、断连、权限拒绝、冲突、部分成功、乱序事件 | 异常路径、"结果未知"、重连 | 异常用例 | 保留为回归场景 |
| M4 全链路 Mock | Host+Gateway+Data 全桩（进程内），界面端到端可点 | 演示、评审、验收预演 | 评审/演示 | **上线前必须切换真实链路并复测** |

**② Mock 开关与隔离（硬约束）**

1. 开关：`app.mock.enabled`（默认 `false`）+ `app.mock.scenario`（场景名）；仅在开发/演示构建变体中可见；
2. 隔离：Mock 实现位于 `tests/mock/` 或独立模块，**发布构建不链接**（CMake 条件编译 + 符号扫描验证）；
3. 可见性：Mock 模式在界面右上角显示醒目水印"演示数据（Mock）"，防止误当真实结果（避免"看起来完成"的误导）；
4. 数据隔离：Mock 不写任何真实库/文件（写操作全部走内存）。

**③ 界面侧 Mock 验证步骤（每个页面开工即执行）**

| 步骤 | 动作 | 通过标准 |
|---|---|---|
| S1 | M1 桩：点通页面全部按钮/菜单 | 每个命令都有请求发出与结果渲染，无"点了没反应" |
| S2 | M2 数据集：切换空/单条/万条/超长文本 | 布局不破、无截断歧义（省略+悬停全文）、性能达标 |
| S3 | M3 场景：逐一注入超时/断连/拒绝/冲突 | 四段式错误文案 + 未知态核对入口，无假成功 |
| S4 | 语言：切 3 种语言 + 伪语言包 | 无硬编码残留；切换不重置状态 |
| S5 | 分辨率/DPI：1280×1024@100%、1920×1080@125%、2560×1440@150% | 关键区不压缩、不裁切、可滚动 |
| S6 | 真实链路联调：摘除 Mock，接 Host | 字段/枚举/错误码与契约一致（契约测试通过） |

**④ 联调门禁（未通过不得进入测试阶段）**：Mock 开关在发布构建中不存在；M4 已摘除；S1—S6 记录归档；`AC-PERF-01—03` 在真实链路复测通过。


#### 7.12.4 界面交付自检清单


| # | 检查项 | 判据 |
|---|---|---|
| 1 | 编号/图例/上级/下级已在 5.4 登记 | 七项齐全 |
| 2 | 全部按钮/菜单绑定稳定命令 ID，且与 IDD 一致 | 构建期校验通过 |
| 3 | 全部可见文本取自资源键，零硬编码 | `AC-I18N-01` |
| 4 | 字段七态可区分（灰度/RTL 下） | `AC-UI-10` |
| 5 | 命令六态表达完整（含"结果未知"） | `AC-UI-20/21` |
| 6 | 危险操作二次确认 + 执行时二次校验 | `AC-UI-24` |
| 7 | 不可用原因是**可读文字**而非仅灰化 | 抽检 3 处 |
| 8 | 1280×1024 起可用；DPI 100/125/150 不裁切 | 5.2⑥ |
| 9 | 键鼠可达（Tab 顺序、快捷键、焦点可见） | `AC-UI-30` 系列 |
| 10 | 长任务异步且可取消，界面不冻结 | `AC-PERF-05` |
| 11 | Mock 四级已跑通并留存记录 | 5.8 S1—S5 |
| 12 | 页面无 DB/协议/平台 API 引用 | CI 禁则扫描 |

---


