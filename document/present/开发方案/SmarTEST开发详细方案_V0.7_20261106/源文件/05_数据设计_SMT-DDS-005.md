# SmarTEST上位机重构 数据设计

> 文档编号 SMT-DDS-006；V0.7；2026-11-06。阶段性详细设计。本轮按甲方数据库设计意见统一数据职责、表结构和关键算法，原版事实、新系统自主设计、候选契约及待验证项分别说明。

## 4 数据设计

本册说明上位机数据管理的组成、数据所有权、关系和算法。4.1至4.8统一架构、对象、存储、版本、文件、迁移、审计及备份；4.9划分11项职责；4.10给出9类算法；4.11为与SQL一致的逐表字段字典；4.12记录验证层次、证据和未完成项。旧D1至D8已经合并，不再作为第二套设计并列。

重构范围为Windows/银河麒麟上位机及相关上位机服务，原版Linux RTFE保持。原版取证以P2-DB-001及对应证据为事实依据，甲方附件只作设计参考。本册结构和算法属于阶段性设计，缺少硬件、真实采样、MDB合法读取或目标环境时明确保留缺口，不能以SQL可创建替代完整业务闭环。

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
| DR-07 | 不采用宽表 | 新模型不使用按硬件型号铺开的宽表；型号差异以“稳定核心 + 型号参数集 + 参数字典”表达（见4.2.3） |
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


#### 4.1.1 原版事实与新系统存储边界

P2-DB-001确认原版中央目录MDB、测试定义SQLite、日记SQLite与独立二进制分段、ADM/脚本及samples目录等实体。六个测试库没有声明外键；模板与历史工程存在结构变体，不能由user_version=0或REVISION_NUMBER=1.0推导兼容性。131条已观察日记动作全部OFF，三个samples目录为空，不能作为在线回写或采样闭环证据。

![图4-1 数据层和只读迁移边界](figs/v05_data.png)

中央PostgreSQL管理目录、修订、发布、引用、任务和审计；本地SQLite管理隔离迁移暂存、草稿和检查点；受控文件仓库保存脚本、资源、原始证据和采样分段；交换和备份是版本化清单归档。Host裁决业务，Data Repository提交受控事务，UI不直接执行SQL。SQLite同逻辑表集合只支持隔离工作，中央不可用时不能本地产生中央发布、设备生效或自动重放控制的结论。

原件只读归档，新系统不回写旧格式。未知字段保留来源及原始文件哈希，不为兼容填推测默认；缺语义的导入结果只作暂存，不能混入可发布集合。恢复中央连接时以expected_revision提交并显示冲突；文件任务与中央引用必须恢复对账。

### 4.2 领域对象模型与旧库映射

本节以三类安装模板、历史工程和ADM证据描述领域对象候选映射。4.2保留原始字段及常量线索；结构化SQL草案见4.3及4.11，映射算法见4.10.4/5。概念对象比当前字段覆盖更宽，不据此宣称已实现全量迁移。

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
| Actuator（作动器） | 对象 ID | slew rate、满量程、参考值、偏置 | 概念对象，当前SQL无独立actuator表；原值受控保留，映射待完善 |
| SafeguardingRule（安全规则） | 规则 ID | 对象化表达（4.2.4） | 设计草案 |
| AcquisitionGroup / Channel（采集组/通道） | 对象 ID | 设备、采样、调理元数据（4.2.2） | 设计草案 |
| Calibration（标定） | 标定记录ID及所属修订 | 点表、边界、方法、设备与回读状态 | 接口预留（命名规则待样本） |
| TestVar（测试变量） | var_number | 变量名/值 | 设计草案 |
| 脚本与资源 | 资源ID及不可变文件哈希 | ADM、RTFE 脚本、随机波形文件 | 设计草案 |
| Event / Audit（事件审计） | 事件码 + 关联 ID | 见 4.8 | 框架 |

#### 4.2.2 旧库表 → 领域对象映射

以下为安装模板范围的首轮映射；结构事实以P2-DB-001为准，字段语义逐项待验证，历史工程必须按实际Schema profile处理：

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

当前九类编码只覆盖模板，历史工程另见channel_TCU等变体。型号与真实设备清单的对应关系待TBD-011关闭后登记（DSGAP：TG-01）。未知型号不得套用相似型号参数（FR-HW-009）。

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

约束：Persistence、Hysteresis 必须保留（FR-SAFE-002）；默认值（如部分 Failsafe 默认 0）与“未配置”的区分必须保留（BR-011、FR-SAFE-005）；规则的确认、批准、应用、回退与审计按 FR-SAFE-006。规则的**判定与执行语义**仍待实机取证（DSGAP：TG-02），本轮只给候选对象与映射草案，不冻结执行语义；当前safeguarding_rule缺少使能、动作、持续时间、滞回和IO引用，完整原列族须随受控资源保留，待4.12条件满足后设计扩展。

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
3. 固定宽度空格填充：旧库字符串普遍右填充至固定宽度；只在字段profile明确为固定宽度填充时去除填充，保留原始字节及“空串、NULL、0、有效空格”的区别（BR-011）；不能全局trim或使用显示文本比较。

### 4.3 中央库结构与字段约束

#### 4.3.1 表组和数据所有权

001草案含33张表、179个字段；002增加device_observation.capture_ref后为33张表、180个字段。本轮003新增test_publication的7个字段，合计34张表、187个字段。计数包含schema_migration，按执行001至003后的实际结构统计，不代表设备业务字段已经覆盖。PostgreSQL是中央业务权威库，SQLite只承担隔离暂存、本地草稿、下载索引和检查点，不开放跨机器共享写入。

| 表组 | 完整表清单 | 所有权与边界 |
|---|---|---|
| 目录和发布 5表 | rig、configuration、test_definition、test_revision、test_publication | Host裁决业务，Data事务提交；本地数据不能生成中央发布成功结论 |
| 控制及配置 14表 | control_group、channel、test_level、spectrum_condition、instruction_block、instruction_step、sequence_block、sequence_step、safeguarding_rule、acquisition_group、acquisition_channel、calibration_record、calibration_point、test_variable | 归属测试修订；封存后仅可读，修改创建新修订 |
| 参数字典 2表 | parameter_definition、channel_parameter | 受控字典维护者管理定义；Host校验型号、单位、值类型和来源 |
| 文件与采样 4表 | resource_blob、revision_resource、sample_session、sample_segment | 文件由仓库/DAQ管理，Data保存引用；完整性依赖受控清单和格式适配器 |
| 任务和请求 3表 | background_task、task_item、command_request | 单一执行者领取任务；请求持久化先于外部副作用 |
| 追溯和事件 5表 | migration_source、migration_object_map、device_observation、diary_event、audit_event | 迁移器、Gateway、Host分别提供来源；Data保持引用和审计 |
| Schema 1表 | schema_migration | 仅维护运行器写入，普通业务无DDL权限 |

表组为数据管理职责划分，不增加界面对应关系。各职责的输入、输出、读写责任与事务边界见4.9，逐字段物理约束见4.11。

#### 4.3.2 实体关系与稳定标识

Rig一对多Configuration，Configuration一对多TestDefinition，TestDefinition一对多TestRevision。修订拥有通道、谱、指令、序列、采集、标定、变量和资源引用；test_publication引用封存修订、发布清单文件及请求记录。sample_session关联修订，sample_segment通过resource_id引用文件元数据。任务、来源映射、原始设备观察使用独立标识，不把旧库行号、显示名或Session_1当作全局键。

![图4-2 新系统核心实体关系](figs/v05_er.png)

图4-2为核心关系示意；完整34表外键关系由本轮SQL草案生成，维护源为figs/v05_full_er.mmd。图中的“关系”只证明声明外键，不代表同修订、不可变、单位兼容等业务规则已由数据库实现。

稳定ID由应用生成并验证UUID；PostgreSQL用uuid，SQLite用TEXT并由导入器检查格式。顺序用ordinal、level_number、block_number、step_number等显式字段，不依赖查询默认顺序。名称尚不新增未经确认的唯一约束；DDR-002、ADR-015的新版名称收紧仍待批准，不能据此清洗旧记录。

业务版本revision_no、并发版本row_version、schema_migration.version、adapter_version、来源software_version和Schema指纹互不替代。当前只有rig、configuration、test_definition、background_task带row_version；不能声称所有核心对象均具备统一审计列或schema_version列。

#### 4.3.3 类型精度与引用检查

| 逻辑类型 | PostgreSQL与SQLite | 校验责任 |
|---|---|---|
| 标识 | uuid / TEXT | 应用校验UUID，旧键另存migration_object_map |
| 修订和顺序 | bigint / INTEGER | 使用整数；业务上下界逐字段批准 |
| 工程量 | double precision / REAL | 禁止非有限值；存原精度；位宽、有效位与容差需逐字段确认 |
| 时间 | timestamptz / TEXT | 上位机UTC；SQLite写RFC3339 UTC；设备原始时间单独保留 |
| 布尔 | boolean / INTEGER | SQLite值仅0、1或NULL；0不能当作未填写 |
| 状态及文本 | text / TEXT | 稳定代码不翻译；自有文本UTF-8，外部格式按已知编码读取 |

channel_parameter使用explicit、unset、not_available、inherited四态。explicit恰有一种number_value、text_value、bool_value非NULL；其他状态三列全NULL。SQL只检查形态，Host另查parameter_definition.value_kind、单位、型号适用范围、有限数值、量程和继承闭环。字典目前没有型号适用集、默认值、逐字段容差或版本字段，必须由发布清单中的受控字典快照提供；快照缺失不能发布。

外键默认阻止被引用对象删除，不以级联删除代替业务决策。Host在同一事务检查：channel与control_group同revision_id；instruction_step条件与所属块同修订；sequence_step引用指令块与所属level同修订；采集、标定和安全规则所引通道同修订。SQL外键只保证对象存在，服务规则及巡检尚待实现。

test_variable.value_text目前只表达修订内保存文本，不能同时表达设备当前值、上次运行保存值、新鲜度和回写时序。原厂手册有双向变量说明，但2022版设备同步未验证。运行观察先保留device_observation和原始载荷，未建立可靠映射前不覆盖封存定义，后续运行态模型列入4.12。

### 4.4 修订生命周期与并发控制

#### 4.4.1 保存封存发布与设备生效

附件的“草稿、待验证、已验证、已发布”反映业务步骤，不能直接写入现有design_status。持久化修订状态统一为draft、sealed；验证是对确定内容哈希生成的报告，发布另存test_publication。sealed只说明新系统封存设计内容，不能推导已发布或已设备生效。

| 层次 | 数据落点 | 迁移和限制 |
|---|---|---|
| 本地保存 | SQLite草稿和检查点 | 未中央确认，不形成发布记录；恢复联网按期望版本提交 |
| 中央草稿 | test_revision.design_status=draft | 可编辑；每次修改增加所属test_definition.row_version，旧验证报告失效 |
| 验证与封存 | sealed及content_sha256；校验报告和字典快照放受控清单 | 验证失败保持draft；封存事务重新检查版本和引用 |
| 发布 | test_publication追加记录 | 仅引用sealed；清单哈希、修订哈希、操作者和请求可追溯；不覆盖旧记录 |
| 设备应用 | command_request与device_observation及原始回读证据 | completed只表示对应命令流程完成；必须按明确协议核对会话、目标、内容与回读，未闭合保持unknown |

回退创建更高revision_no的新草稿，复制目标历史内容并重新验证、封存、发布，不将旧发布记录改写为当前设备状态。测试类型run_mode创建后不得静默变更；类型转换只能形成独立测试和差异报告。

#### 4.4.2 聚合写入和乐观锁

目录单行更新使用所属表的row_version。修订及成员没有row_version，因此所有修订成员写入、复制、封存和发布统一先比较并更新所属test_definition.row_version；它是整个Test聚合的并发门闩。成员表不能绕过该入口。不同修订的并发编辑也可能冲突，接受这一保守粒度，性能优化需另行评审。

同一事务顺序为：验证身份权限 → 条件更新聚合版本 → 读取并检查draft/引用/参数 → 修改成员或提交封存 → 追加audit_event → 提交。任一步失败回滚，包括版本增量。影响0行时区分对象不存在、权限拒绝与版本冲突；返回最新版本和差异，不拿新版本号直接重试旧内容。确认合并后作为新的业务意图重新校验提交。

#### 4.4.3 不可变发布记录

封存清单按固定表顺序、稳定ID和业务序号排序，使用有版本的规范化规则保留类型、四态、原始精度、单位、引用和资源哈希。清单固定参数字典快照、映射/校验规则版本，避免发布后字典更新改变旧内容解释。content_sha256为该规范化内容的SHA-256；发布清单文件本身另以resource_blob.sha256校验，两种哈希含义不得混用。

test_publication的id、revision_id、content_sha256、manifest_resource_id、request_id、published_by、published_at在中央事务中一起追加。revision_id和request_id各自唯一；同一修订再次请求发布时返回已有记录，不重复追加。Host须核对请求为发布操作、target_id为修订ID、payload_sha256为确定的发布意图哈希，清单资源已对账且引用sealed修订。发布记录、封存成员和被发布引用的资源禁止业务更新或删除。

003只提供表、外键、唯一性及哈希长度约束；尚无触发器或服务代码，不能把这些DDL视为已实现不可变。正式实现需采用专用Repository及最小数据库权限，并验证绕过入口的拒绝行为。数据库事务不等待网络回读，设备阶段另行执行且结果未知时禁止自动重放。

### 4.5 文件任务与采样完整性

#### 4.5.1 文件和数据库的一致提交

普通SQL事务不能同时原子提交文件和数据库。新系统采用任务意图、文件提交、引用登记和恢复对账四步。创建background_task及task_item时使用稳定task_id、ordinal、relative_path，预期哈希已知时写expected_sha256；未知时只能接收暂存，不能报告校验完成。

| 步骤 | 提交边界 | 失败与恢复 |
|---|---|---|
| 建立意图 | 事务写任务queued和单项清单 | 请求唯一性避免重复任务；未提交不得开始文件副作用 |
| 写入及校验 | 单执行者领取running；目标卷临时区写入、flush并按平台能力同步，核对长度及哈希 | 磁盘满、拒绝访问、进程退出记录失败或unknown；保留可核验暂存 |
| 文件落位 | 同文件系统重命名至受控最终路径；已有目标只在哈希/长度相同后复用 | 不覆盖不同内容；跨卷先复制到目标卷临时区；不承诺掉电持久性已验证 |
| 引用登记 | 事务写resource_blob、业务引用、task_item状态及完成审计 | 文件已存在但事务未提交时保留意图，恢复器重新核验后补登记或隔离 |

resource_blob保存relative_path、sha256、byte_length、media_type；revision_resource只关联已对账资源。恢复器校验路径在仓库内、禁止路径穿越及符号链接逃逸。目录条目和受控文件引用在登记阶段一起提交，读取端只消费已登记对象。不能因文件重命名成功就宣布整个任务成功。

取消仅处理未提交项；已形成引用的内容不能直接删除。清理器先查引用和未完成任务，再依批准保留策略隔离/回收。失败后不使用“删除整个工程目录”的泛化补偿。

#### 4.5.2 采样数据和校验清单

采样由分段文件承载，sample_session保存revision_id、device_session_id、format_code和completeness；sample_segment通过resource_id关联文件的长度/哈希。该结构没有时间范围、通道清单、期望段集合和覆盖标记列，不能声称这些信息已在索引中完备保存。本轮新系统设计将这些校验输入放入版本化受控清单文件，与分段作为同一任务管理；清单定位以task_item.relative_path登记，期望哈希以expected_sha256登记。

采样校验清单候选契约smt.sample-manifest/1包含：sessionId、revisionId、deviceSessionId、formatCode、formatProfileVersion、expectedSegments、channelSet、timeBasis、expectedCoverage、segments及closed。每段声明segmentNo、resourceId、byteLength、sha256及由格式适配器提取的时间/通道摘要。这是新系统文件契约，设备原生字段、分段起始号和时间单位不由本设计推测。没有可信来源给出closed及期望覆盖时，不能据“当前收到的段号连续”判完整。

原厂Time Session、事件片段、Single Sample等模式分别由批准的formatProfile解释；事件片段可能允许时间间断，不能全局强制相邻连续。环形覆盖必须有明确来源信息，未取得时保持缺口。本轮没有黄金采样文件，候选清单尚未做适配器或DAQ契约测试，不构成正式格式冻结。

#### 4.5.3 完整性状态与任务状态

sample_session.completeness仅unknown、partial、verified；不能增加附件中未入库的“完整”“已下载”代码。格式未知、清单不可信、会话/覆盖范围不明时为unknown；明确知道缺段、哈希错误或截断时为partial并保留差异；只有可信闭合清单、格式解析、文件哈希、覆盖和通道等全部通过才为verified。若同时存在未知条件和已知缺失，状态保持partial，报告同时列出未知项；verified不代表设备生成的数据在物理上准确。

background_task.state=succeeded只表示任务所声明范围完成。例如“归档未知文件”可成功但采样仍unknown；“验证完整采样”则必须以verified为成功条件。下载不支持续传时从受控临时区重新下载，不假造字节偏移协议。日记二进制分段另存，不混入采样完整性。

### 4.6 交换包与跨平台导入

交换包为对象和受控资源的版本化传递载体，不搬迁本机安装密钥或安装使用资格。沿用manifest.json、objects/、resources/、checksums.sha256结构；自有对象以UTF-8表示，包内路径采用受控相对路径，标识与枚举语言无关。

manifest.json必备packageFormatVersion、productVersion、buildId、createdAt、sourcePlatform、objectCount、resourceCount、dependencies、checksums；启用签名时另含signature及其验证规则。Schema、映射器、规范化器及字典快照版本作为dependencies明确登记。签名机制尚未批准时不能把哈希校验说成来源认证。

导入顺序：限制包体和展开规模 → 检查路径穿越、重名和大小写冲突 → 核对格式/依赖/哈希 → SQLite隔离解析及业务校验 → 输出对象/字段/业务差异 → 审核后在中央事务导入新草稿、ID映射和审计。任一阻断项不进入中央可发布集合。导入包中的发布或设备状态只作历史来源，不自动授予本地发布资格或恢复设备动作。

导出固定修订内容、字典快照和资源清单，文件落位按4.5任务协议。重复导入以background_task.request_id和migration_object_map追溯；用户明确执行第二次导入是新请求，应展示复用/新建/冲突策略。不得用显示名称或跨平台绝对路径去重。名称策略、容量和麒麟运行测试仍待批准/执行。

### 4.7 历史数据迁移与差异报告

#### 4.7.1 证据适用范围和适配流程

P2-DB-001及E03/E04/E06确认：三个安装模板均28张用户表、1419个声明字段，DDL结构相同而默认内容不同；三个历史工程字段数为1449、1400、1398，且存在TCU/RVC差异。P1早期“模板Schema Hash不同”的表述不能作为当前结构差异结论，必须区分文件哈希、DDL文本和结构化比较。工程最后写入版本不能从日记旧版文字推断。

![图4-3 历史数据迁移流程](figs/fig-4-1-migrate.png)

图4-3沿用既有迁移流程示意。其中“位级”仅适用于规定字节布局的对象或原件归档，不作为全部业务值的统一验收条件；工程计算按批准逐字段容差，跨格式按规范化语义，具体判据仍以4.1及4.10.7为准。

迁移分读取、映射、校验、报告、编排五层。读取器只访问受控副本，按实际DDL和table_info生成Schema指纹；映射器按指纹选择明确profile；Validator检查类型、单位、精度、引用、顺序和未知项；报告器输出三级差异；编排器管理事务、检查点和回退。不得仅按扩展名、表数或user_version选择适配器。

#### 4.7.2 旧库和资源处理规则

| 来源 | 处理与落点 | 尚未闭合 |
|---|---|---|
| 三类test.db及历史工程 | migration_source记录哈希、版本和指纹；旧表/行/字段映射存migration_object_map；隔离SQLite先行 | 结构已取证不代表逐字段语义已解释；未知字段归档且阻断对应配置发布 |
| 型号宽表 | 受控精确列映射至channel和channel_parameter；原列名、存储类和值保留差异证据 | 不套相似型号，不一律trim或根据列名自动生成批准字典 |
| 控制/IO安全列族 | 候选展开到safeguarding_rule；完整原始列族资源随修订保留 | 当前表缺使能、持续时间、滞回、动作和IO对象引用；缺语义不得批准安全配置 |
| 标定点表/边界 | calibration_record和calibration_point保存明确部分；哨兵和未知顺序原样归档 | TABLE_NAME关联、点序、999999哨兵、量纲和容差需代表样本 |
| 中央MDB | 仅预留合法只读适配器及明确失败报告；必要时Windows工具输出平台无关中间包 | 密码/Schema未取得，不提供猜测表名、关系或DAO跨平台承诺 |
| ADM/FCSOP/画面 | 已知固定宽度ADM按字段规则解析；FCSOP不透明内容保留；画面引用按资源归档 | ADM标识/格式已见不等于全部语义已解；FCSOP无法转换项进入人工重建清单 |
| 日记/采样/导出 | 日记SQLite与原始分段分别归档；导出样本由批准格式只读解析 | 日记1880字节只为当前样本规律；samples为空，不冻结真实采样及导出格式 |

旧Owner/Security Level、Users.ini/Roles.ini只作历史识别来源，不恢复为新系统权限来源。源版本未知时显式记录unknown并列出证据，不能填当前安装版本冒充来源版本。多库业务一致快照必须有停机或原版一致备份证据，单库快照不证明MDB、SQLite和资源的同一业务时刻。

#### 4.7.3 可恢复迁移和验收

迁移任务绑定不可变输入清单、profile和字典快照。每个对象成功后在同一暂存事务写目标草稿、migration_object_map和task_item检查点；恢复时重新核对原件哈希、Schema指纹、适配器/规则版本及目标对象存在性，匹配才跳过已完成项。规则变更或输入变化创建新任务，不能沿用旧检查点。

审核报告后在中央聚合事务导入新ID、修订、映射和审计；大对象批处理只登记为暂存，最后完成引用校验才提交可见目录，分批提交不得冒充全工程原子事务。中央提交后禁止靠删除源文件或所有新ID泛化回退，恢复必须检查后续引用并执行批准的补偿。

验收保留原件哈希、输入/profile清单、三级差异、未映射项、目标映射、检查点及回退记录。可以“原件归档完成”，但存在未知业务含义时不能声明“可发布迁移成功”。9类算法及故障场景见4.10；缺口条件见4.12。

### 4.8 审计日志备份与Schema升级

#### 4.8.1 事件生产者与记录责任

| 数据类别 | 生产者与落点 | 处理边界 |
|---|---|---|
| 安全审计 | Host授权及业务入口；audit_event | actor_id、action_code、object_ref、result_code、correlation_id、occurred_at；业务变更与成功审计同事务 |
| 试验日记 | Host运行事件/历史适配器；diary_event及原始分段 | event_code、source、raw_message、received_at、source_time、sync_state和correlation_id；历史OFF记录不代表在线覆盖 |
| 设备原始告警 | Gateway原始接收；device_observation加capture_ref指向受控载荷 | 保留device_session_id、endpoint_ref、adapter_version、raw_sha256和decode_state；unknown/incomplete不能变成已解释事实 |
| 技术日志与诊断 | 各服务受控日志文件和诊断包 | 接收失败、任务错误、时钟异常和崩溃信息；没有专用技术日志数据库表，不冒充audit_event |

统一关联只在确有映射时使用correlation_id，不能凭时间邻近猜测设备事件对应请求。设备原始告警解释后可投影到diary_event，原始载荷与解释版本仍可追溯。diary_event.id只是上位机事件ID，当前没有设备事件唯一键/序号列；去重、缺失与顺序不能仅靠该ID完成，需原始协议证据和后续模型。

成功审计写入失败时回滚对应业务变更；拒绝或失败审计在主事务回滚后独立追加，避免随回滚消失。数据库不可用时记录受控本地待对账日志并暴露故障，不伪装审计成功，也不自动重放设备指令。脱敏诊断包不得包含密码、RTFE Key、本机安装密钥或使用资格凭据。保留、清理、容量阈值待TBD-014批准，不设置臆造年限。

#### 4.8.2 业务备份与恢复边界

备份清单包含中央一致数据库备份、对应受控资源及哈希、本机未提交任务清单、产品/Schema版本、适配器及字典快照。维护窗口暂停新业务提交并等待正在提交的任务结束，记录一致性点后建立数据库备份和不可变资源清单；未完成文件任务必须明确列入未完成区，不能拼成成功备份。若允许在线备份，需另证一致性协议，本轮不宣称已实现。

不把取证副本当作原版Backup Server的自动备份。恢复先在隔离库/目录核对版本、哈希、外键、同修订关系、清单和任务，再经受控维护窗口切换；失败保留旧实例。恢复后设备关联保持unknown，重新核对现场会话和回读，不能自动执行备份中的命令。业务备份不迁移01总方案5.9、02分册2.7中的本机安装密钥、安装凭据或安装使用资格；恢复业务数据不能使另一台PC自动获得使用资格。

#### 4.8.3 Schema升级与回退

执行顺序为001建表、002增加capture_ref、003增加test_publication；均只用于新系统隔离库。运行器持有维护独占锁，检查当前已执行版本、每个脚本真实SHA-256和相容应用版本，发现同版本不同哈希拒绝。schema_migration.version、script_sha256、applied_at在各次DDL事务内一起登记，不能在COMMIT后另写版本而留下断点。

脚本中的SET_BY_MIGRATION_RUNNER是占位，正式运行器必须计算原脚本字节的哈希并将值作为执行参数注入；验证记录同时保留原字节哈希，不能误把替换后SQL的哈希再递归填回。失败显式ROLLBACK，数据库不得报告新版本。001不重复执行，不用IF NOT EXISTS掩盖结构漂移。

默认回退到匹配版本的数据库、资源和应用备份。002新增列全NULL只是允许评审无损回退的必要条件，仍须检查版本依赖；003出现发布记录或其后续引用时禁止自动删表回退。没有配套已验证反向脚本时不执行DROP，保留恢复实例并记录未完成。

### 4.9 数据管理的十一项职责

#### 4.9.1 目录与配置管理

输入为身份、父对象ID、名称、测试类型、expected_revision及request_id；输出为稳定ID、目录快照、版本和冲突差异。Host负责权限与类型不变规则，Data独占写rig、configuration、test_definition。新增目录与审计同事务，涉及文件时先走4.5任务再登记引用。删除区分解除目录登记、归档与物理回收，检查修订/发布/采样引用，禁止把默认RESTRICT改成级联清库。依赖4.9.2、4.9.9、4.9.10，验证重名策略、引用拒绝、失败回滚和重启重载。

#### 4.9.2 版本与并发管理

输入为修订成员快照、期望test_definition.row_version和校验报告；输出为draft/sealed、content_sha256及独立发布记录。所有成员写入先更新Test聚合版本，禁止未持门闩写子表；封存和发布使用4.10.1。发布依赖已对账清单资源、请求去重及审计，不依赖设备连接。失联只影响设备应用状态，不撤销已经提交的中央发布记录；验证并发编辑/封存、同修订重复发布和封存后修改拒绝。

#### 4.9.3 通道参数与字典管理

输入为明确型号、受控字典快照、原始参数值和证据；输出为parameter_definition、channel_parameter及校验差异。字典维护者审批定义，Host校验值，Data事务保存。四态值、单位、量纲、量程、有限值、精度和继承来源按4.10.2，宽表迁移按4.10.4；未知型号/单位/默认来源进入阻断清单。当前SQL字典版本及适用集不足，由受控发布清单固定快照，不擅自插入推测默认。

#### 4.9.4 安全规则管理

输入为已知列族、通道/IO定位、阈值和语义证据；输出为候选safeguarding_rule、原始完整列族资源及阻断报告。Host负责业务批准门禁，Data只存已明确的结构。按4.10.5展开；当前表仅有阈值、单位、控制通道引用与证据，不足以表达动作、使能、持续时间、滞回和IO对象。缺这些信息的候选不得发布或下发。运行判定及RTFE执行语义待实机证据，本轮不重写下位机安全算法。

#### 4.9.5 控制结构与标定变量管理

输入为层级、条件、指令、序列、采集、标定点和变量定义；输出为同修订的有序关系及引用报告。Host按父聚合版本统一编辑，Data在同事务保存成员、校验引用和审计。检查块/步唯一序号、跨修订引用、系统保留条件-99999999和资源存在性，不用数据库行顺序运行。标定哨兵、精度和变量运行回写仍待证据；错误保留草稿，不能自动补0凑成可执行配置。

#### 4.9.6 采样文件与索引管理

输入为DAQ/下载器的设备会话、原始段、可信关闭清单及格式profile；输出为受控文件、resource_blob、sample_session、sample_segment和完整性报告。DAQ拥有字节接收，Data拥有元数据提交；按4.5/4.10.9执行。格式未知或未闭合范围不得置verified，下载中断保持暂存和任务检查点；采样不占用目录保存事务等待网络。验证缺段、哈希错、截断、环形覆盖、通道不一致及未知格式。

#### 4.9.7 交换包管理

输入为受控对象/资源清单或外来包，输出为版本化交换包、隔离导入草稿和差异报告。导出器只读确定修订，导入器只写暂存；Host批准后Data提交中央目录。包内路径、依赖和哈希校验先于业务提交，按4.6和4.10.7执行。包损坏、名称/大小写冲突或不支持版本时拒绝并保留原因；禁止把历史发布与安装资格导入为当前许可。

#### 4.9.8 历史迁移管理

输入为只读原件、版本/Schema指纹、受控映射profile和批准策略；输出为migration_source、migration_object_map、目标草稿及三级差异。读取器不回写旧库，映射器按4.10.4/5处理，编排器按4.10.6提交。输入变更、未知字段或未闭合安全语义不能跳过后标业务成功；缺MDB合法读取或真实采样时保留入口、失败报告和关闭条件。

#### 4.9.9 任务恢复与请求管理

输入为request_id、确定的命令目标/载荷及任务清单；输出为command_request状态、background_task、task_item和对账结果。Data先持久化请求，执行者再产生副作用；唯一键裁决并发重复，详见4.10.3/6。单机只允许一个任务执行者，中央按row_version领取任务；尚无租约/心跳字段，不能声称已实现多节点故障接管。文件任务核验后可续做，设备命令unknown时只查询和对账，不自动重发。

#### 4.9.10 审计日志与诊断管理

输入为Host业务裁决、Gateway原始观察及各服务故障，输出为audit_event、diary_event、device_observation和脱敏日志/诊断包。生产者对来源真实性负责，Data对持久化结果负责；成功审计与业务同事务，失败审计独立记录。时间来源、同步状态和关联必须显式，未知事件不猜码。引用4.8.1，验证审计失败回滚、原始载荷哈希、无法解码和敏感字段排除。

#### 4.9.11 备份恢复与Schema管理

输入为维护窗口、一致性点、资源清单和批准脚本/应用版本；输出为可核验备份集、隔离恢复报告和schema_migration记录。维护服务拥有备份编排，运行器独占DDL，Data在业务停写边界配合。按4.8.2/3及4.10.8执行；失败保留旧实例，禁止清库自愈或自动恢复设备操作。本机安装凭据和密钥不属于可跨PC迁移的业务备份。双平台恢复和长稳需专门验证。

### 4.10 九类关键算法

以下是新系统算法设计，伪代码使用本册真实字段名。辅助函数表示待实现的服务职责，不表示已有运行代码；未在SQL声明的规则一律由Host/Repository校验并列入验证计划。

#### 4.10.1 聚合乐观锁封存与发布

前置：已认证操作者、test_id、revision_id和expected_revision；发布还需已对账的manifest_resource_id及request_id。读取快照时返回test_definition.row_version，任何成员变更都按同一聚合门闩递增。

```text
BEGIN
check_permission(actor, test_id)
UPDATE test_definition SET row_version=row_version+1
 WHERE id=:test_id AND row_version=:expected_revision
if affected_rows != 1: ROLLBACK; return conflict_or_missing
r = load test_revision WHERE id=:revision_id AND test_id=:test_id
if edit_or_seal and r.design_status != 'draft': ROLLBACK; reject
validate_same_revision_references_and_parameters()
if edit: write_members(); invalidate_old_validation_report()
if seal: r.content_sha256=hash_canonical_snapshot(); r.design_status='sealed'
if publish:
  require r.design_status='sealed' and manifest_matches(r.content_sha256)
  require request_matches(command_code,target_id,payload_sha256)
  append test_publication; set command_request.result_state='completed'
append audit_event; COMMIT
```

封存前的长校验可在事务外做，但事务内必须以相同期望版本重新取得成员和字典快照并确认哈希；资源内容一经引用不可原位替换。发布冲突由request_id/revision_id唯一键裁决，回滚后读取已有记录核对相同意图再返回，不重复设备动作。验证场景：两编辑者同版本仅一人提交；修改与封存竞争；封存后编辑拒绝；重复发布只保留一条；审计失败全部回滚。尚未执行服务并发测试。

#### 4.10.2 四态参数与继承校验

前置：channel、parameter_definition和已固定的字典快照均已加载，来源值未被显示舍入。字典snapshot提供型号适用集、逐字段范围/容差及默认来源，不虚构SQL默认列。

```text
require value_state in {explicit,unset,not_available,inherited}
n = non_null_count(number_value,text_value,bool_value)
if value_state='explicit': require n=1 and column_matches(value_kind)
else: require n=0
if explicit and value_kind='number': require finite(number_value)
if inherited:
  require source_ref is not null
  resolve approved_source_ref using visited_set
  reject cycle,missing_source,type_or_unit_mismatch
check model_compatibility,unit_code,range,requiredness
return accepted_or_blocking_report
```

source_ref为受控不透明来源引用，解析规则由版本化快照定义；不能笼统解释成参数定义表的外键，因为该表没有默认值。继承解析不把结果覆盖原三列；封存清单固定源引用、解析版本及有效值快照。unset或not_available能否通过由该型号参数的必需性决定；未知必需性阻断发布。验证0/false/空串为explicit，双值拒绝、值类型不符、非有限数、单位不明、循环/断裂继承及快照变化。

#### 4.10.3 请求去重与未知结果恢复

前置：请求确定command_code、target_id、payload_sha256、correlation_id；设备命令带已知device_session_id。同一业务意图重试沿用request_id，新意图生成新ID。

```text
try INSERT command_request(result_state='accepted',...)
catch duplicate_request_id:
  read existing after rollback
  compare command_code,target_id,payload_sha256,device_session_id
  if different: reject request_id_reused
  else return existing result_state and persisted business result
commit accepted before dispatch
single_dispatcher marks running and dispatches once
persist completed/rejected with audit when evidence permits
on uncertain send_or_ack: persist unknown; reconcile only
```

先查后插只能作优化，最终由主键解决竞态。数据库无法与设备收发形成同一事务，崩溃在running提交和实际发送之间时不能自动重发；先持久化accepted也不构成设备恰好执行一次的保证。completed结果通过关联发布记录、任务或观察证据查询；当前请求表无通用响应载荷列，不能承诺逐字返回旧设备响应。去重保留期未批准前不自动删除。验证并发重复、同ID不同载荷/会话、持久化后发送前崩溃、发送后未收到确认及新意图重复参数。

#### 4.10.4 宽表列族映射

前置：源哈希/Schema指纹固定，明确型号和受控精确列映射。profile按原始表名、列名、声明类型、存储类和适用版本定位，不能靠去前缀/转小写启发式直接批准。

```text
profile = select_exact_profile(schema_fingerprint,model_code)
for each source_column in declared_schema:
  rule = profile.lookup(original_table,original_column)
  if missing: retain_raw(); append blocking_difference; continue
  value = parse_preserving_type_and_precision(rule,raw_value)
  if ambiguous_padding_or_sentinel: retain_raw(); block
  write channel_parameter using approved parameter_code and value_state
  record migration_object_map(source_key,target_kind,target_id,difference_report)
validate every source field accounted_for and every target reference
```

目标ID在重试间稳定，复用已提交映射，不以显示名称查找。只有规则明确为固定宽度填充的字段才去填充，不能把有效空格、空串、NULL与0合并。映射器不得自行将未知列注册为“已确认”的parameter_definition。单对象失败回滚该对象暂存及映射，原始文件仍保留。验证模板/TCU变体、同名异义列、未知型号、大小写、Unicode、尾空格和数值往返。

#### 4.10.5 安全列族候选展开

前置：由profile给出测点、限值类型、阈值列、使能列、动作、持续时间、滞回及对象定位的精确组合。列名模式只用于发现候选，不代表已知执行语义。

```text
for family in approved_profile.safety_families:
  collect all raw columns including ACT,persistence,hysteresis,action
  require all mandatory columns accounted_for
  resolve control_channel_or_io_target; check same revision
  preserve raw family as controlled revision_resource
  write known lower_value,upper_value,unit_code,evidence_ref
  safeguarding_rule.validation_state='pending'
  if semantics_or_storage_missing: append blocking_difference
```

validation_state本轮约定pending、approved、rejected为服务代码，SQL尚未CHECK该枚举；approved仅在完整语义、存储模型及审批证据齐备后可由受控流程设置，不能因lower≤upper就批准。IO对象、动作等当前无正式列，保持pending及原始资源；不把这些内容硬塞进rule_code或丢弃。默认0不等于停用。验证列族缺列、HH/H/L/LL组合、空/0/使能、IO定位缺失及持续时间单位未知；执行判定需实机阶段另验。

#### 4.10.6 迁移编排与断点续做

前置：受控输入清单固定源哈希、Schema/profile/规则版本，task_item清单稳定；单执行者从queued或已核验的恢复状态领取任务，以background_task.row_version比较更新running。

```text
verify input_manifest and source_sha256 and schema_fingerprint
for item ordered by task_item.ordinal:
  if item.state='registered' and target_map_matches: continue
  if checkpoint_mismatch: stop with unknown; require review
  BEGIN staging transaction
  parse,map,validate object
  persist target_draft,migration_object_map,task_item.state
  COMMIT
generate difference_report; block central admission if unresolved
on approval: central transaction imports IDs,maps,audit
mark succeeded only when declared acceptance scope is complete
```

本轮服务代码约定task_item.state为planned、written、verified、registered、failed、cancelled、unknown；SQL当前为自由文本，运行器必须验证集合。background_task已有queued/running/succeeded/failed/cancelled/unknown CHECK。进程退出遗留running先对账再决定续做或failed，不能靠超时假定设备命令未执行；无租约字段不自动多机抢占。源变化创建新任务，单项文件副作用按4.5核验，取消不删已引用文件。验证逐阶段中断、重复恢复、规则更换、目标缺失、文件已落位而元数据回滚及中央冲突。

#### 4.10.7 三级差异报告

前置：源、目标及相同规范化/映射版本可复核。报告契约smt.data-diff/1含sourceId、sourceSha256、schemaFingerprint、profileVersion、targetRevisionId、summary和entries；每条entry含sourceKey、targetRef、level、reasonCode、severity、rawValue、mappedValue、unit、comparisonRule及evidenceRef。敏感值按治理规则脱敏。

```text
object_diff = compare source inventory with migration_object_map
field_diff = compare types,states,units,values and preserved_raw
business_diff = validate references,ordering,model and safety completeness
for each entry:
  compare IDs/enums exactly; raw_archive by sha256
  compare engineering_values using approved field rule only
  if unknown_or_no_tolerance: blocking or pending, never silent_equal
serialize deterministic report; persist per-object difference_report
store full report as controlled task resource; audit report hash
```

数量相等不能代替逐项映射；规范化语义相同与原始字节相同分别报告。默认级别为blocking、warning、info，未获批准的未知安全/型号语义为blocking，不能全局忽略警告实现“通过”。报告生成失败不能批准迁移。验证多对一映射、漏字段、类型变化、容差边界、单位错配、保留常量、字节不同但语义相同及重复运行报告稳定性。

#### 4.10.8 Schema升级与受控回退

前置：新系统隔离实例、维护独占锁、相容应用、数据库/文件备份及批准脚本清单；本轮不运行生产迁移。

```text
read schema_migration ordered by approved migration chain
for each expected predecessor: verify version and original_script_sha256
reject missing_predecessor,same_version_different_hash,structural_drift
for next_script:
  BEGIN; execute DDL and migration row in same transaction
  on any error: ROLLBACK; keep old version
verify foreign keys,required columns and business loadability
if rollback_requested: restore matched backup into isolated instance
validate restored references/resources/app version before switch
```

不得用“文件复制完成”判恢复成功；升级后失败先保持维护状态，不能自动删除有数据的新列/表。002/003的回退条件见4.8.3。本轮离线SQLite可验证DDL、约束和事务，PostgreSQL需实际引擎补测；语法解析只支持语法结论。验证错哈希、缺前序、重复001、DDL失败、升级记录原子性、非空回退拒绝和资源备份不匹配。

#### 4.10.9 采样完整性校验

前置：session_id、不可变闭合清单、格式profile及受控分段文件。校验以来源明确的expectedSegments/expectedCoverage为依据，不假设段号从0或1开始，也不假设所有采样模式时间连续。

```text
known_missing = false; unknown_condition = false
verify manifest hash,sessionId,revisionId,deviceSessionId and closed
if untrusted_manifest or unknown_format_or_coverage: unknown_condition=true
compare actual segment set with expectedSegments; flag missing/extra
for each segment:
  join sample_segment.resource_id to resource_blob
  verify relative_path,byte_length,sha256 against file and manifest
  parse approved format; check channelSet,timeBasis,coverage rules
if confirmed_gap_or_corruption: result='partial'
else if unknown_condition: result='unknown'
else: result='verified'
transactionally update sample_session.completeness and persist report
```

目录里“有几个文件”、本机接收结束或清单自报closed都不足以独立证明设备完整生成数据；清单必须注明可信产生者及来源证据。session与修订/会话错配、额外段或解析异常应隔离并报告，不自动补编号或截断文件。sample_segment.validation_state本轮服务约定pending/verified/failed/unknown，SQL尚无CHECK；会话verified需所有期望段通过且无覆盖未知。验证缺首尾段、哈希错、未知格式、会话错配、通道缺失、事件片段允许间断、来源未关闭及可识别但截断。当前仅定义场景，未取得真实采样验证结果。


### 4.11 逐表字段字典

本字典描述新系统草案，并非原版字段映射。id在PostgreSQL为uuid、SQLite为TEXT；integer/number/time/boolean的物理类型见4.3.3。没有业务证据的阈值不设置默认值；结构约束不替代发布门禁。

#### 4.11.1 表 schema_migration

用途：新系统Schema执行记录。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| version | text | PRIMARY KEY | 新Schema版本 |
| script_sha256 | text | NOT NULL | 执行脚本哈希 |
| applied_at | time | NOT NULL | 执行时间UTC |

表级约束：仅列级约束。

#### 4.11.2 表 rig

用途：试验台目录。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| name | text | NOT NULL | 显示名称 |
| row_version | integer | NOT NULL DEFAULT 1 | 乐观锁修订 DEFAULT 1 |
| created_at | time | NOT NULL | 创建时间 |

表级约束：row_version > 0。

#### 4.11.3 表 configuration

用途：Rig下配置目录。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| rig_id | id | NOT NULL REFERENCES rig(id) | 所属Rig |
| name | text | NOT NULL | 显示名称 |
| row_version | integer | NOT NULL DEFAULT 1 | 乐观锁修订 |

表级约束：row_version > 0。

#### 4.11.4 表 test_definition

用途：配置下测试目录。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| configuration_id | id | NOT NULL REFERENCES configuration(id) | 所属配置 |
| name | text | NOT NULL | 测试显示名称 |
| run_mode | integer | NOT NULL | 原样保留已观察0/1/2；其他值拒绝导入待解释 |
| row_version | integer | NOT NULL DEFAULT 1 | 乐观锁修订 |

表级约束：run_mode IN (0,1,2)；row_version > 0。

#### 4.11.5 表 test_revision

用途：可审计测试修订。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| test_id | id | NOT NULL REFERENCES test_definition(id) | 所属测试 |
| revision_no | integer | NOT NULL | 对象修订序号 |
| design_status | text | NOT NULL | 新系统草案/已封存标志 |
| content_sha256 | text | 可空，无默认 | 规范化内容哈希 |
| created_at | time | NOT NULL | 创建时间 |

表级约束：revision_no > 0；design_status IN ('draft','sealed')；UNIQUE (test_id, revision_no)。

#### 4.11.6 表 resource_blob

用途：资源仓库清单。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| relative_path | text | NOT NULL UNIQUE | 仓库受控相对路径 |
| sha256 | text | NOT NULL | 原始资源哈希 |
| byte_length | integer | NOT NULL | 文件字节数 |
| media_type | text | NOT NULL | 资源类型，未知以受控unknown记录 |

表级约束：byte_length >= 0。

#### 4.11.7 表 revision_resource

用途：修订资源引用。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 所属测试修订 |
| resource_id | id | NOT NULL REFERENCES resource_blob(id) | 资源ID |
| role_code | text | NOT NULL | 脚本/画面/波形等角色代码 |

表级约束：PRIMARY KEY (revision_id, resource_id, role_code)。

#### 4.11.8 表 control_group

用途：修订内控制组。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 所属测试修订 |
| name | text | NOT NULL | 控制组名称 |
| mode_code | text | NOT NULL | 控制模式稳定代码，映射待核实 |

表级约束：仅列级约束。

#### 4.11.9 表 channel

用途：修订内通道。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 所属测试修订 |
| control_group_id | id | REFERENCES control_group(id) | 所属控制组，可空 |
| name | text | NOT NULL | 通道名称 |
| model_code | text | NOT NULL | 硬件型号代码 |
| kind_code | text | NOT NULL | 通道类别代码 |
| unit_code | text | 可空，无默认 | 单位代码 |

表级约束：仅列级约束。

#### 4.11.10 表 parameter_definition

用途：型号参数字典；当前无默认值、型号适用集及字典版本列，依赖受控字典快照。validation_state服务代码pending/approved/rejected，SQL当前未约束该集合。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| parameter_code | text | PRIMARY KEY | 稳定参数代码 |
| value_kind | text | NOT NULL | 值类型 |
| unit_code | text | 可空，无默认 | 单位代码 |
| evidence_ref | text | NOT NULL | 证据/设计来源 |
| validation_state | text | NOT NULL | 已映射或待验证 |

表级约束：value_kind IN ('number','text','bool')。

#### 4.11.11 表 channel_parameter

用途：通道参数与四态。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| channel_id | id | NOT NULL REFERENCES channel(id) | 通道 |
| parameter_code | text | NOT NULL REFERENCES parameter_definition(parameter_code) | 参数代码 |
| value_state | text | NOT NULL | explicit/unset/not_available/inherited |
| number_value | number | 可空，无默认 | 原始数值；禁止显示舍入写回 |
| text_value | text | 可空，无默认 | 文本值 |
| bool_value | boolean | 可空，无默认 | 布尔值 |
| source_ref | text | 可空，无默认 | 继承或来源引用 |

表级约束：value_state IN ('explicit','unset','not_available','inherited')；(value_state = 'explicit' AND ((CASE WHEN number_value IS NULL THEN 0 ELSE 1 END)+(CASE WHEN text_value IS NULL THEN 0 ELSE 1 END)+(CASE WHEN bool_value IS NULL THEN 0 ELSE 1 END)) = 1) OR (value_state <> 'explicit' AND number_value IS NULL AND text_value IS NULL AND bool_value IS NULL)；PRIMARY KEY (channel_id, parameter_code)。

#### 4.11.12 表 test_level

用途：测试层级。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 所属测试修订 |
| level_number | integer | NOT NULL | 层级编号 |
| name | text | NOT NULL | 层级显示名 |

表级约束：UNIQUE (revision_id, level_number)。

#### 4.11.13 表 spectrum_condition

用途：谱条件。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 所属测试修订 |
| condition_number | integer | NOT NULL | 条件编号 |
| waveform_code | text | NOT NULL | 波形稳定代码 |
| amplitude | number | 可空，无默认 | 幅值 |
| frequency | number | 可空，无默认 | 频率 |
| unit_code | text | 可空，无默认 | 幅值单位 |
| source_ref | text | 可空，无默认 | 原始字段来源 |

表级约束：UNIQUE (revision_id, condition_number)。

#### 4.11.14 表 instruction_block

用途：指令块。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 所属测试修订 |
| block_number | integer | NOT NULL | 块号 |

表级约束：UNIQUE (revision_id, block_number)。

#### 4.11.15 表 instruction_step

用途：指令步骤。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| block_id | id | NOT NULL REFERENCES instruction_block(id) | 所属块 |
| step_number | integer | NOT NULL | 步号 |
| condition_id | id | REFERENCES spectrum_condition(id) | 引用谱条件 |
| operation_code | text | NOT NULL | 操作代码；未知不发布 |

表级约束：UNIQUE (block_id, step_number)。

#### 4.11.16 表 sequence_block

用途：层级内序列。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| level_id | id | NOT NULL REFERENCES test_level(id) | 层级 |
| block_number | integer | NOT NULL | 序列号 |

表级约束：UNIQUE (level_id, block_number)。

#### 4.11.17 表 sequence_step

用途：序列步骤。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| sequence_id | id | NOT NULL REFERENCES sequence_block(id) | 序列 |
| step_number | integer | NOT NULL | 步号 |
| instruction_block_id | id | NOT NULL REFERENCES instruction_block(id) | 引用指令块 |

表级约束：UNIQUE (sequence_id, step_number)。

#### 4.11.18 表 safeguarding_rule

用途：安全规则结构骨架，业务阈值不猜测；缺使能、动作、持续时间、滞回及IO引用。validation_state服务代码pending/approved/rejected，SQL当前未约束该集合。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 所属测试修订 |
| rule_code | text | NOT NULL | 规则代码 |
| channel_id | id | REFERENCES channel(id) | 关联通道 |
| lower_value | number | 可空，无默认 | 下界 |
| upper_value | number | 可空，无默认 | 上界 |
| unit_code | text | 可空，无默认 | 单位 |
| evidence_ref | text | NOT NULL | 规则依据 |
| validation_state | text | NOT NULL | 语义核实状态 |

表级约束：lower_value IS NULL OR upper_value IS NULL OR lower_value <= upper_value。

#### 4.11.19 表 acquisition_group

用途：采集配置组。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 所属测试修订 |
| name | text | NOT NULL | 组名 |
| sample_rate | number | 可空，无默认 | 采样率候选字段，单位Hz |

表级约束：仅列级约束。

#### 4.11.20 表 acquisition_channel

用途：采集通道关联。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| group_id | id | NOT NULL REFERENCES acquisition_group(id) | 采集组 |
| channel_id | id | NOT NULL REFERENCES channel(id) | 通道 |
| ordinal | integer | NOT NULL | 组内顺序 |

表级约束：UNIQUE (group_id, ordinal)。

#### 4.11.21 表 calibration_record

用途：标定配置记录，不代表已应用设备。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 所属测试修订 |
| channel_id | id | NOT NULL REFERENCES channel(id) | 通道 |
| method_code | text | NOT NULL | 标定方法代码 |
| evidence_ref | text | NOT NULL | 来源和验证依据 |
| created_at | time | NOT NULL | 时间 |

表级约束：仅列级约束。

#### 4.11.22 表 calibration_point

用途：标定点。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| calibration_id | id | NOT NULL REFERENCES calibration_record(id) | 标定记录 |
| ordinal | integer | NOT NULL | 点序 |
| input_value | number | NOT NULL | 输入原值 |
| reference_value | number | NOT NULL | 参考值 |
| input_unit | text | NOT NULL | 输入单位 |
| reference_unit | text | NOT NULL | 参考单位 |

表级约束：PRIMARY KEY (calibration_id, ordinal)。

#### 4.11.23 表 test_variable

用途：修订内测试变量保存文本，不代表设备当前值或完整运行回写模型。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 所属测试修订 |
| var_number | integer | NOT NULL | 旧变量编号候选映射 |
| name | text | NOT NULL | 变量名 |
| value_text | text | 可空，无默认 | 保留原始值文本 |
| evidence_ref | text | NOT NULL | 映射依据 |

表级约束：PRIMARY KEY (revision_id, var_number)。

#### 4.11.24 表 diary_event

用途：新系统事件索引。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| test_id | id | REFERENCES test_definition(id) | 可选测试 |
| event_code | text | NOT NULL | 稳定事件代码 |
| source | text | NOT NULL | 来源模块或设备 |
| raw_message | text | 可空，无默认 | 设备原文/历史文本 |
| received_at | time | NOT NULL | 接收UTC |
| source_time | text | 可空，无默认 | 设备原始时间及编码 |
| sync_state | text | NOT NULL | 时间同步状态 |
| correlation_id | text | 可空，无默认 | 请求关联 |

表级约束：仅列级约束。

#### 4.11.25 表 sample_session

用途：采样数据集索引。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| revision_id | id | NOT NULL REFERENCES test_revision(id) | 对应测试修订 |
| device_session_id | text | NOT NULL | 设备会话 |
| format_code | text | NOT NULL | 样本文件格式；未知格式不得宣称支持 |
| completeness | text | NOT NULL | 新系统接收状态 |

表级约束：completeness IN ('unknown','partial','verified')。

#### 4.11.26 表 sample_segment

用途：采样文件分段清单；validation_state服务代码pending/verified/failed/unknown，SQL当前不约束该集合。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| session_id | id | NOT NULL REFERENCES sample_session(id) | 数据集 |
| segment_no | integer | NOT NULL | 段号 |
| resource_id | id | NOT NULL REFERENCES resource_blob(id) | 文件清单 |
| validation_state | text | NOT NULL | 校验状态 |

表级约束：UNIQUE (session_id, segment_no)。

#### 4.11.27 表 background_task

用途：可恢复文件任务。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| kind_code | text | NOT NULL | 迁移/导出/备份/恢复/下载 |
| state | text | NOT NULL | 任务状态 |
| request_id | text | NOT NULL UNIQUE | 入口请求ID |
| row_version | integer | NOT NULL DEFAULT 1 | 乐观锁 |
| created_at | time | NOT NULL | 创建UTC |
| error_code | text | 可空，无默认 | 失败代码 |

表级约束：state IN ('queued','running','succeeded','failed','cancelled','unknown')；row_version > 0。

#### 4.11.28 表 task_item

用途：跨文件任务单项清单；state服务代码planned/written/verified/registered/failed/cancelled/unknown，SQL当前不约束该集合。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| task_id | id | NOT NULL REFERENCES background_task(id) | 任务 |
| ordinal | integer | NOT NULL | 清单序号 |
| relative_path | text | NOT NULL | 工作区相对路径 |
| expected_sha256 | text | 可空，无默认 | 目标哈希 |
| state | text | NOT NULL | 单项执行状态 |

表级约束：PRIMARY KEY (task_id, ordinal)。

#### 4.11.29 表 migration_source

用途：原始证据来源。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| source_kind | text | NOT NULL | mdb/sqlite/file |
| source_sha256 | text | NOT NULL | 只读源哈希 |
| software_version | text | NOT NULL | 来源版本 |
| schema_fingerprint | text | 可空，无默认 | 实际Schema指纹 |
| captured_at | time | NOT NULL | 采集时间 |

表级约束：仅列级约束。

#### 4.11.30 表 migration_object_map

用途：对象与字段迁移映射。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| source_id | id | NOT NULL REFERENCES migration_source(id) | 来源 |
| source_key | text | NOT NULL | 原始表/行/字段定位 |
| target_kind | text | NOT NULL | 目标实体 |
| target_id | text | 可空，无默认 | 目标稳定ID |
| mapping_state | text | NOT NULL | 映射状态 |
| difference_report | text | 可空，无默认 | 差异说明 |

表级约束：PRIMARY KEY (source_id, source_key, target_kind)。

#### 4.11.31 表 command_request

用途：新系统请求去重与结果状态；无通用响应载荷列，结果须关联业务记录/证据查询。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| request_id | text | PRIMARY KEY | 一次业务意图 |
| command_code | text | NOT NULL | 命令种类 |
| target_id | text | NOT NULL | 目标对象或设备 |
| payload_sha256 | text | NOT NULL | 同请求载荷一致性 |
| correlation_id | text | NOT NULL | 审计关联 |
| device_session_id | text | 可空，无默认 | 设备会话 |
| result_state | text | NOT NULL | accepted/running/completed/rejected/unknown |
| created_at | time | NOT NULL | 创建时间 |

表级约束：result_state IN ('accepted','running','completed','rejected','unknown')。

#### 4.11.32 表 audit_event

用途：审计时间线。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| actor_id | text | NOT NULL | 操作者稳定ID |
| action_code | text | NOT NULL | 动作代码 |
| object_ref | text | NOT NULL | 对象引用 |
| result_code | text | NOT NULL | 结果代码 |
| correlation_id | text | NOT NULL | 关联ID |
| occurred_at | time | NOT NULL | UTC时间 |

表级约束：仅列级约束。

#### 4.11.33 表 device_observation

用途：通信观察与解释版本。来源：P2-DB-001与既有领域模型的重构设计；原版逐字段映射未完成时保持待验证。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 新系统不可变标识，由应用生成 |
| device_session_id | text | NOT NULL | Gateway本地会话标识 |
| endpoint_ref | text | NOT NULL | 样本端点 |
| adapter_version | text | NOT NULL | 解释版本 |
| raw_sha256 | text | NOT NULL | 原始载荷哈希 |
| decode_state | text | NOT NULL | known/unknown/incomplete |
| received_at | time | NOT NULL | 上位机接收UTC |
| capture_ref | text | 可空，由002增加 | 原始抓包受控索引，不含裸密钥 |

表级约束：decode_state IN ('known','unknown','incomplete')。


#### 4.11.34 表 test_publication

用途：新系统不可变发布记录，由003新增。来源：本轮自主设计，独立于修订封存和设备应用；仅受控发布Repository追加，尚未实现服务及数据库不可变保护。

| 字段 | 逻辑类型 | 约束及默认 | 含义 |
|---|---|---|---|
| id | id | PRIMARY KEY | 发布记录UUID |
| revision_id | id | NOT NULL UNIQUE REFERENCES test_revision(id) | 一修订至多一条发布记录 |
| content_sha256 | text | NOT NULL | 固定规范化内容哈希，须与sealed修订一致 |
| manifest_resource_id | id | NOT NULL REFERENCES resource_blob(id) | 已对账发布清单及字典快照资源 |
| request_id | text | NOT NULL UNIQUE REFERENCES command_request(request_id) | 确定的发布业务意图 |
| published_by | text | NOT NULL | 操作者稳定ID |
| published_at | time | NOT NULL | 发布UTC时间 |

表级约束：length(content_sha256)=64；revision_id、request_id各自唯一。SQL只约束长度，不验证十六进制/真实哈希、sealed状态、清单相符或不可变；这些由发布Repository和巡检验证。

#### 4.11.35 索引与升级补充

001索引：idx_configuration_rig为configuration(rig_id)；idx_test_configuration为test_definition(configuration_id)；idx_channel_revision为channel(revision_id)；idx_diary_test_time为diary_event(test_id,received_at)；idx_audit_correlation为audit_event(correlation_id)；idx_task_state为background_task(state,created_at)；idx_observation_session为device_observation(device_session_id,received_at)；idx_sample_session为sample_segment(session_id)。003通过发布表UNIQUE建立revision_id和request_id唯一索引。其余查询/容量索引需以批准负载评估，不把草案当性能结论。

SQLite的bool_value为NULL或0/1；PostgreSQL使用原生boolean。002新增capture_ref；003新增test_publication。Schema记录、回退和真实脚本哈希规则见4.8.3及4.10.8，执行顺序和实际校核见SQL/README.md。


### 4.12 验证范围与未完成项

#### 4.12.1 本轮校核和验收层次

本轮完成文档与SQL草案的一致性整理，不实现数据库服务，不接入原版业务库，不恢复远程摸索。静态字段对照、隔离SQLite合成数据验证、PostgreSQL语法解析、DOCX渲染分别记录结果；任何一项通过均不能替代Host服务、PostgreSQL引擎、麒麟运行或设备闭环。

原版已有证据为P2-DB-001：三类模板和三个历史工程结构、九个SQLite快照、131条全OFF日记动作、50个日记分段，以及原版SQLite 3.34.0的42项内存副本实验。它们不是本轮新执行的服务测试；samples为空，日记1880字节规律不构成格式规范。P2-OS-001限定部署依赖，03H限定通信收口及设备侧缺口。

本轮实际执行记录见维护目录校核记录/database_design_validation_20261104.json及SQL校核文件。DDL层核对001至003的表、字段、主外键、唯一性、CHECK、索引及字段字典，覆盖四态、布尔、引用拒绝、聚合版本条件更新、事务回滚、发布唯一性与升级记录。与领域规则相关的并发、封存不可变、去重派发、恢复器和完整性算法只列待实现用例，不记为本轮功能通过。

#### 4.12.2 差异合并与章节追溯

| 原内容或附件要求 | 统一位置 | 本轮处理 |
|---|---|---|
| D1存储事实与边界、架构图 | 4.1、4.3.1、4.7 | 合并为原版证据与新存储职责；SQLite非双主 |
| D2实体和标识、中央表组 | 4.3.1/2、4.11 | 完整表组及SQL生成的34表关系源；不猜MDB |
| D3类型、四态、引用 | 4.3.3、4.10.2、4.11 | 字段与服务校验分开；捕获索引capture_ref补入字典 |
| D4事务、并发、不可变 | 4.4、4.10.1/3 | 用父Test版本保护子对象；draft/sealed及独立发布记录 |
| D5文件与采样 | 4.5、4.10.6/9 | 可恢复提交；闭合清单为候选契约，未知格式不判完整 |
| D6迁移、宽表、安全、差异 | 4.7、4.10.4至4.10.7 | 精确profile和未知项阻断；不按列名猜语义 |
| D7备份和Schema | 4.8.2/3、4.10.8 | 维护一致性点、同事务版本记录、保留安装密钥边界 |
| D8验证与覆盖 | 4.12 | 实际校核与待实现/待实机严格分列 |
| 附件11职责及9算法 | 4.9、4.10 | 每项输入输出、责任、落点、事务、异常和验证场景 |

旧D1至D8内容已迁入上述章节，不再保留第二套规格；本表供追溯，后续引用采用统一4.x编号。甲方附件V0.6仅作为参考；本册纳入开发方案V0.6发布基线。

#### 4.12.3 缺口影响和关闭条件

| 对应缺口 | 当前影响 | 关闭条件 |
|---|---|---|
| DB-G01、G03 | 中央MDB Schema和目录/文件映射未知，迁移器不能完整实现 | 合法只读Schema、代表副本及隔离创建/复制/重命名/删除取证；主要不依赖硬件 |
| DB-G02、G04、G13 | 工程来源版本、原版保存校验及并发未闭合 | 版本清单、原版隔离样本、保存重载/取消/故障及多用户实验 |
| DB-G05、G06 | 型号适用集、安全使能/动作/持续/滞回和设备应用未明；当前安全表只是骨架 | 原厂字段说明、目标硬件/固件清单、安全批准场景及保存→下发→回读；扩展存储需独立迁移 |
| DB-G07 | 标定点序、哨兵、单位和逐字段容差未定 | 代表标定样本及批准量纲/精度表，真实设备对照 |
| DB-G08 | test_variable无法表示全部运行回写、新鲜度和设备当前值 | 原版初始化/Store/断线时序证据，再设计独立运行态模型；不覆盖封存定义 |
| DB-G09、G10 | 在线日记来源、设备事件键/序号、二进制格式和崩溃一致性未知 | 在线事件与PC/RTFE对账、格式规范和故障样本；不能由全OFF记录推定 |
| DB-G11 | 缺真实采样、通道/时间/关闭清单，完整性算法及候选清单未验证 | 黄金文件、批准格式profile/DAQ契约、期望覆盖、下载/导出/读回故障场景 |
| DB-G12、G14 | 原版备份范围及新保留/清理策略未批准 | 真实备份集、隔离恢复演练、治理批准；本机密钥排除规则继续保持 |
| DB-G15 | PostgreSQL服务、麒麟路径/编码/锁、规模/性能/长稳未运行 | 目标环境、批准容量矩阵、双平台同样本及恢复测试 |
| 新系统实现缺口 | 父聚合写门闩、不可变Repository、字典快照、请求派发器、任务恢复器及校验器只有设计 | 按4.9/4.10实现并执行服务测试；SQL CHECK不替代业务门禁 |

上述缺口不因文档结构完善而关闭。硬件不足直接影响型号/安全/标定、设备生效、运行变量、在线日记和真实采样；MDB合法访问、软件事务、并发及治理仍需各自条件，不统称“等实机”。

#### 4.12.4 证据与设计来源

原版事实依据P2/02_数据库设计与管理摸索_20261027.md及02_DB_证据_20261027中E03结构、E04字段、E05引擎实验、E06结构变体、E08/E09日记、E10原厂摘录和E12可信边界；部署依据P2/01_操作系统依赖与双系统架构摸索_20261027.md；设备侧限制依据P2/03H_上下位机通信摸索阶段收口_20261028.md。P1软件分析、需求分析、通信文档为历史输入，与后续P2不一致时按明确版本/样本说明采用后续证据。

设计目标依据甲方相关/Q/suggest/意见.docx的“数据库设计”项；参考附件为同目录04_数据设计_SMT-DDS-006.docx，标注V0.6但不是测试报告。新系统存储、约束、发布记录、规范化/清单契约及9类算法为现有架构约束下的自主设计，仍须评审和实现验证。
