# SmarTEST 上位机软件重构开发详细方案 · 分册：数据设计（DBDD）

> 来源：《开发详细方案》V0.1 第 4 章（原样迁移）。
> 用途：DBDD 分册主体（数据架构总览与设计规则 / 领域模型与旧库映射 / 存储与文件 / 版本并发 / 迁移设计）。

## 4 数据设计

> 本章 V0.1 已展开：数据架构规则（4.1）、领域模型与旧库映射（4.2）、交换包（4.6）、历史数据迁移（4.7）。中央库物理设计（4.3）、并发控制（4.4）、采样文件（4.5）、审计日志（4.8）保留框架，随库表设计与样本取证滚动细化；逐字段数据字典登记于附件 I，待取证项登记于附件 M。
> 实体依据：《三类 test.db 模板结构分析》（分析材料，2026-09-30，基于基准机安装版模板，两版本一致性已由对比报告确认）。

### 4.1 数据架构总览与设计规则

沿用技术方案表 3-9 的五层数据分类：中央业务数据（PostgreSQL）、本地工作数据（SQLite/受控文件）、试验采样数据（分段文件及索引）、资源与扩展（受控文件仓库）、备份与交换（版本化归档包）。设计规则如下：

| 编号 | 规则 | 说明 |
|---|---|---|
| DR-01 | 业务键稳定 | 所有核心对象使用稳定标识；不使用显示文本、旧库行号、宽表物理列名作为跨模块业务键 |
| DR-02 | 单位与精度随值存储 | 每个数值保存单位与量纲；显示舍入不得写回覆盖原始精度（FR-CAL-009、DATA-013/014） |
| DR-03 | 旧库只读 | 迁移在副本上执行，原件只读归档；新系统不回写旧格式（DATA-003/005） |
| DR-04 | Schema 版本化 | 中央库、交换包、导出文件均带格式版本；升级必须可回退（FR-BAK-005/006） |
| DR-05 | 事务与可恢复任务 | 保存、发布、迁移、恢复使用事务或可恢复任务，禁止部分完成被标记为成功（DATA-010） |
| DR-06 | 枚举语言无关 | 枚举、状态、权限使用稳定代码；不依赖显示语言（I18N-011、IF-005） |
| DR-07 | 不采用宽表 | 新模型不使用按硬件型号铺开的宽表；型号差异以“稳定核心 + 型号参数集 + 参数字典”表达（见 4.2.3） |
| DR-08 | 空值与默认值区分 | “未填写 / 值为 0 / 不可用 / 继承默认值”四态可区分（BR-011） |
| DR-09 | 精度与容差逐字段定义 | 每个数值字段登记：数据类型与位宽、量程、声明有效位、舍入规则、允许容差、边界行为（超量程/饱和/空值）；容差不得全库统一；来源与状态（待甲方确认/已确认）随字段登记（消费 D17 与附录 O；NEW-01） |
| DR-10 | 往返一致与不漂移 | 按“一致性判据（按对象）”（见下）逐对象比对；反复“打开-保存”不得逐次变化；显示舍入不得写回存储（D17-02/03/13、DATA-013） |
| DR-11 | 编码与排序规则固定 | **新版自有文本与明确约定 UTF-8 的接口统一 UTF-8**；外部设备报文、二进制采样、历史文件与第三方导出格式按其既定编码与结构由适配器处理，不得强制转换。字符串排序/比较不依赖平台数据库默认 collation（定义稳定排序键或显式排序规则）；标识符统一小写下划线命名（D14-12、CP-010） |
| DR-12 | 时间与时区显式化 | 持久化采用 UTC 或带时区的明确表示，同时保留时间来源与同步状态；显示按本地时区格式化；跨平台时间线可唯一还原（I18N-021、FR-LOG-007、D17-11） |
| DR-13 | 路径与文件名平台无关 | 数据与包内不保存盘符/绝对路径；路径经平台路径服务解析；大小写按敏感处理；支持非 ASCII（中文）与长路径；禁止平台保留字符；资源引用用相对路径 + 资源 ID（CP-010/012、4.6） |
| DR-14 | 文件锁与并发语义显式化 | 本地文件（采样、草稿、导出、备份）定义跨平台锁与独占策略；中央库并发由 PostgreSQL 事务保证；SQLite 采用受控 WAL/单写者约束；网络共享交替访问禁止新旧两版混写（D14-05、D15-07） |

**一致性判据（按对象，评审整改）**：

| 对象 | 判据 |
|---|---|
| 原始文件归档 | 文件哈希一致 |
| 规定字节布局的协议或算法输出 | 按规定字节或字段精确比较 |
| 标识、枚举和引用关系 | 精确一致 |
| 同类型保存与重新加载 | 明确数值或位级保持要求 |
| 标定换算和工程计算 | 按批准的逐字段容差（DR-09） |
| 跨格式导入导出 | 规范化后的业务语义一致 |

“显示舍入不覆盖原始精度、反复保存不产生数值漂移”两条原则继续保留；跨格式字节差异不得直接判为业务错误，显示值一致也不得替代数据精度验证（D17）。

### 4.2 领域对象模型与旧库映射

本节把旧结构（以三类 `test.db` 模板与 `*.adm` 为实体依据）映射为新领域模型。映射表是迁移适配器（4.7）与数据字典（附件 I）的源头。

#### 4.2.1 对象清单与标识

| 对象 | 标识与版本 | 关键内容 | 状态 |
|---|---|---|---|
| Rig / Configuration / Test | 全局唯一 ID + 修订版本 | Test 含类型、发布状态；类型创建后不可直接改型（BR-002） | 设计草案（Test 内部结构见 4.2.2） |
| TestLevel（层级） | 对象 ID + level_number | 层级名称、重复次数、块号控制 | 设计草案 |
| SpectrumCondition（条件） | 对象 ID + 编号 | setpoint1/2、波形、幅值、频率、相位、引用文件 | 设计草案 |
| InstructionBlock / InstructionStep（指令块/步） | 块 ID + 步号 | 最小指令时间、重复、特殊函数、引用条件 | 设计草案 |
| SequenceBlock / SequenceStep（序列块/步） | 块 ID + 步号 | 层级内序列，引用指令块 | 设计草案 |
| ControlGroup（控制组） | 对象 ID | 模式、最小指令时间、条件控制类型 | 设计草案 |
| ControllerChannel（控制通道） | 通道 ID + 型号 | 稳定核心 + 型号参数集（4.2.3） | 设计草案 |
| Actuator（作动器） | 对象 ID | slew rate、满量程、参考值、偏置 | 设计草案 |
| SafeguardingRule（安全规则） | 规则 ID | 对象化表达（4.2.4） | 设计草案 |
| AcquisitionGroup / Channel（采集组/通道） | 对象 ID | 设备、采样、调理元数据（4.2.2） | 设计草案 |
| Calibration（标定） | 标定记录 ID + 版本 | 点表、边界、方法、设备与回读状态 | 接口预留（命名规则待样本） |
| TestVar（测试变量） | var_number | 变量名/值 | 设计草案 |
| 脚本与资源 | 资源 ID + 版本 | ADM、RTFE 脚本、随机波形文件 | 设计草案 |
| Event / Audit（事件审计） | 事件码 + 关联 ID | 见 4.8 | 框架 |

#### 4.2.2 旧库表 → 领域对象映射

以下是首轮映射（依据模板表结构与内容，证据状态：结构“已确认”，字段语义逐项待验证）：

| 旧表 | 行×列（模板） | 新对象 | 映射要点 |
|---|---|---|---|
| `project` | 1×48 | Test 头 + 运行参数 | `run_mode` 判类型（0/1/2）；`dwell_time`、`pacing_timeout`、倍率、限制与脚本引用、谱/控制系统元数据 |
| `project.adm` | 1 字段 | Test 头（副本） | `RUN_MODE` 与 `project.run_mode` 一致；ADM 为固定宽度文本格式 |
| `project_level` | 2×10 | TestLevel[] | level_number、名称、重复、块号预设 |
| `project_cycle` / `project_misc` | 1×2 | 循环/杂项 | 通道循环数、组内通道数 |
| `project_testvar` | 100×3 | TestVar[] | 100 个预留变量位 |
| `condition1` / `condition1_index` | 2×13 | SpectrumCondition[] | 含系统保留条件 `rest_condition`（编号 `-99999999`） |
| `instruction_header` / `instruction` | 1~2×8/12 | InstructionBlock/Step[] | Static 内置 `up_range`/`down_range`；Endurance 默认 `min_instruction_time=10` |
| `sequence_header_1` / `sequence` | 1×6/9 | SequenceBlock/Step[] | 序步骤 `file_name` 引用指令块 |
| `control_group` | 1×8 | ControlGroup[] | 组元数据与运行约束 |
| `channel` | 1×2 | 通道索引 | (CHANNEL_NUMBER, CHANNEL_TYPE) 指向型号宽表 |
| `channel_<型号>`（9 张） | 0×35~280 | ControllerChannel + SafeguardingRule | 宽表列族见 4.2.3/4.2.4 |
| `actuator` | 1×14 | Actuator[] | 作动器级参数 |
| `monitor_group_admin` | 1×16 | AcquisitionGroup[] | 设备/板卡、通道数、位置、字宽、超时/默认动作 |
| `monitor` | 64×68 | AcquisitionChannel + IO Safeguarding | 采样/调理/标定元数据 + HH/H/L/LL 限值与动作（4.2.4） |
| `monitor_general_admin` | 1×14 | 采集全局设置 | 全局 pre-trigger/记录时长/存储模式与间隔 |
| `calibr_v2` / `calibr_boundry` | 0×4 / 64×3 | Calibration | 通用点表与边界表，按 `TABLE_NAME` 关联（命名规则待样本） |
| 文件：`host_script.adm`、`rtfe_script.adm`、`rwf.adm` | — | 资源元数据 | 固定宽度 ADM（REVISION=V70） |
| 文件：`rtfe_scripts/FCS_*` | — | 脚本资源 | controller/emergency/pacing 三脚本；默认动作 `goto_rest_condition;` |

#### 4.2.3 通道类型与型号宽表处理

模板确认 9 类通道（`channel_type` 编码见下表），控制器参数与安全列族按型号铺开成宽表（最大 280 列）。**新模型不复制该结构**，改为三层表达：

1. **ChannelCore（稳定核心）**：编号、类型、名称、所有者、安全级别、启用状态、模式、硬件地址/环号/槽位等跨型号公共字段；
2. **ChannelParameterSet（型号参数集）**：按参数族（执行/波形、伺服阀与回路增益、限位与保护、标定与硬件、采集）组织的类型化参数，带单位与精度；型号差异由“参数集 + 参数字典”表达；
3. **SafeguardingRule（安全规则）**：见 4.2.4。

| channel_type | 旧宽表 | 列数 | 建议语义（待确认） |
|---|---|---|---|
| 0 | `channel_SCU_98049` | 270 | SCU 98049 |
| 1 | `channel_OPEN_LOOP` | 37 | 开环控制通道 |
| 2 | `channel_PID` | 51 | PID 通道 |
| 3 | `channel_PSEUDO` | 36 | 伪通道（默认模板） |
| 4 | `channel_ACU_AUTOTUNE` | 206 | ACU 自整定 |
| 5 | `channel_ACU_0990` | 206 | ACU 0990 |
| 6 | `channel_RVC_03001` | 55 | RVC 03001 |
| 7 | `channel_SCU_04200` | 280 | SCU 04200 |
| 8 | `channel_UNKNOWN` | 35 | 未知型号占位 |

型号与真实设备清单的对应关系待 TBD-011 关闭后登记（DSGAP：TG-01）。未知型号不得套用相似型号参数（FR-HW-009）。

#### 4.2.4 Safeguarding 对象化

旧结构**没有独立的安全规则表**：控制器侧安全项以宽表列族存储（模板 SCU_04200 含 148 个安全相关列），I/O 侧以 `monitor` 限值列族存储。新模型统一为规则对象：

```text
SafeguardingRule =
  对象（控制通道 / I/O 通道 / 系统级）
  测点（ForceA / ForceB / ForceError / ForceA-B / Position / PositionError /
        Servovalve / Velocity / Power / AuxiliaryInput / Model / 内部错误类…）
  限值类型（Failsafe / Script / Alarm / Peak-Valley Over/Under）
  阈值（值 + 单位）+ Persistence + Hysteresis + 动作 + 使能标志（*ACT）
```

迁移映射规则（列族 → 规则）：命名模式 `{测点}_{限值类型}_{MAXIMUM|MINIMUM|FAILSAFE|ALARM|SCRIPT|PERSISTENCE}` 与 `*_ACT` 后缀；I/O 侧映射 `hh_/h_/l_/ll_limit_value`、`*_command`、`*_script_name`、`limit_persistence`、`limit_hysteresis`。

约束：Persistence、Hysteresis 必须保留（FR-SAFE-002）；默认值（如部分 Failsafe 默认 0）与“未配置”的区分必须保留（BR-011、FR-SAFE-005）；规则的确认、批准、应用、回退与审计按 FR-SAFE-006。规则的**判定与执行语义**仍待实机取证（DSGAP：TG-02），本设计仅冻结对象形态与迁移映射。

#### 4.2.5 测试类型与元数据

| 判别项 | 已知事实 | 状态 |
|---|---|---|
| `project.run_mode` / `project.adm RUN_MODE` | 0=Dynamic、1=Static、2=Endurance（按模板目录对应） | 较强推断，待反编译/行为复核（DSGAP：TG-03） |
| `dwell_time` | Static=5000，Dynamic/Endurance=0 | 待语义确认 |
| 层级实例 | Static：`Level_1` + `StaticTestRange`；Dynamic/Endurance：`Level_1` + `Level_0` | 已确认（模板） |
| 指令实例 | Static：`up_range`/`down_range`；Dynamic/Endurance：`Instruction_1` | 已确认（模板） |
| 系统保留条件 | `rest_condition` = `-99999999`，注释“Endpoint used by Shutdown procedure” | 已确认 |

类型创建后不可直接改型（BR-002）；如提供转换，生成新版本并输出差异报告。

#### 4.2.6 兼容常量与字符串语义

1. `-99999999`：系统保留条件编号，迁移与新建均须保留。
2. `999999.000000`：`calibr_v2` 点值默认哨兵，语义待确认（DSGAP：TG-04）。
3. 固定宽度空格填充：旧库字符串普遍右填充至固定宽度；迁移时去除填充并保留“空串 vs 未填写”的可区分语义（BR-011），不使用显示文本比较。

### 4.3 中央库数据库设计（框架）

规划规则：PostgreSQL 逻辑模型按 4.2 对象落地；业务对象表不使用宽表；型号参数集采用“参数定义 + 值”或受控 JSONB + 约束校验；枚举以稳定代码表存储；所有核心对象带 `id / schema_version / created_at / created_by / updated_at / updated_by / revision`；单位与量纲独立存储并校验；审计表独立（见 4.8）。物理表、索引与容量设计随样本数据量与部署拓扑冻结后补入附件 I。

### 4.4 版本、状态与并发控制（框架）

规划：测试数据四态（草稿 / 待验证 / 已验证 / 已发布）；测试、标定、安全规则、谱、脚本使用不可变版本，回退生成新版本（BR-012、FR-CAT-008/009）；多工作站并发使用乐观锁版本检测，禁止最后保存者无提示覆盖（BR-016、DATA-016）；本地草稿、中央数据、已发布版本、设备已应用参数四种状态分别展示（DATA-017）。

### 4.5 采样数据与文件存储（框架）

规划：采样数据以分段文件 + 索引存储（Time Session、事件片段、Single Sample），文件与索引记录来源、时间范围、通道、大小、校验值与生命周期状态（技术方案 3.3.1）；下载支持完整性清单与（条件允许时）续传，中断不得标记完整（FR-DATA-005~007）；环形覆盖与 Session 上限状态显式表达（FR-DATA-011、DATA-023）。文件格式与命名在 DAQ 详设（第 10 章）中冻结。

### 4.6 交换包设计

交换包用于 Windows 与银河麒麟之间交换测试、标定、谱、脚本、画面与资源，不依赖盘符、注册表与大小写不敏感路径（技术方案 3.3.1）。建议结构：

```text
exchange_package/
  manifest.json          包标识、格式版本、产品/构建版本、创建时间、源平台
  objects/               领域对象（按类型分目录，含对象版本与引用关系）
  resources/             脚本、组态画面、语言包、帮助等受控资源
  checksums.sha256       全文件校验
```

`manifest.json` 必备字段：`packageFormatVersion`、`productVersion`、`buildId`、`createdAt`、`sourcePlatform`、`objectCount`、`resourceCount`、`dependencies[]`、`checksums[]`、`signature`（如启用）。导入时校验格式版本与依赖兼容性；不兼容时明确拒绝并给出可读原因（QA-PORT-003）。

### 4.7 历史数据迁移设计

#### 4.7.1 原则与总流程

按技术方案 3.3.1 的“只读原件、分类型解析、业务校验、差异可见、结果可回退”原则，统一流程：

![历史数据迁移总流程（六步，含回退点）](figs/fig-4-1-migrate.png)

#### 4.7.2 迁移适配器架构

| 层 | 组件 | 职责 |
|---|---|---|
| 读取层 | MDB Reader / SQLite Reader / ADM Parser / FCSOP Parser / Synoptic Parser / Export Sample Reader | 各格式只读解析；未知字段保留或显式报告 |
| 映射层 | Legacy→Domain Mapper（按格式分模块） | 旧结构 → 4.2 领域对象；宽表列族规则引擎 |
| 校验层 | Validator | 单位/精度/引用/枚举/顺序/冲突校验；输出阻断与警告分级 |
| 报告层 | Report Generator | 对象级、字段级、业务级差异报告；未知项与不支持项清单 |
| 编排层 | Migration Orchestrator | 任务状态、事务、回退点、断点续做、审计 |

#### 4.7.3 三类 test.db 迁移规则（首轮）

1. **结构完全明确**：28 张表、9 类宽表、标定与监视表均已实体确认，可先实现字段级映射；
2. **类型判别**：`run_mode` 决定 Test 类型；类型不可静默互换（PM-03）；
3. **宽表解析**：按 4.2.3 拆为 ChannelCore + 参数集；列名 → 参数字典的映射表作为受控资产维护；
4. **安全规则展开**：按 4.2.4 的列族规则生成规则对象；`*_act` 使能语义、Persistence、Hysteresis 原样保留；
5. **I/O 拆分**：`monitor` 行拆为采集通道 + I/O 安全规则两组对象；
6. **标定**：`calibr_v2`/`calibr_boundry` 按 `TABLE_NAME` 关联；命名与点序规则待样本后补齐（DSGAP：TG-04）；
7. **保留常量**：`rest_condition(-99999999)`、哨兵值、固定宽度字符串语义按 4.2.6 处理；
8. **差异报告**：对每个迁移测试输出对象/字段/业务三级差异，无法映射项进入清单，不标成功。

#### 4.7.4 其他格式（分级）

| 格式 | 当前状态 | 处理方式 |
|---|---|---|
| `SmarTEST.mdb` | 受密码保护，Schema 未取得（TBD-006） | 接口预留；取得合法访问后按 4.7.2 架构补适配器与字段映射。**跨平台备注**：Jet/Access 为 Windows 专有格式，麒麟侧读取能力需专项预研（可选路径：跨平台读取库，或一次性迁移工具限定在 Windows 侧执行但产物平台无关）；该决策登记附件 M（对应 DEC-004 全部程序双平台要求与 D14-12 数据互换） |
| `*.adm` | 格式已确认（固定宽度、V70） | 解析器可实现；随字段语义复核补字典 |
| `*.fcsop` | 不透明 MFC 序列化，样本待取证（TBD-008） | 首期按批准样本转换；无法自动转换项进人工重建清单 |
| Synoptic（HTML） | 消息桥已知（WebView2） | 按受控画面模型转换/重建（第 7 章） |
| 导出样本（RBFR/CSV/DATS/FSTRM/RPC3 等） | 格式与插件已知 | 只读解析验证；不作为回写目标 |

#### 4.7.5 迁移验收口径

每个迁移任务保留：原件哈希、迁移报告、未知项清单、回退记录（技术方案表 6-3“数据迁移”行）；不对无样本、无格式说明的未知对象承诺自动还原（技术方案 3.3.1）。

### 4.8 审计、日志与诊断数据（框架）

规划：技术日志、试验日记、安全告警、审计记录四类分离（FR-LOG-003）；统一事件码、来源组件、对象、用户与关联标识（FR-LOG-002、FR-RUN-009）；时间跳变与同步偏差显式记录（FR-LOG-007、IF-OTH-004）；日志写入失败不得静默（REL-008）；诊断包脱敏（FR-APP-008、SEC-015）。数据保留与清理策略按批准的数据治理规则执行（DATA-020~024，待 TBD-014）。


---

