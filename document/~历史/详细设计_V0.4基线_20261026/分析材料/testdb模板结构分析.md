# 三类 test.db 模板结构分析（第 4 章支撑材料）

> 用途：为《详细设计》第 4 章（数据设计）的领域模型、库表映射与迁移适配器设计提供首轮实体证据。
> 分析日期：2026-09-30
> 分析对象：`SmarTEST Host/TestTemplates/{Static,Dynamic,Endurance}/`（含 `test.db`、`*.adm`、`rtfe_scripts/`）
> 基准说明：对比报告（2026-09-30）已确认两上位机版本（2022R1.2 / 2023R1.4）的模板"结构+内容"一致，故本分析对 DDR-001 的实验室机安装版同样适用。
> 证据状态约定：同技术方案——**已确认**（文件/数据直接确认）、**较强推断**（两类以上证据支持）、**待验证**（待原版行为或样本补充）。

---

## 1 分析对象与哈希

| 文件 | SHA-256 | 说明 |
|---|---|---|
| `Static/test.db` | `55061829634f0c317341fc8946c1f1c5b60a49599a2ad91e0eb00578f0a0adae` | 163,840 B |
| `Dynamic/test.db` | `a83a8c4f76f4baa24dbe004f78520158a43a27746e164f28d7c0994928fd5e59` | 160,768 B |
| `Endurance/test.db` | `a76e8288e6c45c3ecce8f9daf4feb6886f5ddd5e6d161077e084e0959ff7ba9d` | 163,840 B |
| `host_script.adm` | `c539d488...`（三类型一致） | 496 B，固定宽度文本 |
| `rtfe_script.adm` | `787fb4cd...`（三类型一致） | 1,003 B |
| `rwf.adm` | `a4aca3e6...`（三类型一致） | 488 B |
| `project.adm` | Static `552aafa2…` / Dynamic `9bde6e9d…` / Endurance `3ceafff3…` | 71 B，仅 RUN_MODE 值不同 |
| `rtfe_scripts/FCS_*`（3 个） | 三类型逐字节一致 | 控制器/紧急/节拍脚本，内容为 `goto_rest_condition;` 类动作 |

本地校验路径：`D:\project\DE\testexplorer\TestExplorermoog\Moog\AeroTEST\SmarTEST Host\TestTemplates\`；机器安装路径副本哈希一致。

## 2 总体发现（结论先行）

| 编号 | 发现 | 证据状态 | 说明 |
|---|---|---|---|
| F-01 | 三类模板均为 **28 张表**，表集合、列、类型、默认值、约束、索引**语义完全一致** | 已确认 | 逐表 `PRAGMA table_info` 对比 + 规范化 DDL 对比（忽略空白/大小写）无差异；此前"三类 Schema Hash 不同"实为 DDL 文本换行格式与内容差异，**不是结构差异** |
| F-02 | 测试类型判别字段为 **`project.run_mode`**（`test.db`）与 **`RUN_MODE`**（`project.adm`），两处一致 | 已确认（值）；较强推断（语义映射） | 0=Dynamic、1=Static、2=Endurance（按模板目录对应）；判定语义待原版行为/反编译复核 |
| F-03 | 控制器参数按**硬件型号宽表**存储（9 张 `channel_*` 表，35~280 列），安全保护（Safeguarding）以**列族**形式内嵌其中 | 已确认 | 148 个安全相关列（failsafe/script/alarm/persistence/`*_act`/peak-valley/ADC 饱和/内部错误等） |
| F-04 | I/O 采集与模拟/数字量保护配置集中在 **`monitor` 表**（64 行 × 68 列）：采样、调理器、标定信息、HH/H/L/LL 限值与动作、Persistence/Hysteresis、数字边沿动作、ARINC | 已确认 | 新模型需拆分为"采集通道 + I/O 安全规则"对象 |
| F-05 | 标定点使用**通用点表** `calibr_v2(TABLE_NAME, VAL_INDEX, X_VALUE, Y_VALUE)` + `calibr_boundry(TABLE_NAME, FIRST/SECOND_BOUNDRY)`；模板中为空/边界样本 | 已确认（结构）；待验证（命名规则） | `TABLE_NAME` 取值规则、点序与工程含义待真实项目样本（TBD-007） |
| F-06 | 三类型内容差异集中在：`project.run_mode/dwell_time`、`project_level` 层级实例、`instruction/sequence` 模板实例、`Endurance` 的 `min_instruction_time=10`（Static/Dynamic=1000） | 已确认 | 静态型内置 `up_range`/`down_range` 与 `StaticTestRange`；Dynamic/Endurance 为 `Level_1`+`Level_0` |
| F-07 | `condition1` 内置 `rest_condition`（number=`-99999999`，Shutdown 用端点）与 `Condition_0` | 已确认 | 特殊常量 `-99999999` 为系统保留编号，迁移与新建均需保留 |
| F-08 | 默认模板基于 `channel_PSEUDO`（channel_type=3）+ `monitor` 64 路 `SHARED_MEMORY` | 已确认 | `channel` 表为通道索引（编号+类型），细节在型号宽表 |

## 3 表清单与分类（28 张）

### 3.1 项目与元数据（8）
`project`（48 列，测试定义头）、`project_level`（层级）、`project_cycle`（通道循环数）、`project_misc`（组通道数）、`project_testvar`（100 个测试变量）、`condition1`、`condition1_index`（条件与索引）、`actuator`（作动器/控制通道参数）。

### 3.2 谱结构（6）
`instruction_header` / `instruction`（指令块头与步）、`sequence_header_1` / `sequence`（序列头与步，引用指令块）、`project_level`（层级）、`condition1`（条件）。

### 3.3 控制与通道（12）
`control_group`（控制组）、`channel`（通道索引）、`actuator`（作动器参数）、9 张型号宽表：

| channel_type | 宽表 | 列数 | 建议语义（待确认） |
|---|---|---|---|
| 0 | `channel_SCU_98049` | 270 | SCU 98049 |
| 1 | `channel_OPEN_LOOP` | 37 | 开环控制通道 |
| 2 | `channel_PID` | 51 | PID 通道 |
| 3 | `channel_PSEUDO` | 36 | 伪通道（模板默认） |
| 4 | `channel_ACU_AUTOTUNE` | 206 | ACU 自整定 |
| 5 | `channel_ACU_0990` | 206 | ACU 0990 |
| 6 | `channel_RVC_03001` | 55 | RVC 03001 |
| 7 | `channel_SCU_04200` | 280 | SCU 04200 |
| 8 | `channel_UNKNOWN` | 35 | 未知型号占位 |

### 3.4 采集、监视与 I/O 保护（3）
`monitor_group_admin`（监视组/板卡：设备、通道数、位置、字宽、超时/默认动作）、`monitor`（通道级配置 64×68）、`monitor_general_admin`（全局采集设置）。

### 3.5 标定（2）
`calibr_v2`（点表）、`calibr_boundry`（边界表）。

## 4 领域对象映射（旧库 → 新模型草案）

| 领域对象（新） | 旧库来源 | 映射说明 | 证据状态 |
|---|---|---|---|
| Test（头） | `project` + `project.adm` | run_mode 判别类型；修订、元数据、运行参数（timeout、dwell、倍率、存储开关） | 已确认结构；字段语义部分待验证 |
| Test 层级 | `project_level` | level_number 0..n；名称/重复/块号预设 | 已确认结构 |
| 条件 Condition | `condition1` + `condition1_index` | setpoint1/2、波形、幅值、频率、相位、引用文件 | 已确认结构 |
| 指令块 Instruction | `instruction_header` + `instruction` | 步步长、最小指令时间、重复、特殊函数、引用条件号 | 已确认结构 |
| 序列 Sequence | `sequence_header_1` + `sequence` | 层级内序列步，`file_name` 引用指令块 | 已确认结构 |
| 控制组 ControlGroup | `control_group` | 组元数据、模式、最小指令时间、条件控制类型 | 已确认结构 |
| 控制通道 Controller/Channel | `channel` + `channel_<型号>` + `actuator` | `channel` 为索引；宽表为完整参数；`actuator` 为作动器级参数（slew/reference/offset/满量程） | 已确认结构；字段级语义部分待验证 |
| 安全规则 SafeguardingRule | `channel_<型号>` 安全列族 + `monitor` 限值列族 | **无独立规则表**；按测量量展开为规则对象（见 §5.3） | 已确认存储形态；判定语义待实机 |
| 采集组 AcquisitionGroup | `monitor_group_admin` + `monitor` | 设备/组 + 通道采样与调理元数据 | 已确认结构 |
| 采集通道 Acquisition Channel | `monitor` | 采样迭代、pre-trigger、记录时长、存储模式、频率 | 已确认结构 |
| 标定点/边界 Calibration | `calibr_v2` + `calibr_boundry` | 通用点表按 `TABLE_NAME` 关联；边界表存校验边界 | 结构已确认；命名与权威样本待验证 |
| 测试变量 TestVar | `project_testvar` | var_number/name/value | 已确认结构 |
| 循环/杂项 | `project_cycle` / `project_misc` | 通道循环数、组内通道数 | 已确认结构 |
| 脚本与资源 | 文件系统：`host_script.adm`、`rtfe_script.adm`、`rwf.adm`、`rtfe_scripts/*` | 三类脚本元数据 + 三个默认 RTFE 脚本（控制器/紧急/节拍） | 已确认文件与内容 |

## 5 关键分析

### 5.1 类型判别与运行参数

| 字段 | Static | Dynamic | Endurance | 说明 |
|---|---|---|---|---|
| `project.run_mode` / `project.adm` | 1 | 0 | 2 | 类型判别（较强推断） |
| `dwell_time` | 5000 | 0 | 0 | 待语义确认 |
| `project_level` 实例 | `Level_1`、`StaticTestRange` | `Level_1`、`Level_0` | `Level_1`、`Level_0` | 静态型内置测试范围层级 |
| `instruction` 实例 | `up_range`、`down_range` | `Instruction_1` | `Instruction_1`（`min_instruction_time=10`） | 静态内置上/下行区间 |
| `condition1` | `rest_condition`（-99999999）、`Condition_0` | 同左 | 同左 | 系统保留条件 |
| `monitor` 行数 / 组设备 | 64 / SHARED_MEMORY | 同左 | 同左 | 默认 64 路共享内存监视 |

### 5.2 通道宽表结构（以 SCU_04200 为例，280 列）

列族可归为：

1. **通用通道头**：channel_number/type/name/owner/comment/security_level/in_service/mode/ring_number/acu_number；
2. **谱执行参数**：static_value、amplitude、frequency、phase_shift、waveform、rwf_file_name、control_method、cycles、duration、sweep_end_frequency；
3. **函数与耦合**：special_function(_active)、channel_coupling(_active/delay)；
4. **伺服阀与回路增益**：servovalve_max/min/limit_factor/offset/loop_gain/polarity/asymmetry、sv_loop_function(_active)、PID 相关（proportional/integral/damping 等）、feedforward；
5. **限位与保护基础**：positive/negative_stop、velocity_limit、breakout_force、working_range_1/2、fade_in_time、pacing_start_error、peak_valley_pacing_start_error、switchoff_delay、dither；
6. **标定与硬件**：force_a/b hardware_gain、gain/offset、calibration CRC/is_default 标志、dac_a/b、acu_mode、additional_mass；
7. **Safeguarding 列族（148 列）**：按测量量展开——ForceA、ForceB、ForceError、ForceA-B 差、Position、PositionError、Servovalve、Velocity、Power、AuxiliaryInput、Model（速度/位置误差）、ADC 饱和/交叉比较、SCU watchdog、RTFE 内部错误、通信看门狗、参数下载失败/超时等；每类含 Failsafe/Script/Alarm 限值、Persistence、`*_act` 使能标志、Peak/Valley 动作标志；
8. **采集参数**：sample_rate、pre_trigger_time/unit、post_trigger_time/unit；
9. **幅值/偏置/相位匹配**：amplitude/offset/phase_matching_on、fade_factor、maximum_gain/correction。

### 5.3 Safeguarding 的存储形态

- **控制器侧**：以列族存在于型号宽表。命名模式 `FORCE_A_FAILSAFE_MAXIMUM`、`FORCE_A_PERSISTENCE`、`FORCE_A_FAILSAFE_MAXIMUM_ACT`，同类量重复出现（ForceA/B/Error/A-B、Position、Servovalve、Velocity、Power、AuxiliaryInput、Model）。
- **I/O 侧**：以 `monitor` 的 HH/H/L/LL 限值 + 命令 + 脚本 + `limit_persistence` + `limit_hysteresis` 存储；数字输入以 `opening_action`/`closing_action` + `*_enabled` 表达边沿动作。
- **新模型含义**：迁移必须按"测量量族 + 动作/限值/使能"的规律解析列名，映射为统一安全规则对象；无独立规则表的旧结构不能按表名直接迁移。
- **保留要素**：Persistence、Hysteresis 在旧结构中真实存在（列与默认值），须保留进新规则模型。

### 5.4 标定与边界

- `calibr_v2`：`TABLE_NAME + VAL_INDEX → (X_VALUE, Y_VALUE)`，通用二维点表，默认值 999999.000000（哨兵值，待语义确认）。
- `calibr_boundry`：`TABLE_NAME → (FIRST_BOUNDRY, SECOND_BOUNDRY)`；模板 64 行均为 `shared_memory_transfer_table_ch101..` 系列，说明与共享内存监视设备的传输边界相关。
- 命名与点序规则、力/位移分别的用法，待真实项目样本（TBD-007）与反编译确认。

### 5.5 ADM 与脚本

- `project.adm`：固定宽度文本 `名称 : 值`，受控字段为 RUN_MODE；三类型仅值不同。
- `host_script.adm` / `rtfe_script.adm` / `rwf.adm`：脚本/随机波形文件夹的元数据（REVISION NUMBER=V70、FOLDER NAME/OWNER/COMMENT、SECURITY LEVEL）。
- `rtfe_scripts/`：`FCS_controller_script`（控制器限值越限触发）、`FCS_emergency_script`（网络连接丢失触发）、`FCS_pacing_script`（节拍超时触发）；默认动作均为 `goto_rest_condition;`；三类模板一致。

## 6 对详细设计的含义

1. **领域模型可先行冻结框架**：核心对象（Test/Spectrum/ControlGroup/Channel/Safeguarding/Calibration/Acquisition）与旧表映射已具备实体依据（F-01~F-08）。
2. **宽表归一化是迁移的最大技术点**：新模型建议拆为"通道核心 + 型号参数集 + 安全规则对象"，迁移器按列族规则解析；不使用宽表作为新库结构。
3. **安全规则对象化**：把 148 列安全列族与 monitor 限值统一表达为 `SafeguardingRule(量、限值类型、阈值、动作、使能、Persistence、Hysteresis)`，保持 BR-SG-* 语义。
4. **类型判别与元数据**：`run_mode` 进入领域模型作为 Test Type 的迁移来源；`-99999999` 保留条件编号必须保留。
5. **迁移适配器分级**：`test.db` 属"结构完全明确"类，可先做字段级映射；MDB、FCSOP 待样本；`calibr_*` 命名规则待样本。

## 7 待验证与待补充（转入附件 M 候选）

| 编号 | 事项 | 依赖 |
|---|---|---|
| G-01 | `run_mode` 0/1/2 与界面测试类型的最终对应（原版行为/反编译复核） | 反编译材料/原版操作 |
| G-02 | `dwell_time`、`total_duration`、`pacing_timeout` 等单位与语义 | 帮助/反编译/实机 |
| G-03 | `calibr_v2` 的 `TABLE_NAME` 命名空间与力/位移点序规则 | 真实项目样本（TBD-007） |
| G-04 | 148 列安全列族的完整语义与默认值权威性（默认 200 vs 0 等） | 反编译 + 实机对照 |
| G-05 | `monitor` 68 列中 ARINC/数字边沿字段的业务规则 | 手册 + 实机 |
| G-06 | 宽表型号与真实设备型号的对应清单 | TBD-011 硬件清单 |
| G-07 | `monitor.channel_type` 字符串枚举（SHARED_MEMORY 等）全集 | 样本/反编译 |
| G-08 | SQLite 文件页级差异（Static/Endurance 163,840 B vs Dynamic 160,768 B）对迁移无关性的确认 | 已知：内容与页布局差异，不影响逻辑迁移 |
