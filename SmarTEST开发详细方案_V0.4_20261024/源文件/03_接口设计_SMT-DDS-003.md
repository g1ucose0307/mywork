# SmarTEST 上位机软件重构开发详细方案 · 分册：接口设计（IDD）

> 来源：《开发详细方案》V0.1 第 3 章（原样迁移，章节编号与交叉引用保持不变）。
> 用途：IDD 分册主体（接口总则 / 服务划分 / 命令目录 / 事件模型 / 会话与幂等 / 版本策略）。

## 3 模块划分与接口设计

> 本章 V0.1 展开：接口总则（3.1）、服务划分与命名（3.2）、命令模型与首批命令目录（3.3）、事件与通知模型（3.4）、会话与幂等（3.5）、版本兼容策略（3.6）。消息清单逐条登记于附件 H；命令目录随第 5—12 章与 UI 走查结果滚动补齐。上位约束：技术方案 3.2.2、3.2.3。

### 3.1 接口设计总则

| 编号 | 规则 | 说明 |
|---|---|---|
| IR-01 | 契约优先 | 所有跨模块交互以版本化 Protobuf 契约定义；禁止以数据库表、界面文字或文件路径作为跨模块业务键 |
| IR-02 | 命令与事件分离 | 同步语义用命令/查询（带结果）；异步状态用事件（带关联标识）；两者共用标识体系 |
| IR-03 | 稳定标识 | 命令、事件、对象、状态、权限、错误码均用不随语言变化的稳定 ID（DP-01） |
| IR-04 | 单位与量纲随值传输 | 数值载荷携带单位与量纲；“未填写/0/不可用/继承默认”四态可区分（BR-011） |
| IR-05 | 版本策略 | 契约带版本号，同主版本内向后兼容扩展；破坏性变更走变更控制（3.6） |
| IR-06 | 错误模型 | 稳定错误码 + 分类（拒绝/超时/依赖不可用/内部错误/未知）+ 受影响对象 + 可操作诊断（需求分析 IF-004） |
| IR-07 | 幂等约束 | 查询幂等；改变设备状态的命令非幂等，需要幂等键与重复抑制；重连后不得自动重放（FR-CON-008） |
| IR-08 | 安全与审计 | 每条命令携带用户会话与关联标识；执行时重新鉴权（FR-RUN-003）；结果进入审计时间线（FR-RUN-009） |
| IR-09 | 可观测性 | 接口调用具有耗时、重试、超时、错误码与关联标识，可被诊断包汇总（FR-LOG-002） |
| IR-10 | 可测试性 | 契约支持契约测试、仿真器替换、样本回放（第 16 章） |

### 3.2 服务划分与消息命名

接口按模块边界分组，每个服务组对应一个 Protobuf package（`smartest.<组>.v1`），传输默认为 gRPC（ADR-002；麒麟不可用时仅替换传输适配器）。

| 服务组 | 提供方 → 消费方 | 主要服务（首批） | 对应章节 |
|---|---|---|---|
| `SVC.APP` | Host → Desktop | SessionService（登录/退出/会话）、AppInfoService（版本/平台/语言） | 7、8、12 |
| `SVC.CAT` | Host → Desktop | CatalogQuery（Rig/Config/Test 浏览）、TestManage（新建/复制/删除/归档）、TestLifecycle（验证/发布/版本） | 8、11 |
| `SVC.HW` | Host → Desktop | HardwareTreeQuery、Mapping（控制组/I-O 映射）、ChannelConfig | 8、9 |
| `SVC.CAL` | Host → Desktop | CalibrationConfig、CalibrationApply（回写/回读）、CalibrationHistory | 6、8 |
| `SVC.SAFE` | Host → Desktop | SafeguardingConfig、SafetyGateQuery（门禁状态与原因）、FailsafeQuery | 5、6、8 |
| `SVC.SPEC` | Host → Desktop | SpectrumEdit（三类谱）、SpectrumValidate、SpectrumPreview | 8、11 |
| `SVC.RUN` | Host → Desktop | CommandService（Startup/Start/Step/Hold/Continue/Stop/Shutdown）、StateQuery、GateQuery | 5、8、9 |
| `SVC.CON` | Gateway → Host | DiscoveryService、ConnectService、DeviceModelQuery（硬件树/身份/版本）、SessionState | 9 |
| `SVC.DATA` | Data Service → Host/Desktop | Repository（对象读写）、MigrationService、ExportService、IntegrityService | 11 |
| `SVC.DAQ` | DAQ → Host/Desktop | TimeSessionQuery、DownloadService、SampleIntegrity | 10 |
| `SVC.PLAT` | Platform → 全体 | IdentityService、AuditService、ConfigService、LanguagePackService、ComponentRegistry | 12 |
| `SVC.DIAG` | 全体 → Platform/Desktop | HealthService、LogQuery、DiagnosticPackage | 16 |

**命名约定**：服务 `SVC.<组>.<对象>Service`；消息 `MSG.<组>.<对象>.<Request|Response|Event>`；字段与枚举使用英文稳定名；资源键与显示文本分离（IR-03）。

**模块允许调用矩阵（评审整改）**：逐项明确调用方、提供方、读写性质、是否经 Host、鉴权与业务裁决责任。

| 调用方 → 提供方 | 允许范围 | 是否经 Host | 鉴权 / 业务裁决 |
|---|---|---|---|
| Desktop → Host | 全部业务命令、查询与状态订阅 | —（Host 本身） | Host |
| Desktop → Data Service | 仅只读查询（对象浏览、版本历史、迁移报告查看）与导出任务提交/查询 | 只读查询可直连；发布/变更类经 Host | Data Service 执行访问控制；业务裁决在 Host |
| Desktop → DAQ | 仅只读采样查询（Session 列表/数据范围）与下载任务状态查询 | 否（只读） | DAQ 执行访问控制 |
| Desktop → Platform | 登录/注销、语言包读取、诊断包生成 | 否（会话/只读类）；权限与用户变更必须经 Host | Platform |
| Desktop → Device Gateway | **禁止直连** | — | — |
| Host → Gateway / Data / DAQ / Platform | 全部允许 | — | Host |
| 服务间（Data/DAQ/Platform） | 按各自契约；不得旁路 Host 修改试验业务状态 | — | 见各模块章节 |

规则：改变试验业务状态、配置版本或设备状态的操作统一经 Host；允许直连的服务仍执行自身必要的认证、授权与数据访问检查；新增直连一律先变更本矩阵。

### 3.3 命令模型与首批命令目录

**命令封套（示意字段，正式以 Protobuf 定义为准）**：

| 字段 | 含义 |
|---|---|
| `command_id` | 稳定命令 ID（`CMD.<域>.<动作>`） |
| `correlation_id` | 全链路关联标识（命令→网关事务→设备确认→审计） |
| `user_session_id` / `user` | 发起用户与会话 |
| `test_context` | Rig/Configuration/Test 标识与版本 |
| `target` | 对象引用（控制器/通道/设备等，稳定 ID） |
| `parameters` | 类型化参数（含单位、量纲、精度） |
| `expected_state` | 预期前置状态（连接/运行/数据/安全） |
| `risk_class` | 风险等级（普通/高风险/维护例外，见第 5 章） |
| `idempotency_key` | 非幂等命令的幂等键（IR-07） |

**结果模型**：`接受/进行中/已完成/被拒绝/超时/状态未知`；完成必须以设备确认或有效状态反馈为依据（DP-08）；超时不得假定成功或失败（FR-RUN-007）。

**首批命令目录（证据驱动；来源：UI 走查菜单/对话框与需求分析）**：

| 命令 ID | 名称（资源键） | 参数 | 前置状态 | 幂等 | 风险 | 证据状态 |
|---|---|---|---|---|---|---|
| `CMD.APP.Login` / `Logout` / `ChangeUser` | 登录/注销/切换用户 | 凭据/用户 | — | 是 | 普通 | 草案（菜单实测） |
| `CMD.APP.ImportSettings` | 导入设置 | 文件/来源 | — | 是 | 普通 | 草案（菜单实测） |
| `CMD.APP.ExportSettings` | 导出设置 | 目标 | — | 是 | 普通 | 草案（菜单实测） |
| `CMD.APP.StartHost` | 启动 Host | 测试上下文 | 测试已加载 | 否 | 普通 | 草案 |
| `CMD.CAT.CreateRig` / `CreateConfiguration` / `CreateTest` | 新建对象 | 名称/归属/类型/模板 | 权限 | 否 | 普通 | 草案（对话框实测：OK 依赖名称） |
| `CMD.CAT.CopyTest` | 复制测试 | 复制选项集合 | 权限 | 否 | 普通 | 接口预留（对话框待采） |
| `CMD.CAT.LoadTest` | 加载测试 | Test 标识 | — | 是 | 普通 | 草案（实测：进度框→Selected Test→导航解锁） |
| `CMD.CAT.ActivateTest` | 激活测试 | Test | 已加载 | 否 | 高风险（影响运行上下文） | 草案 |
| `CMD.CAT.Delete` / `DeleteAll` | 删除 | 目标对象 | 权限/无引用 | 否 | 高风险 | 草案（实测引用保护："Delete included configuration(s) first"） |
| `CMD.CAT.SaveAsTemplate` | 另存为模板 | 目标模板库 | 权限 | 否 | 普通 | 草案 |
| `CMD.CON.Discover` | 发现设备 | 网卡/参数 | — | 是 | 普通 | 接口预留（触发入口待确认） |
| `CMD.CON.Connect` / `Disconnect` | 连接/断开 | 设备标识 | 已发现 | 否 | 高风险（建立控制通道） | 草案（Connect 按钮实测） |
| `CMD.RUN.Startup` / `Start` / `Step` / `Hold` / `Continue` / `Stop` / `Shutdown` | 运行控制 | 目标/范围 | 门禁矩阵 | 否 | 高风险 | 接口预留（待联机取证） |

> 说明：命令目录是**接口预留清单**，不代表行为已取证；各命令的门禁矩阵与结果契约在第 5 章与附件 C 中细化。UI 实测支持的命令进入“草案”，行为形态已冻结、参数与结果待联机复核。
>
> **目录类命令的菜单证据（2026-10-07 补挂）**：`Component` 菜单全量项见证据 `SMT-UI-UIV102-20260930-001`（Change User / Login / Logout / Operator Window / Properties / Import / Export / Load / **Activate Test** / **Start Host** / Delete / Delete All / **Save As Template** / Exit）；本文表中这些条目即依据该证据，“草案”仅表示行为形态已观察、参数与结果待联机复核。未在证据中出现入口的命令保持“接口预留”。

**命令编号唯一化（评审整改）**：`CMD.CAT.*` 表示目录/测试生命周期操作（含菜单中的 Load/Activate/Delete 等；菜单入口与页面按钮属同一操作时必须使用同一 ID）；`CMD.APP.*` 仅用于应用级操作（登录/注销/切换用户/导入导出设置/快捷方式/退出等）。界面设计第 7.11 节 与后续页面绑定、日志、用例一律引用本目录；早期草案中的 `CMD.APP.LoadTest`、`CMD.APP.ActivateTest`、`CMD.APP.Delete`、`CMD.APP.DeleteAll` 作废，别名与废弃登记见附件 M。

### 3.4 事件与通知模型

**事件封套（示意字段）**：`event_id`、`event_code`（`EVT.<域>.<序号>`）、`severity`（Info/Warning/Severe/Failsafe）、`source`（模块/设备）、`object_refs`、`values`（含单位）、`timestamp_source` + `timestamp_local`、`correlation_id`、`ack_state`。

**首批事件目录（草案）**：

| 事件码 | 含义 | 级别 | 来源 | 备注 |
|---|---|---|---|---|
| `EVT.APP.Started` / `Exited` | 应用启动/退出 | Info | Desktop/Host | 版本与构建标识随行 |
| `EVT.CAT.Loaded` / `Published` / `ValidationFailed` | 测试加载/发布/验证失败 | Info/Info/Warning | Host | 与 `CMD.CAT.*` 关联 |
| `EVT.CON.Discovered` / `Connected` / `Disconnected` / `Degraded` | 设备发现/连接/断开/降级 | Info/Warning | Gateway | 会话标识随行 |
| `EVT.CON.DeviceAlert` | 设备告警（含设备侧 GLOBAL ALERT） | 按设备级别 | Gateway | 实测样本：`GLOBAL ALERT from RTFE: <name>`（内容为磁盘/配置错误）；新版统一为事件码 + 结构化载荷 |
| `EVT.RUN.StateChanged` / `GateBlocked` / `FailsafeEntered` | 运行状态变化/门禁阻断/Failsafe | Info/Warning/Severe | Host | 进第一视觉层级（UI-022） |
| `EVT.DATA.SessionListed` / `DownloadProgress` / `DownloadCompleted` / `ExportFailed` | 数据会话与下载导出 | Info/Info/Info/Warning | DAQ/Data | 任务取消与部分结果处置（UI-042） |
| `EVT.PLAT.LanguageChanged` / `UserSessionExpired` / `ServiceUnhealthy` | 平台事件 | Info/Warning | Platform | 语言切换不重置业务状态（I18N-013） |

**投递语义**：至少一次投递 + 按 `event_id` 去重；同一对象的状态事件按序号有序；关键事件（Failsafe/断线/状态未知）走独立高优先级通道，不与趋势/下载数据共用无界队列（技术方案 3.1.2 可靠性规则）。告警确认不删除事实（FR-MON-007）。

### 3.5 会话、关联标识与幂等

| 标识 | 范围 | 生成方 | 用途 |
|---|---|---|---|
| `user_session_id` | 用户登录会话 | Platform | 鉴权、审计、超时策略 |
| `ui_session_id` | Desktop 运行实例 | Desktop | 多窗口/多工作站区分 |
| `device_session_id` | 单设备连接会话 | Gateway | 会话隔离；禁止跨会话确认/重发 |
| `command_id` | 命令定义 | 契约 | 稳定命令身份 |
| `correlation_id` | 单次命令执行 | Host | 全链路关联（命令→网关事务→设备确认→审计） |
| `task_id` | 长任务（下载/导出/迁移/备份） | Data/DAQ | 进度、取消、终态与部分结果 |

**幂等与请求标识（评审整改）**：把“命令种类、业务请求、载荷校验、跟踪、会话”分开：

| 标识 | 职责 | 生成方 | 去重作用域与保留 |
|---|---|---|---|
| `command_id` | 命令种类 | 契约 | 不参与去重 |
| `request_id` | 一次业务操作意图：同次重试复用；用户再次执行新操作必须新生成 | 调用入口（Desktop/Host 按操作性约定） | 按 `command_id + target` 去重；保留至该命令终态后 N 分钟（N 为批准参数，登记配置清单） |
| `payload_hash` | 校验同一 `request_id` 的载荷一致性 | 调用方 | 与 request_id 同时保留；同编号不同载荷 → 返回明确冲突错误，不得执行 |
| `correlation_id` | 处理、协议事务与审计串联 | Host | 随审计长期保留 |
| `device_session_id` | 设备连接会话隔离 | Gateway | 会话生命周期；禁止跨会话确认/重发 |

规则：

1. 设备终态已知（已确认/已拒绝）后，同 `request_id` 重发返回既有结果；**新的一次用户操作必须使用新 `request_id`**，不得因命令与参数相同而被抑制。
2. 设备执行结果未知（超时/确认丢失）时不得重放下发，进入“重查状态或人工确认”路径；审计保留“未知”终态。
3. 上位机去重只保证“不重复下发同一请求”，**不承诺设备端恰好执行一次**；设备幂等能力按目标兼容组合另行取证。
4. 服务重启后按持久化/审计记录恢复未终结请求的去重状态；已终结请求不再回放。

必须给出预期结果的最小场景：同次请求重试、两次同参数合法操作、同编号不同参数、设备确认丢失、服务重启、旧会话反馈迟到。断线重连后**不得自动重放**（FR-CON-008）；审计以 `correlation_id` 串联（FR-RUN-009、FR-LOG-002）。

### 3.6 接口版本兼容策略

| 版本轴 | 载体 | 规则 |
|---|---|---|
| 契约版本 | Protobuf package `…vN` 与消息字段号 | 同主版本只增不改；删除/改义走新主版本与变更控制 |
| 传输绑定 | gRPC 或替换适配器 | 契约不变；仅替换传输实现（ADR-002） |
| 设备协议适配器版本 | Gateway 内部 | 与目标兼容组合矩阵对应；未取证组合不启用 |
| 数据 Schema 版本 | 中央库/交换包（第 4 章） | 升级可回退；版本随对象与文件登记 |
| 产品版本 | 安装包/构建标识 | MAINT-005；与契约/数据版本对照表随发布维护 |

未知字段、未知消息与未知版本必须安全拒绝或忽略并记录（IF-003）；兼容性变化随发布说明登记（MAINT-024）。

---

