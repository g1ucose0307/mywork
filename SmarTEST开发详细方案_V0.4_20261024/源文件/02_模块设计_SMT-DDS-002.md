# SmarTEST 上位机软件重构开发详细方案 · 分册：模块设计

> 文档编号：SMT-DDS-002 | 版本：**V0.4（模块总体设计与功能算法整合）** | 编制日期：2026-10-24
> **本文档的由来（按甲方意见）**：把原主方案"三、系统设计"中的**模块总装配图、模块与子模块功能说明、模块调用关系图**结合进本分册（甲方："把 smrtest 相关内容和上面内容结合到——模块设计（框架）.docx 中"），并补充信息化部门要求的**模块独立性/升级隔离**与**可调试性/bug 定位**设计。
> 上级文档：开发详细方案 SMT-DDS-001 V0.4；本文件 SMT-DDS-002 V0.4（功能清单、逐功能算法、调用矩阵见第 3、4 章）。
> **章号约定**：第 2 章为 V0.4 新增（模块总体设计）；第 5、6、8—18 章**沿用旧版章号**（与主方案、IDD、DBDD 的历史引用保持一致，不重排）。

---

## 2 模块总体设计

> 本章回答三个问题：**系统由哪些模块组成（装配图）→ 每个模块/子模块做什么（功能说明）→ 模块之间怎么调用（到叶子、含上下游）**。三张图/表构成"模块总装配图"的完整表达，任一子模块不得删减（甲方强制要求）。

### 2.1 模块总装配图（模块树 + 层次）

**① 装配清单**（与主方案 3.1 同源；方框 = 独立模块，其下 = 子模块，任一子模块不得删减）：

| 模块 | 子模块（编号 · 名称） |
|---|---|
| 01 Desktop 桌面交互模块（交互层） | M01.01 主壳与导航子模块<br>M01.02 对象树与上下文子模块<br>M01.03 页面模块集（CAT/HW/CAL/SAFE/TUNE/SPEC/RUN/MON/DATA/LOG/BAK/HELP）<br>M01.04 通用组件子模块（表格/表单/树/曲线/仪表/向导/对话框/消息/任务面板）<br>M01.05 布局与自适应子模块（尺寸令牌/断点/DPI/RTL）<br>M01.06 多语言子模块（资源键/术语/单位）<br>M01.07 展示模型与命令绑定子模块<br>M01.08 全局状态区子模块 |
| 02 Host 业务裁决模块（应用与领域层） | M02.01 领域对象子模块<br>M02.02 规则与命令门禁子模块<br>M02.03 状态机子模块（连接/运行/数据三态）<br>M02.04 命令调度与结果契约子模块<br>M02.05 验证与发布子模块<br>M02.06 审计关联子模块 |
| 03 Device Gateway 设备接入模块 | M03.01 通信平面适配子模块<br>M03.02 传输/协议/会话子模块<br>M03.03 设备模型与状态同步子模块<br>M03.04 版本化协议适配器子模块<br>M03.05 诊断与回放子模块 |
| 04 DAQ 数据会话模块 | M04.01 通道与隔离子模块<br>M04.02 流控与缓冲（背压）子模块<br>M04.03 文件化落盘与完整性子模块 |
| 05 Data Service 数据访问模块 | M05.01 访问与事务子模块<br>M05.02 迁移适配器子模块<br>M05.03 导出调度与插件隔离子模块<br>M05.04 一致性校验与差异报告子模块 |
| 06 Platform Service 平台服务模块 | M06.01 身份与权限子模块<br>M06.02 审计与合规子模块<br>M06.03 配置与语言包管理子模块<br>M06.04 组件清单与诊断子模块 |
| 07 支撑程序模块（独立进程/工具） | M07.01 RTFE 仿真器子模块<br>M07.02 导出工作进程子模块<br>M07.03 设备启动服务子模块（DHCP/TFTP/HTTP）<br>M07.04 备份与维护子模块 |
| 08 公共基础模块（内部库） | M08.01 异常与错误码子模块<br>M08.02 参数校验子模块<br>M08.03 分页/响应封装子模块<br>M08.04 日志与关联 ID 子模块 |


**② 层次与规模**：4 层架构（交互 → 裁决 → 设备/数据/平台 → 公共基础）；8 个模块、38 个子模块、42 个功能（功能清单见模块设计 3.1）。

**③ 图纸性质**：本图为**新系统设计图**（"要建成什么"），不是原版内部结构的实测还原；原版证据只用于界面与数据契约。



### 2.2 模块与子模块功能说明（强制执行，开发不可删减子模块）

**01 Desktop 桌面交互模块【交互层；只表达状态、收集意图，不做业务判定】**

- 主壳与导航子模块：承载顶栏、导航、任务区、详情区与状态栏；提供工作流顺序链导航（Select Test → RTFE → Controllers → I/O → Calibrate → Safeguarding → Tune → Spectrum → Operator View）；不可用步骤显示原因。
- 对象树与上下文子模块：Rig / Configuration / Test 层级浏览、选中联动与右键命令；不承载判定逻辑。
- 全局状态区子模块：常驻显示试验上下文、连接状态、运行状态、数据时效与严重告警计数；Failsafe、断线、状态未知、数据过期进第一视觉层级。
- 页面模块集：按功能域组织业务页面（CAT/HW/CAL/SAFE/TUNE/SPEC/RUN/MON/DATA/LOG/BAK/HELP）；页面只发起类型化命令、只查询与展示可用性。
- 通用组件子模块：表格、表单、树、曲线、仪表、向导、对话框、消息与任务面板；统一字段七态与命令六态表达（非仅颜色）。
- 布局与自适应子模块：尺寸令牌（间距/行高/图标/热区）；断点 L≥1600 三栏、M 1360—1599 详情折叠、S 1280—1359 导航窄栏；DPI 缩放与 RTL 镜像（技术字段局部 LTR）。
- 多语言子模块：语言包扫描/切换/回退、资源键解析、术语与单位格式化；语言资源不参与业务判定，切换不重置试验状态与未保存输入。
- 展示模型与命令绑定子模块：ViewModel 与命令绑定；长任务异步执行，带进度、取消与终态。

**02 Host 业务裁决模块【应用与领域层；业务规则的唯一裁决点】**

- 领域对象子模块：Rig / Configuration / Test / Spectrum / Safeguarding / Controller / Channel / AcquisitionGroup 的对象模型、不变式与版本。
- 规则与命令门禁子模块：连接态×运行态×数据态×权限×安全上下文的组合判定；输出不可用原因（界面据此禁用并显示原因）。
- 状态机子模块：连接（Offline/Connecting/Online/Degraded/Disconnected）、运行（Off/Ready/Active/Hold/Failsafe/Unknown）、数据（Current/Stale/Unavailable/Inconsistent）三态独立管理。
- 命令调度与结果契约子模块：命令封套校验（五标识）、幂等、超时与"结果未知"处置（只查询不重放）、审计关联。
- 验证与发布子模块：测试发布、版本与变更影响、发布前验证结果与发布范围控制。
- 审计关联子模块：用户、时间、命令、对象、结果与关联 ID 的完整审计链。

**03 Device Gateway 设备接入模块【设备接入层；不判定业务权限】**

- 通信平面适配子模块：多网卡选路、广播收发、绑定地址与本地端口、防火墙规则适配。
- 传输/协议/会话子模块：设备发现、初始化协商、会话与端口池管理、packet count/confirm（协议细节待 TBD-009）。
- 设备模型与状态同步子模块：设备身份识别、对象同步、状态镜像与时效标记。
- 版本化协议适配器子模块：按批准目标版本适配；未取证端口与字段不写死；不承诺设备端恰好一次。
- 诊断与回放子模块：抓包、通信日志、回放与故障注入接口。

**04 DAQ 数据会话模块【数据通路；与业务库隔离】**

- 通道与隔离子模块：采样通道绑定、采集组定义与通道隔离。
- 流控与缓冲子模块：队列容量、背压与优先级（关键事件不被普通数据阻塞）。
- 文件化落盘与完整性子模块：Session 文件组织、分段落盘、校验值与完整性标记、异常标记。

**05 Data Service 数据访问模块【数据与平台层；业务数据唯一入口】**

- 访问与事务子模块：事务边界、乐观并发（revision）、只读查询与分页。
- 迁移适配器子模块：分类型适配器、只读归档、对象/字段/业务三级差异报告与可回退。
- 导出调度与插件隔离子模块：导出任务调度、格式插件隔离、结果校验与失败收敛。
- 一致性校验与差异报告子模块：按对象判据（哈希/字节字段/精确/位级/容差/业务语义）。

**06 Platform Service 平台服务模块【数据与平台层】**

- 身份与权限子模块：认证、会话、角色与权限判定（矩阵待 AQ-10）；执行时重新校验，界面状态不作为授权依据。
- 审计与合规子模块：统一审计写入（业务代码不得自建日志表）、留存策略（待 AQ-08）。
- 配置与语言包管理子模块：受控配置分发、语言包版本与回退。
- 组件清单与诊断子模块：组件版本与哈希、诊断包生成。

**07 支撑程序模块【独立进程/工具】**

- RTFE 仿真器子模块：离线联调与故障注入（磁盘/配置故障态可复现）。
- 导出工作进程子模块：大数据量导出隔离执行，兼容既有 Excel 模板式导出。
- 设备启动服务子模块：DHCP/TFTP/HTTP 引导与镜像分发。
- 备份与维护子模块：备份计划、恢复、巡检与维护窗口。

**08 公共基础模块【全系统依赖】**

- 异常与错误码子模块：统一错误码与资源键映射，禁止原生异常外泄。
- 参数校验子模块：统一入参校验（长度/格式/范围/必填/唯一性）。
- 分页/响应封装子模块：统一分页与响应封套，供全部模块复用。
- 日志与关联 ID 子模块：结构化日志、关联 ID 贯穿、采集与降级落盘。

### 2.3 模块调用关系图（到叶子模块，含上下游）

**① 调用总图与调用矩阵**见模块设计 3.2（含 `上游→下游` 允许矩阵、每个叶子模块的"上游调用者/下游依赖/失败影响面"）。

**② 本分册补充：调用约束的**实现级**落地**

| 约束（模块设计 3.2） | 实现落点（本分册章节） |
|---|---|
| 只有 Host 能向下调用业务模块 | Host 内部门禁/调度（8.2/8.3）→ 契约客户端统一出口 |
| 下游只回事件，不回调上游 | 事件总线（6.4 诊断 + 8.4 关联 ID）单向投递 |
| Desktop 零直连 | 页面禁则（主方案五.10）+ 静态扫描 |
| 模块间无头文件依赖 | `contracts/` 单一来源 + 生成物不入库（主方案五.2） |
| 关键事件不被普通数据阻塞 | 高优先级通道（16.5 并发与任务模型） |

### 2.4 模块独立性与升级隔离设计

> 落实信息化部门："模块划分合理、相对独立，某模块或功能升级改造不会牵扯或影响其他模块，便于调试、bug 定位及升级"。**判据是"能不能单独换掉一个模块而不动别人"**。

**① 独立性四要素（每个模块必须满足）**

| 要素 | 要求 | 检查方式 |
|---|---|---|
| 契约独立 | 对外只暴露 `contracts/` 中的命令/事件/数据结构；内部类型不出模块 | 头文件依赖扫描（模块外不得 include 内部头） |
| 编译独立 | 可单独构建为目标（库/插件/进程），不依赖其他模块源码 | CMake 目标图；单模块 `build` 通过 |
| 运行独立 | 可按"进程内库"或"独立进程"两种形态部署，上层无感 | 部署形态切换测试（同一契约两种实现） |
| 数据独立 | 只拥有自己的数据；跨模块数据经接口取，不共享表/文件句柄 | 数据所有权表（见③DBDD）；扫描跨模块 SQL |

**② 升级隔离机制**

| 机制 | 做法 | 效果 |
|---|---|---|
| 版本化契约 | 语义版本；破坏性变更升主版本，旧版本契约保留一个发布周期 | 新模块可与旧调用方共存 |
| 双版本共存 | 安装包内保留上一版本二进制目录 + 切换开关 | 模块级回滚 ≤5 min |
| 灰度与开关 | 新模块按配置开关启用（默认关） | 现场可快速关闭问题模块 |
| 状态解耦 | 模块重启后由契约重建会话（不依赖内存中的他人状态） | 单模块重启不致全局中断 |
| 数据迁移前向兼容 | 新版本读写兼容旧数据格式，或提供显式迁移 | 回退不损坏数据 |

**③ 升级影响面分析模板（每次模块升级必填）**

| 字段 | 填写要求 |
|---|---|
| 升级模块与版本 | `M0x` 名称 + 旧→新版本 |
| 契约变更 | 新增/修改/废弃的命令与事件（含兼容性判定） |
| 受影响调用方 | 逐个列出（来自模块设计 3.2 矩阵），标注"需同步升级/可不动" |
| 数据模型变更 | 表/字段/索引；是否需迁移；回退是否可行 |
| 配置项变更 | 新增/删除/默认值变化 |
| 回归范围 | 必测场景与用例编号（最小集） |
| 回退方案 | 二进制回退 + 数据回退步骤 |
| 结论 | `可灰度` / `需停机` / `禁止单独升级` |

**④ 反例（禁止）**：模块间直接读对方数据库表；模块内部类型出现在公共头文件；升级需同时改 3 个以上模块才能编译；用"全局变量/单例"跨模块传状态。

### 2.5 可调试性与缺陷定位设计

> 落实"便于调试和 bug 定位"。目标：**现场一个问题，能从用户操作串到根因**，不靠猜。

| 能力 | 设计要求 | 本分册落点 |
|---|---|---|
| 关联 ID 贯穿 | 一次操作一个 `correlation_id`，界面→Host→Gateway/Data→设备全链携带；日志必带 | 8.4 日志与关联 ID；16.3 可观测性 |
| 统一事件码 | `域.子系统.序号`，与资源键/错误码一一对应，构建期校验无未登记码 | 8.1 异常与错误码 |
| 模块级日志开关 | 运行时可调级别（不重启），限时自动回落 | 16.3 |
| 诊断包 | 一键采集版本/组件哈希/配置/日志/会话快照/性能采样（脱敏） | 6.4 组件清单与诊断 |
| 崩溃转储 | minidump + 符号化脚本；版本与符号表对应 | 16.2 可靠性 |
| 场景录制回放 | 通信与命令序列可录制、离线回放 | 9.6 仿真/回放/故障注入 |
| 状态快照 | 门禁判定快照（五维取值+结论）入审计，可复现"为什么被拒" | 8.2 规则执行与门禁 |
| 缺陷定位路径 | 见下表（从现象到模块的标准排查顺序） | 本节 |

**缺陷定位路径（标准动作，减少"猜模块"）**

| 现象 | 排查顺序 | 判据 |
|---|---|---|
| 操作无响应 | ① 界面命令轨迹（是否发出）→ ② Host 是否收到（关联 ID）→ ③ 门禁是否拒绝（快照）→ ④ 下游是否超时 | 每一步有日志/事件为证 |
| 结果与预期不符 | ① 幂等表（是否重复/未执行）→ ② 状态机（当前态）→ ③ 设备回读 → ④ 数据一致性校验 | 以设备回读与校验报告为准 |
| 界面卡顿 | ① `AC-PERF-01` 打点 → ② GUI 线程阻塞埋点 → ③ 数据量（是否未虚拟化） | 打点数据，非主观感受 |
| 数据缺失 | ① DAQ 缺口标记 → ② 落盘段哈希 → ③ 导出任务日志 | 缺口区间可定位 |
| 语言/文案错误 | ① 资源键是否存在 → ② 语言包版本 → ③ 是否硬编码（扫描） | 键与包版本可查 |

### 2.6 算法登记索引（指向本文件第 3、4 章）

| 模块 | 算法编号段 | 条数 | 位置 |
|---|---|---|---|
| M01 Desktop | ALG-01-01/05/06/07/08/09 + ALG-UI-01—08 | 6 + 8 | 模块设计 4.1.1、界面设计 7.12.2 |
| M02 Host | ALG-02-01—05 | 5 | 模块设计 4.1.2 |
| M03 Gateway | ALG-03-01/02 | 2 | 模块设计 4.1.3 |
| M04 DAQ | ALG-04-02/03 | 2 | 模块设计 4.1.4 |
| M05 Data | ALG-05-01/03/04/05 | 4 | 模块设计 4.1.5 |
| M06 Platform | ALG-06-01/02/04 | 3 | 模块设计 4.1.6 |
| M07 支撑 | ALG-07-04 | 1 | 模块设计 4.1.7 |
| M08 公共 | ALG-08-01/02 | 2 | 模块设计 4.1.8 |
| **合计** | — | **25 条模块算法 + 8 条界面算法** | 覆盖度与展开规则见模块设计 4.2 |

> **本文件与总方案、界面设计的分工**：模块设计给"功能要怎么算"（算法与伪代码）；本文件给"模块内部怎么组织"（状态机、门禁、协议、存储、平台适配等机制设计）。两者不重复描述同一内容，交叉处以编号引用。

---



## 3 模块功能与调用设计

> 本章回答模块如何承载功能、模块之间如何调用，以及各模块持有什么状态。第 3.1 节给出功能总表，第 3.2 节给出叶子级调用关系，第 3.3 节给出模块级状态与数据摘要。

### 3.1 模块—子模块—功能一览表

> **口径**（落实甲方附件 2"模块与功能是多对多"的结论）：模块按职责/领域划分，一个模块承载多个功能；一个业务功能可跨多个模块实现（如"新建 Rig"横跨 `M01 界面 → M02 Host → M05 Data → M06 审计`）。因此 **FN 编号按模块归属，算法只写本模块职责内的步骤，跨模块一律写"调用 XX 模块接口"**（禁则 3）。

| 模块 | 子模块 | 功能编号 | 功能名称 | 算法/状态 |
|---|---|---|---|---|
| **M01 Desktop**（交互层） | M01.01 主壳与导航 | FN-01-01 | 页面装载与导航可用性渲染 | ALG-01-01 · 冻结 |
| | M01.08 全局状态区 | FN-01-02 | 全局状态区四态渲染 | 草案（引用界面设计 7.12.2） |
| | M01.02 对象树与上下文 | FN-01-03 | 对象树选中联动与右键命令 | 草案 |
| | M01.03 页面模块集 | FN-01-04 | 页面生命周期（进入/离开/守护） | 草案 |
| | M01.04 通用组件 | FN-01-05 | 表格虚拟化与增量刷新 | ALG-01-05 · 冻结 |
| | M01.04 | FN-01-06 | 字段七态渲染 | ALG-01-06 · 冻结 |
| | M01.05 布局与自适应 | FN-01-07 | 断点重排与 DPI 缩放 | ALG-01-07 · 冻结 |
| | M01.06 多语言 | FN-01-08 | 语言包装载、切换与回退 | ALG-01-08 · 冻结 |
| | M01.07 展示模型与命令绑定 | FN-01-09 | 命令绑定与结果分发 | ALG-01-09 · 冻结 |
| | M01.07 | FN-01-10 | 长任务进度、取消与终态 | 草案 |
| **M02 Host**（裁决层） | M02.01 领域对象 | FN-02-01 | 对象名称校验与唯一性（Rig/Config/Test） | ALG-02-01 · 冻结 |
| | M02.02 规则与命令门禁 | FN-02-02 | 命令门禁五维判定 | ALG-02-02 · 草案（GT 待取证） |
| | M02.03 状态机 | FN-02-03 | 连接/运行/数据三态迁移 | ALG-02-03 · 草案（待联机） |
| | M02.04 命令调度 | FN-02-04 | 幂等校验与"结果未知"处置 | ALG-02-04 · 冻结 |
| | M02.05 验证与发布 | FN-02-05 | 发布前验证与发布范围控制 | ALG-02-05 · 草案 |
| | M02.06 审计关联 | FN-02-06 | 业务审计链生成（交 M06 写入） | 草案 |
| **M03 Gateway**（设备接入） | M03.01 通信平面适配 | FN-03-01 | 多网卡选路与 UDP 广播收发 | ALG-03-01 · 草案（E-03 部分） |
| | M03.02 传输/协议/会话 | FN-03-02 | 设备发现与端口协商 | ALG-03-02 · **预留**（TBD-009） |
| | M03.03 设备模型与状态同步 | FN-03-03 | 状态镜像与数据时效标记 | 预留 |
| | M03.04 版本化适配器 | FN-03-04 | 协议版本识别与适配选择 | 预留 |
| | M03.05 诊断与回放 | FN-03-05 | 抓包、通信日志与回放 | 草案 |
| **M04 DAQ**（数据会话） | M04.01 通道与隔离 | FN-04-01 | 采集组与通道绑定 | 草案 |
| | M04.02 流控与缓冲 | FN-04-02 | 背压与优先级调度 | ALG-04-02 · 冻结 |
| | M04.03 落盘与完整性 | FN-04-03 | 分段落盘与完整性标记 | ALG-04-03 · 冻结 |
| **M05 Data**（数据访问） | M05.01 访问与事务 | FN-05-01 | 分页查询与索引使用 | ALG-05-01 · 冻结 |
| | M05.01 | FN-05-02 | 乐观并发（revision）与事务边界 | 草案 |
| | M05.02 迁移适配 | FN-05-03 | 分类型迁移与三级差异报告 | ALG-05-03 · 草案 |
| | M05.03 导出调度 | FN-05-04 | 导出任务调度与插件隔离 | ALG-05-04 · 冻结 |
| | M05.04 一致性校验 | FN-05-05 | 对象级一致性校验与差异报告 | ALG-05-05 · 冻结 |
| **M06 Platform**（平台服务） | M06.01 身份与权限 | FN-06-01 | 登录、令牌与登出 | ALG-06-01 · 冻结（矩阵待 AQ-10） |
| | M06.01 | FN-06-02 | 执行时权限判定 | ALG-06-02 · 冻结 |
| | M06.02 审计与合规 | FN-06-03 | 审计留存、检索与导出 | 草案（留存期待 AQ-08） |
| | M06.03 配置与语言包 | FN-06-04 | 受控配置分发与版本回退 | ALG-06-04 · 冻结 |
| | M06.04 组件清单与诊断 | FN-06-05 | 组件哈希清单与诊断包生成 | 草案 |
| **M07 支撑程序** | M07.01 仿真器 | FN-07-01 | 仿真响应与故障注入 | 草案 |
| | M07.02 导出工作进程 | FN-07-02 | 大数据量导出执行 | 草案 |
| | M07.03 设备启动服务 | FN-07-03 | DHCP/TFTP/HTTP 引导与镜像分发 | 草案 |
| | M07.04 备份与维护 | FN-07-04 | 备份计划、执行与恢复 | ALG-07-04 · 冻结 |
| **M08 公共基础** | M08.01 异常与错误码 | FN-08-01 | 错误码映射与文案合成 | ALG-08-01 · 冻结 |
| | M08.02 参数校验 | FN-08-02 | 统一入参校验 | ALG-08-02 · 冻结 |
| | M08.03 响应封套与分页 | FN-08-03 | 响应封套、分页与字段错误 | 冻结（引用 IDD） |
| | M08.04 日志与关联 ID | FN-08-04 | 结构化日志、关联 ID 贯穿 | 冻结 |

**统计**：8 个模块、38 个子模块、**42 个功能**；已编写算法 **25 条**（覆盖 P0 离线可判定功能），剩余 17 条按 4.2 台账滚动展开。


### 3.2 模块调用详细关系图（到叶子模块，含上下游）

**图例**：`→` 调用/数据流；`⇢` 事件回传；`⇢` 上下位；`══` 横切依赖（公共库）；`[L]` 叶子模块（无下级）。

```text
【用户】
  │
  ▼
M01 Desktop 交互层
├─ M01.01 主壳与导航 ─────────────┐
├─ M01.02 对象树与上下文 ─────────┤
├─ M01.03 页面模块集[L]（52 界面）┤  ← 全部只发类型化命令
├─ M01.04 通用组件[L] ────────────┤
├─ M01.05 布局与自适应[L] ────────┤
├─ M01.06 多语言[L] ──────────────┤
├─ M01.07 展示模型与命令绑定[L] ──┤
└─ M01.08 全局状态区[L] ──────────┘
  │ CMD.*（封套：command_id/request_id/payload_hash/correlation_id/session）
  ▼
M02 Host 业务裁决（唯一裁决点）
├─ M02.01 领域对象[L] ──────────── 对象模型与不变式
├─ M02.02 规则与门禁[L] ────────── 五维矩阵判定
├─ M02.03 状态机[L] ────────────── 连接/运行/数据三态
├─ M02.04 命令调度[L] ──────────── 幂等/超时/结果未知
├─ M02.05 验证与发布[L]
└─ M02.06 审计关联[L]
  │            │              │               │
  ▼            ▼              ▼               ▼
M03 Gateway   M04 DAQ        M05 Data        M06 Platform
├ 03.01 平面适配[L]   ├ 04.01 通道绑定[L]   ├ 05.01 访问事务[L]   ├ 06.01 身份权限[L]
├ 03.02 发现协商[L]   ├ 04.02 流控背压[L]   ├ 05.02 迁移适配[L]   ├ 06.02 审计合规[L]
├ 03.03 状态同步[L]   └ 04.03 落盘完整[L]   ├ 05.03 导出调度[L]   ├ 06.03 配置语言包[L]
├ 03.04 版本适配[L]                        └ 05.04 一致性[L]      └ 06.04 组件诊断[L]
└ 03.05 诊断回放[L]
  │                    │                      │
  ▼                    ▼                      ▼
RTFE 实时机        采样文件（.dat/.session）  PostgreSQL（中央）/ SQLite（本地）/ 受控文件
  │
  ▼
下位：SCU/ACU · SMC · I/O 模块（原有实时与安全职责，不在本项目设计范围）

M07 支撑程序（旁路辅助，不参与业务主链）
├ 07.01 RTFE 仿真器[L] ⇢ M03（替代真实设备）
├ 07.02 导出工作进程[L] ⇢ M05.03（受其调度）
├ 07.03 启动服务[L]（DHCP/TFTP/HTTP，独立）
└ 07.04 备份维护[L] ⇢ M05（读写受控文件）

M08 公共基础（横切，被全部模块依赖）
├ 08.01 异常与错误码[L]  ├ 08.02 参数校验[L]
└ 08.03 响应封套[L]      └ 08.04 日志与关联 ID[L]
```

**调用矩阵（上游 → 下游；√ = 允许直接调用，— = 禁止）**

| 上游 \ 下游 | M01 | M02 | M03 | M04 | M05 | M06 | M07 | M08 |
|---|---|---|---|---|---|---|---|---|
| M01 Desktop | — | √ | — | — | — | — | — | √ |
| M02 Host | ⇢（仅事件） | — | √ | √ | √ | √ | — | √ |
| M03 Gateway | — | ⇢（仅事件） | — | — | — | — | — | √ |
| M04 DAQ | — | ⇢（仅事件） | — | — | — | — | — | √ |
| M05 Data | — | ⇢（仅事件） | — | — | — | — | — | √ |
| M06 Platform | — | — | — | — | — | — | — | √ |
| M07 支撑 | — | — | √（仿真器/回放） | — | √（导出/备份） | — | √（内部） | √ |
| M08 公共 | — | — | — | — | — | — | — | — |

**读法**：① 只有 M02 能向下调用业务模块；② 下游回传一律走事件（`EVT.*`），不得直接回调上游；③ M01 与 M03/M04/M05/M06 之间**无任何直连**（DP-07）；④ M07 只被 M02/M05 按需调用，不参与主链；⑤ M08 不被任何模块反向依赖。

**上下游依赖清单（每个叶子模块的"上游调用者 / 下游依赖"）**

| 叶子模块 | 上游调用者 | 下游依赖 | 失败影响面 |
|---|---|---|---|
| M01.03 页面模块集 | 用户 | M01.07 → M02（命令） | 单页不可用，不影响业务 |
| M02.02 规则与门禁 | M01.07、M07 | M02.01/03、M06.01 | 全部命令被阻断（关键叶子） |
| M02.04 命令调度 | M01.07 | M03/M04/M05/M06 | 命令无法下发（关键叶子） |
| M03.02 发现与协商 | M02.04 | 网络栈（平台层） | 无法连机（离线功能不受影响） |
| M04.02 流控背压 | M02.04 | M04.03 | 采样丢帧（运行态） |
| M04.03 落盘完整 | M04.02 | 文件系统 | 数据不可信（运行态） |
| M05.01 访问事务 | M02.04、M05.02 | PostgreSQL/SQLite | 业务读写失败 |
| M05.03 导出调度 | M02.04 | M07.02、文件系统 | 导出失败，业务数据不受损 |
| M06.01 身份权限 | M02.02、M02.04 | 用户库、审计 | 无法登录（全局） |
| M06.03 配置语言包 | M01.06、M02 | 文件系统 | 语言/配置回退基线 |

---


### 3.3 模块级数据与状态

| 模块 | 持有状态 | 持久化 | 一致性要求 |
|---|---|---|---|
| M02 Host | 三态状态机、命令幂等表、门禁快照 | 幂等表（库/内存 + TTL） | 状态以设备回读为准；幂等不丢 |
| M03 Gateway | 会话（`device_session_id`、packet count） | 否（重启重建） | 每连接独立计数空间 |
| M04 DAQ | 队列、段清单、缺口区间 | 采样文件 + manifest | 段哈希可校验；缺口可定位 |
| M05 Data | 事务、游标、导出任务 | PostgreSQL/SQLite + 文件 | revision 乐观锁；单写者 |
| M06 Platform | 会话、权限矩阵版本、配置版本 | 用户库 + 配置库 | 矩阵热更新版本一致 |
| M08 公共 | 码表、字段字典 | 随包（只读） | 版本与契约一致 |

## 4 功能算法与验证

> 本章给出模块功能的可实现算法、验证约束和展开台账。未完成实机取证的部分保留为草案或预留项，不将设计假设写成已验证结论。

### 4.1 模块功能详细算法

> 每条算法按 2.2 的 12 字段编写；跨模块调用只写接口名，不写对方内部实现。`ALG-*` 与 `FN-*` 一一对应，编号见 4.1。

#### 4.1.1 M01 Desktop（交互层）

**ALG-01-01｜FN-01-01 页面装载与导航可用性渲染**

- 【功能简述】用户点击导航项或在页面间跳转时，判定可用性、装载目标页面并渲染首屏。
- 【输入】`navItemId`（string，必填，须在页面注册表中）；`context{rigId, configId, testId}`（可空，来自对象树/状态区）；`locale`（string，来自语言服务）。
- 【输出】正常：页面实例（复用或新建）+ `pageState{loaded, skeleton, firstPageRows}`；异常：`{reasonCode, reasonTextKey}`（导航禁用原因）。
- 【前置条件】会话有效；主壳已初始化；页面注册表已加载。
- 【后置条件】成功：目标页面成为活动页，导航高亮，首屏数据就绪；失败：停留原页面，导航项显示原因（不隐藏）。
- 【算法步骤】
  1. 校验 `navItemId` 在页面注册表中存在且属于当前视图模式（工程师/操作员）；不存在 → 记 `EVT.UI.PageUnknown` 并终止。
  2. 调用 Host 查询可用性：`Q.PAGE.Availability{navItemId, context}`，返回 `allow / deny + reasonCode + 缺失前置清单`。
  3. 若 deny → 渲染禁用态（颜色 + 图标 + 文字原因），悬停显示修复建议，**不跳转**，终止。
  4. 若已有该页面实例且 `context` 未变化 → 复用实例（保留未保存输入与滚动位置），仅刷新可用性，终止。
  5. `context` 变化（如切换测试）→ 检查页面脏状态：脏 → 提示"保存/放弃/取消"；取消 → 终止。
  6. 新建或切换页面：注入 ViewModel、`locale`、`context`；调用 `page.onEnter()`（生命周期见 FN-01-04）。
  7. 首屏数据异步拉取（默认分页 50，`Q.<域>.List`）→ 期间渲染骨架屏 → 完成后增量替换（不清空骨架区域以免闪烁）。
  8. 记录导航轨迹（本地环形缓冲，供诊断包采集）。
- 【分支与异常】
  - 页面未注册 / 版本不匹配 → `EVT.UI.PageUnknown` + 提示"页面不可用（版本不符）"，不崩溃；
  - 可用性查询超时（>3 s）→ 按 deny 处理，原因"无法确认前置条件，请重试"；
  - 首屏数据失败 → 页面可用但显示空态 + 行内错误条 + 重试；**不阻断页面**；
  - 资源键缺失 → 显示键名并写诊断（见 ALG-01-08）；
  - 页面构造抛异常 → 页面级错误边界捕获，壳层与导航保持可用。
- 【性能与约束】热态装载 ≤300 ms、冷态 ≤800 ms；首屏数据 ≤200 ms（P95）；同一页面单实例复用；GUI 线程零阻塞（取数走异步）。
- 【伪代码】
```text
FUNCTION navigate(navItemId, context, locale):
    IF NOT registry.contains(navItemId): log(EVT.UI.PageUnknown); RETURN FAIL("PAGE_UNKNOWN")
    gate = host.queryPageAvailability(navItemId, context)   // 3s timeout
    IF gate.timeout: RETURN DENY("GATE_TIMEOUT")
    IF NOT gate.allow: renderDisabled(navItemId, gate.reasonCode); RETURN DENY(gate.reasonCode)
    page = pool.find(navItemId)
    IF page != null AND page.context == context:
        page.refreshAvailability(gate); RETURN OK(page)
    IF page != null AND page.isDirty():
        choice = ask("保存 / 放弃 / 取消")
        IF choice == 取消: RETURN CANCEL
        IF choice == 保存: savePage(page)
    page = pool.createOrReset(navItemId, context, locale)
    page.onEnter(); renderSkeleton(page)
    ASYNC: rows = host.query(page.firstPageQuery, limit=50)
           ON SUCCESS: page.fillRows(rows)
           ON FAIL: page.showInlineError(); // 不阻断
    trace(navItemId)
    RETURN OK(page)
```
- 【验证】用例 `UI-NAV-01—06`（正常/无权限/超时/脏页/首屏失败/页面异常）；判据 `AC-PERF-02`。
- 【状态】自主设计 · 已确认（界面结构已采） · 冻结 · 条件不足（可用性矩阵待联机补全）。

**ALG-01-05｜FN-01-05 表格虚拟化与增量刷新**

- 【功能简述】在 1 万行量级下保持 30 fps 滚动，且只重绘变化行。
- 【输入】`total`（int）；`viewport{scrollTop, height}`；`columnSpec[]`；`sortKey/filter`；`dataVersion`。
- 【输出】可见行渲染集（含缓冲行）+ 滚动位置 + 选中集；异常：行内错误标记。
- 【前置条件】模型已绑定；列规格合法。
- 【后置条件】视图与模型版本一致；滚动位置可恢复。
- 【算法步骤】
  1. 取行高 `rowH`（统一 28 logical px；变高行按高度缓存表）；计算可见区间 `first = floor(scrollTop/rowH) − 5`，`last = first + ceil(height/rowH) + 10`，边界裁剪。
  2. 已加载行数 `loaded`；若 `last / total > 0.8` 且未全量加载 → 触发下一页拉取（每页 ≤500 行，异步，防抖 100 ms）。
  3. 模型重建仅在 `dataVersion` 变化时发生；**滚动只改视图偏移**，不重建模型。
  4. 增量刷新：按行键比对 `dataVersion`，仅提交变更行（`dataChanged(first,last)`），未变更行不重绘。
  5. 排序/筛选下推到 Data 侧（`Q.<域>.List{sort, filter, page}`），内存中不排序 10 万行。
  6. 滚动停止 120 ms 后持久化滚动位置与列宽（按视图记忆）。
  7. 选中集与模型行键绑定（非行号），数据刷新后保持选中语义。
- 【分支与异常】
  - 分页失败 → 保留已加载行 + 顶部错误条 + 重试按钮（不清空）；
  - 行被并发删除 → 该行置"已删除"占位，一次刷新后移除，选中项提示"对象已被删除"；
  - 列宽总和超出视口 → 横向滚动，关键列（名称/状态）固定左侧；
  - 空集 → 空态插图 + 主操作按钮（如"新建"），不显示空表格。
- 【性能与约束】1 万行滚动 ≥30 fps；内存增量 ≤50 MB；单次拉取 ≤500 行；GUI 线程零阻塞。
- 【伪代码】
```text
FUNCTION onScroll(scrollTop, height):
    first = clamp(floor(scrollTop/rowH) - 5, 0, total-1)
    last  = clamp(first + ceil(height/rowH) + 10, 0, total-1)
    IF last > 0.8 * loaded AND loaded < total AND NOT loading:
        ASYNC loadPage(nextPage)      // 500 rows
    renderRange(first, last)          // 只改视图偏移 + 重绘可见行
FUNCTION onDataChanged(rows):
    FOR each r IN rows:
        IF model.versionOf(r.key) != r.version: emit dataChanged(r)
    loaded = model.count(); scrollTo(savedPosition)
```
- 【验证】`AC-PERF-03`（1 万行 ≥30 fps）；用例 `UI-TBL-01—05`。
- 【状态】自主设计 · 已确认 · 冻结 · 已验证（离线）。

**ALG-01-06｜FN-01-06 字段七态渲染**

- 【功能简述】把字段的业务状态渲染为"颜色 + 图标/边框 + 文字"三要素，保证灰度与 RTL 下仍可区分。
- 【输入】`field{value, required, readOnly, inherited, dirty, invalidCode, saved}`。
- 【输出】`visualState ∈ {INVALID, DIRTY, REQUIRED_EMPTY, READONLY, INHERITED, DEFAULT, UNSAVED}` + 提示文案键。
- 【前置条件】字段已注册（含资源键）；样式令牌已加载。
- 【后置条件】字段视觉与业务状态一致；提示与错误码绑定。
- 【算法步骤】
  1. 按**优先级**判定：`invalidCode 非空` → INVALID；`dirty` → DIRTY；`required 且空` → REQUIRED_EMPTY；`readOnly` → READONLY；`inherited` → INHERITED；`value == default` → DEFAULT；否则 UNSAVED。
  2. 每态映射三元组（颜色令牌 / 图标或边框样式 / 文案键），从主题令牌表取，不在页面内写死。
  3. INVALID 态绑定 Host 返回的 `field_errors[]`（错误码 → 文案键），焦点离开时展示原因。
  4. 组合态（如只读且无效）以只读为外观、以"来源无效"为提示，避免出现"可编辑但报错"的矛盾。
  5. 高对比/灰度/RTL 模式：颜色削弱为辅助，图标与文字为主（转换由主题层统一处理）。
- 【分支与异常】资源键缺失 → 显示键名 + 诊断；状态缺失（未知）→ 按 UNSAVED 渲染并记诊断；同一字段多次错误 → 只显示首条 + 计数。
- 【性能与约束】单字段 ≤1 ms；整页重绘 ≤16 ms（60 fps 预算）。
- 【伪代码】
```text
FUNCTION renderField(f):
    state = pick(f, [INVALID if f.invalidCode, DIRTY if f.dirty,
                     REQUIRED_EMPTY if f.required && isEmpty(f.value),
                     READONLY if f.readOnly, INHERITED if f.inherited,
                     DEFAULT if f.value == f.defaultValue, UNSAVED])
    t = theme.tokens(state)                        // 颜色 + 图标/边框 + 文案键
    paint(f, t.color, t.iconOrBorder, tr(t.textKey))
    IF state == INVALID: tooltip(f, tr(f.invalidCode) + firstOnly(f.errors))
```
- 【验证】`AC-UI-10`（七态在灰度/RTL 下可区分）；用例 `UI-FLD-01—07`（每态一条）。
- 【状态】自主设计 · 已确认 · 冻结 · 已验证（离线）。

**ALG-01-07｜FN-01-07 断点重排与 DPI 缩放**

- 【功能简述】按窗口尺寸与 DPI 选择布局档位与尺寸令牌，保证 1280×1024 起可用、100%—150% DPI 必保。
- 【输入】`available{width, height}`（logical）、`dpiScale`、`splitterState`、`minSize`。
- 【输出】布局档位 `L/M/S/DEGRADED` + 生效令牌集 + 压缩动作序列。
- 【前置条件】令牌表已加载；窗口已创建。
- 【后置条件】布局与档位一致；关键区域未被压缩。
- 【算法步骤】
  1. 物理像素 ÷ `dpiScale` → 逻辑可用尺寸。
  2. 档位判定：`≥1600` → L（三栏）；`1360—1599` → M（详情折叠）；`1280—1359` → S（导航窄栏 + 详情抽屉）；`<1280` → DEGRADED（可滚动，提示"非推荐分辨率"）。
  3. 取令牌：间距/行高/图标/热区/顶栏与状态栏高度 × `dpiScale`（图标按档位栅格化，禁止缩放截图）。
  4. 按**固定压缩顺序**应用：详情区 → 任务区 → 导航列宽；**顶栏关键状态、严重告警入口、Stop/Shutdown 入口永不压缩**。
  5. 恢复 splitter 宽度：若恢复值导致内容区 < 最小值 → 按压缩顺序回裁。
  6. 合并 resize 事件（60 ms 防抖）后一次性重排，避免抖动。
- 【分支与异常】`dpiScale` 非法（≤0）→ 按 1.0 处理并记诊断；令牌缺失 → 用基线条目 + 诊断；窗口小于最小尺寸 → 出现滚动条（不裁切关键区）；多显示器跨屏 → 以所在屏 DPI 重算。
- 【性能与约束】单次重排 ≤100 ms；100/125/150 必保、200% 兼容；RTL 下整体镜像（技术字段与曲线不镜像）。
- 【伪代码】
```text
FUNCTION onResize(w, h, dpi):
    avail = {w / dpi, h / dpi}
    tier = (avail.w >= 1600) ? L : (avail.w >= 1360) ? M : (avail.w >= 1280) ? S : DEGRADED
    tokens = tokenTable(tier) * dpi
    apply(tokens)                                  // 尺寸令牌，无绝对坐标
    FOR step IN compressOrder(tier): applyCompress(step)   // 详情→任务→导航
    protect(["topbar.status", "alert.entry", "run.stop", "run.shutdown"])
    restoreSplitter(clampToMin(state))
```
- 【验证】`AC-UI-43`；用例 `UI-LAY-01—12`（4 档位 × 3 DPI）；判据 `AC-PERF-02`。
- 【状态】自主设计 · 已确认（基线数值部分待批准） · 冻结 · 已验证（Windows 侧）。

**ALG-01-08｜FN-01-08 语言包装载、切换与回退**

- 【功能简述】实现"新增语言不改源码、不重编译、不重装"：语言包为纯数据，运行时装载并热切换。
- 【输入】`locale`（BCP-47）、`langRoot`（程序目录 `lang/`，只读时回落用户目录）、`baseline = zh-CN`。
- 【输出】`{activeLocale, missingKeys[], fallbackUsed}`；异常：包非法原因。
- 【前置条件】语言根目录可读；基线语言包存在。
- 【后置条件】界面文案全部来自当前语言包或基线；业务状态未改变。
- 【算法步骤】
  1. 扫描 `lang/*/manifest.json`，读取 `locale / name / version / entryCount / hash / minAppVersion`。
  2. 校验：JSON 合法、`locale` 唯一、`minAppVersion ≤ 当前版本`、`entryCount` 与文件实际一致、键符合 `^[A-Za-z0-9_.]+$`；不合法 → 标记"不可用"并给出原因（不崩溃、不静默忽略）。
  3. 装载目标语言键值映射；**以基线语言补全缺失键**（合并而非替换）。
  4. 冻结当前界面快照（保证切换原子性）→ 应用新映射 → 发 `EVT.UI.LocaleChanged{locale}`。
  5. 各页面按资源键重新取文案并重绘；**不重建页面、不清空未保存输入、不重置连接与运行态、不中断后台任务**。
  6. 更新术语字典（TermDictionary）与单位格式（UnitFormatter）。
  7. 持久化用户语言偏好（非业务数据）；失败时回默认但不阻断。
- 【分支与异常】包非法 → 拒绝切换，保留当前语言 + 提示原因；缺键 → 回退基线 → 再缺显示键名 + 诊断计数；装载中再次切换 → 队列化，最后一次生效；目录不可写 → 只读运行（禁止导入新包并提示）；RTL 语言 → 同步切换方向（技术字段局部 LTR）。
- 【性能与约束】切换 ≤500 ms；**语言包为纯数据，禁止脚本/可执行内容**（安全）；二进制哈希不变（零编译）；包大小 ≤5 MB/语言。
- 【伪代码】
```text
FUNCTION switchLocale(locale):
    pack = scan(langRoot).find(locale)
    IF pack == null OR NOT validate(pack, appVersion): RETURN FAIL("PACK_INVALID")
    target = parse(pack); baseline = parse(langRoot + "/zh-CN")
    merged = baseline.overrideBy(target); missing = diff(target, baseline).keys
    snapshot = ui.freeze()                       // 原子切换
    languageService.apply(merged)
    emit(EVT.UI.LocaleChanged, {locale, missingCount: missing.size})
    pages.forEach(p -> p.retranslate())          // 不重建、不清输入
    terms.reload(locale); units.setLocale(locale); savePreference(locale)
    RETURN OK({activeLocale: locale, missingKeys: missing})
```
- 【验证】`AC-I18N-01—05`（伪语言包零硬编码 / 第三方包零编译 / 缺键回退 / 热切换不重置 / RTL）；用例 `UI-I18N-01—06`。
- 【状态】自主设计 · 已确认 · 冻结 · 条件不足（RTL 与第三方包待实测）。

**ALG-01-09｜FN-01-09 命令绑定与结果分发**

- 【功能简述】界面所有动作的统一出口：封装五标识、发送命令、按五态分发结果，杜绝"点击即成功"。
- 【输入】`commandId`、`params`、`context`、`idempotencyKey`（可选，非幂等命令强制）。
- 【输出】`{status ∈ completed|rejected|conflict|unavailable|unknown, data, errorCode, messageKey, fieldErrors[]}`。
- 【前置条件】会话有效；命令在命令表注册；契约客户端可用。
- 【后置条件】界面状态与结果一致；提交按钮恢复；未知态提供核对入口。
- 【算法步骤】
  1. 查命令表取元数据（是否幂等、超时值、危险级、成功提示键）。
  2. 生成 `request_id`（UUIDv7）、`correlation_id`（会话前缀 + 递增）、`payload_hash`（参数规范化 → SHA-256）。
  3. 组装封套 `{command_id, request_id, payload_hash, correlation_id, user_session_id, payload}` → `IContractClient.send()`。
  4. 本地立即置"执行中"：禁用触发控件（防重复提交），显示忙碌态（>300 ms 才显示，避免闪烁）。
  5. 等待结果（超时取命令表值，默认 5 s）；期间事件 `EVT.*` 可先行更新相关区域。
  6. 五态分发：`completed` → 刷新受影响对象 + 成功提示；`rejected/conflict` → 字段错误定位到控件 + 保留输入；`unavailable` → 置禁用 + 原因；`unknown` → 显示"结果未知"条 + "查询核对"按钮（调查询命令），**禁止重放**。
  7. 按 `request_id` 去重（重复结果只处理一次）；写本地命令轨迹（供诊断包）。
- 【分支与异常】契约客户端不可用 → 本地合成 `unavailable`（不假成功）；参数序列化失败 → `rejected("PARAM_INVALID")`；重复 `request_id` → 忽略并记录；结果与事件冲突 → 以命令结果为准并记异常。
- 【性能与约束】GUI 线程零阻塞；封套开销 ≤1 ms；单命令超时可覆盖；高峰期合并同类查询（防抖 100 ms）。
- 【伪代码】
```text
FUNCTION send(commandId, params, context, idemKey):
    meta = commandTable.get(commandId)
    IF meta == null: RETURN FAIL("CMD_UNKNOWN")
    rid = uuidv7(); cid = session.next(); ph = sha256(normalize(params))
    setBusy(ui.of(commandId), true, delay=300ms)
    result = client.send({command_id, request_id: rid, payload_hash: ph,
                          correlation_id: cid, user_session_id: ctx.session, payload: params},
                         timeout = meta.timeout)
    setBusy(ui.of(commandId), false)
    SWITCH result.status:
      completed:   refreshAffected(result.data); toast(meta.successKey)
      rejected:    markFields(result.fieldErrors); keepInput(); toast(result.messageKey)
      conflict:    showConflict(result.messageKey)
      unavailable: disableWithReason(commandId, result.messageKey)
      unknown:     showUnknownBar(rid, queryCmd = meta.verifyQuery)   // 不重放
    trace(commandId, rid, result.status)
    RETURN result
```
- 【验证】`AC-BENCH-02`（不假成功）；用例 `UI-CMD-01—08`（五态 + 重复提交 + 客户端不可用）。
- 【状态】自主设计 · 已确认 · 冻结 · 已验证（离线 Mock）。

#### 4.1.2 M02 Host（业务裁决层）

**ALG-02-01｜FN-02-01 对象名称校验与唯一性**

- 【功能简述】Rig / Configuration / Test 创建与改名时的名称规范化、合法性校验与唯一性保证（差异项 `DEN-UI-01/02` 的新版规则）。
- 【输入】`name`（string，必填）；`objectType ∈ {RIG, CONFIG, TEST}`；`parentId`（CONFIG/TEST 必填）；`userId`。
- 【输出】成功：`{objectId, name(规范化后), revision}`；失败：`{status, error_code, field_errors[{field:"name", code}]}`。
- 【前置条件】会话有效；具创建/修改权限；数据源可用。
- 【后置条件】成功：对象落库 + 审计；失败：**无任何写入**（事务回滚）。
- 【算法步骤】
  1. 存在性与类型校验（`name` 非 null、`objectType` 合法、父对象存在）。
  2. 规范化：Unicode NFC、去除首尾空白、内部连续空白压为单空格。
  3. 长度校验：按**字符数** 1—64（非字节），超限 → `NAME_TOO_LONG`。
  4. 字符集校验：拒绝控制字符（U+0000—U+001F、U+007F）与路径保留字符 `\ / : * ? " < > |`，拒绝 → `NAME_ILLEGAL_CHAR`。
  5. 全空白 → `NAME_EMPTY`。
  6. 唯一性：`Q.CAT.NameExists{scope: objectType + parentId, name, caseInsensitive=true, includeDeleted=false}`；存在 → `NAME_DUPLICATE`。
  7. 生成稳定 ID（UUIDv7）；开启事务写入（依赖 DB 唯一索引 `(parent_id, lower(name))` 兜底并发）。
  8. 提交事务 → 组装审计记录交 `M02.06` → 返回。
- 【分支与异常】
  - 参数缺失/类型错 → `PARAM_INVALID`；无权限 → `AUTH.DENIED`；
  - 并发同名（唯一索引冲突）→ 捕获冲突 → `NAME_DUPLICATE`（不重试写入）；
  - 存储不可用 → `DATA.UNAVAILABLE`；事务超时 → `RESULT.UNKNOWN`（界面查询核对，不重放）；
  - 审计写入失败 → 业务成功，返回 `auditWarn=true`（界面提示"成功但审计失败"）。
- 【性能与约束】≤200 ms（P95）；名称字段最大 64 字符；唯一性以数据库索引为准（应用层不做全局锁）；单对象并发创建上限由连接池决定。
- 【伪代码】
```text
FUNCTION validateName(name, type, parentId, user):
    IF name == null OR NOT validType(type): RETURN FAIL("PARAM_INVALID")
    n = normalize(name)                                  // NFC + trim + 单空白
    IF length(n) < 1: RETURN FAIL("NAME_EMPTY")
    IF length(n) > 64: RETURN FAIL("NAME_TOO_LONG")
    IF hasIllegalChar(n): RETURN FAIL("NAME_ILLEGAL_CHAR")
    IF data.exists(type, parentId, n, caseInsensitive=true): RETURN FAIL("NAME_DUPLICATE")
    BEGIN TRANSACTION
        id = uuidv7(); insert(type, {id, parentId, name: n, revision: 1})
    COMMIT                                              // 唯一索引兜底
    audit.async(user, "CREATE", type, id)
    RETURN OK({objectId: id, name: n, revision: 1})
CATCH UniqueViolation: RETURN FAIL("NAME_DUPLICATE")
CATCH Timeout:         RETURN FAIL("RESULT.UNKNOWN")
```
- 【验证】样板 §7 用例 `NR-01—NR-18`；判据 `AC-BENCH-02`。
- 【状态】混合（原版兼容 + 收紧） · 已确认（`E-02` 实测原版行为） · 冻结 · 已验证（离线）。

**ALG-02-02｜FN-02-02 命令门禁五维判定**

- **【功能简述】** 任何业务命令下发前的唯一许可判定：连接态 × 运行态 × 数据态 × 权限 × 安全上下文。
- **【输入】**`commandId`；`target{objectType, objectId}`；`connState`；`runState`；`dataState`；`permCtx{userId, roles}`；`safetyCtx{failsafe, interlock}`。
- **【输出】**`{allow: bool, reasonCode, reasonTextKey, missing[]}`（`missing` = 未满足的前置清单，用于界面显示修复建议）。
- **【前置条件】** 命令元数据已注册（所需状态、权限点、危险级）。
- **【后置条件】** 判定快照入审计（命令、五维取值、结论）；不改变任何业务状态。
- **【算法步骤】**
  1. 取命令元数据；元数据缺失 → **默认拒绝**（fail-closed），`reasonCode=CMD_UNREGISTERED`。
  2. 安全维度优先：`failsafe=true` 且命令不在 Failsafe 允许集 → deny，`SAFE_FAILSAFE`；`interlock` 断开且命令属危险类 → deny，`SAFE_INTERLOCK`。
  3. 连接维度：命令要求 `Online` 而当前为 `Offline/Connecting/Degraded/Disconnected` → deny，`CONN_NOT_ONLINE`（Degraded 时附"降级"说明）。
  4. 运行维度：命令要求 `Off` 而当前为 `Active/Hold` → deny，`RUN_NOT_IDLE`；要求 `Ready` 而当前 `Unknown` → deny，`RUN_UNKNOWN`。
  5. 数据维度：命令依赖当前数据而 `dataState=Stale/Unavailable/Inconsistent` → deny，`DATA_STALE`。
  6. 权限维度：`permCtx` 是否含命令所需权限点 → deny，`AUTH_DENIED`（**不做**"界面已灰化就跳过"的短路）。
  7. 全部满足 → allow（`missing` 为空）；返回并写判定快照。
- **【分支与异常】** 权限服务不可用 → deny（fail-closed）；状态为 `Unknown` → 一律 deny 并提示"状态未知，请核对"；同一命令多原因 → 只返回**最高优先级**原因（安全 > 连接 > 运行 > 数据 > 权限），其余入 `missing`。
- **【性能与约束】** ≤5 ms（全内存判定）；门禁矩阵热更新即时生效；单次判定不产生 IO。
- **【伪代码】**
```text
FUNCTION gate(commandId, target, s):
    meta = commandMeta.get(commandId)
    IF meta == null: RETURN DENY("CMD_UNREGISTERED")
    missing = []
    IF s.failsafe AND NOT meta.allowedInFailsafe: RETURN DENY("SAFE_FAILSAFE")
    IF s.interlock == OPEN AND meta.dangerous:     RETURN DENY("SAFE_INTERLOCK")
    IF meta.needConn AND s.conn != Online:  missing += "CONN_NOT_ONLINE"
    IF meta.needRun  AND s.run  NOT IN meta.runSet: missing += "RUN_NOT_" + s.run
    IF meta.needData AND s.data NOT IN [Current]:   missing += "DATA_" + s.data
    IF NOT perm.has(s.perm.user, s.perm.roles, meta.permission): missing += "AUTH_DENIED"
    IF missing.isEmpty: audit.snapshot(commandId, s); RETURN ALLOW
    RETURN DENY(priorityOf(missing), rest = missing)
```
- **【验证】** 用例 `GT-01—GT-09`（逐门禁一条）；判据 `AC-BENCH-02`；矩阵条目见附件 C。
- **【状态】** 自主设计 · 较强推断（GT 语义待 DSGAP TG-02 取证） · 草案 · 条件不足。

**ALG-02-03｜FN-02-03 连接/运行/数据三态迁移**

- **【功能简述】** 三态独立演进、组合授权；禁止未定义迁移被静默忽略。
- **【输入】**`event`（`CONNECT_OK / DISCONNECTED / START / HOLD / CONTINUE / STOP / SHUTDOWN / FAILSAFE_ENTER / FAILSAFE_EXIT / DATA_STALE / DATA_RECOVER`）；`seq`（事件序号）；`evidence`（设备回读值，可空）。
- **【输出】**`{connState, runState, dataState}` 新值 + 触发事件 `EVT.STATE.*`。
- **【前置条件】** 状态机已初始化（初始 `Offline / Off / Unavailable`）。
- **【后置条件】** 状态与允许命令集同步更新；状态变化入审计。
- **【算法步骤】**
  1. 序号校验：`seq ≤ lastSeq` → 丢弃（过期事件），记诊断。
  2. 分别对三态查迁移表 `(current, event) → next`；未定义 → 状态不变 + 记 `EVT.STATE.ILLEGAL`（**不静默**）。
  3. 执行迁移的**入口动作**：如 `run → Active` 时禁用配置类命令；`run → Failsafe` 时提升告警、冻结控制按钮（保留 Stop/Shutdown）。
  4. 执行**退出动作**：清理定时器、撤销临时锁。
  5. 更新允许命令集（交 ALG-02-02 的 `runSet/connSet`）。
  6. 广播 `EVT.STATE.Changed{connState, runState, dataState, seq}`；界面据此重绘状态区。
  7. 关键迁移（Failsafe 进入/退出、Disconnected）写审计（含原因与证据）。
- **【分支与异常】** 状态与设备回读不一致 → 以**设备回读**为准，进入 `Unknown` 并提示核对（不以界面推断）；重连后必须先 `STATE_SYNC` 再允许命令；迁移动作抛异常 → 状态回滚到前一态并记 `EVT.STATE.ROLLBACK`。
- **【性能与约束】** 单次迁移 ≤1 ms；事件处理吞吐 ≥1 kHz（不阻塞 DAQ 通道）；状态广播不合并、不丢（关键事件走高优先级通道）。
- **【伪代码】**
```text
FUNCTION onEvent(e):
    IF e.seq <= lastSeq: drop(); RETURN
    lastSeq = e.seq
    next = {conn: table.conn(s.conn, e), run: table.run(s.run, e), data: table.data(s.data, e)}
    IF next has UNDEFINED: emit(EVT.STATE.ILLEGAL, e); RETURN
    old = s; s = next
    TRY: exitActions(old, s); entryActions(s)
    CATCH: s = old; emit(EVT.STATE.ROLLBACK, e)
    commands.updateAllowSet(s)
    emit(EVT.STATE.Changed, {s, seq: e.seq})       // 高优先级通道
    IF s.run == Failsafe OR s.conn == Disconnected: audit.record(...)
```
- **【验证】** 用例 `ST-01—ST-15`（三态组合 + 乱序 + 回读不一致）；待联机执行。
- **【状态】** 自主设计 · 待现场验证（D3/D9/D16） · 草案 · 条件不足。

**ALG-02-04｜FN-02-04 幂等校验与"结果未知"处置**

- **【功能简述】** 保证同一请求重复到达只执行一次；超时后**只查询核对、不重放**（`DP-08` 与调用约束 9）。
- **【输入】**`commandId`、`request_id`、`payload_hash`、`userId`、`timeout`。
- **【输出】**`completed`（含缓存结果）/ `in_progress` / `unknown` / `rejected(REPLAY_MISMATCH)`。
- **【前置条件】** 幂等表可用；命令元数据声明是否幂等。
- **【后置条件】** 幂等表记录 `request_id → 结果`（TTL 24 h）；未完成命令留 `unknown` 痕迹供核对。
- **【算法步骤】**
  1. 查幂等表 `(user_id, request_id)`；未命中 → 登记 `pending` → 执行 → 写结果 → 返回。
  2. 命中且 `payload_hash` 不同 → `REPLAY_MISMATCH`（拒绝，防篡改重放）。
  3. 命中且 `completed` → 直接返回缓存结果（**不再执行**）。
  4. 命中且 `pending` → 返回 `in_progress`（界面显示"处理中"，不重复提交）。
  5. 命中且 `unknown` → 返回 `unknown` + 核对命令（`meta.verifyQuery`）。
  6. 执行超时 → 结果标记 `unknown`（**不自动重试、不回滚已下发命令**）；由核对查询判定真实结果。
  7. 核对命令返回命中 → 将幂等表状态修正为 `completed`（补偿闭口）。
- **【分支与异常】** 幂等表不可用 → 非幂等命令一律拒绝（fail-closed）；进程崩溃 → 重启后 `pending/unknown` 保留，由核对流程闭合；同一 `request_id` 并发到达 → 以第一次为准，其余返回 `in_progress`。
- **【性能与约束】** 幂等表查询 ≤2 ms；留存 24 h 或按容量矩阵（AQ-06）；非幂等命令强制 `request_id`（缺失 → `PARAM_INVALID`）。
- **【伪代码】**
```text
FUNCTION execute(commandId, rid, ph, user, timeout):
    rec = idem.get(user, rid)
    IF rec != null:
        IF rec.ph != ph: RETURN REJECT("REPLAY_MISMATCH")
        IF rec.state == completed: RETURN rec.result
        IF rec.state == pending:   RETURN IN_PROGRESS
        IF rec.state == unknown:   RETURN UNKNOWN(verify = meta.verifyQuery)
    idem.put(user, rid, {ph, state: pending})
    TRY:
        r = dispatch(commandId)          // 真正执行
        idem.complete(user, rid, r); RETURN r
    CATCH Timeout:
        idem.markUnknown(user, rid)      // 不重试
        RETURN UNKNOWN(verify = meta.verifyQuery)
```
- **【验证】** 用例 `IDM-01—08`（重复/并发/篡改/超时/崩溃恢复）；判据"未知不重放"。
- **【状态】** 自主设计 · 已确认 · 冻结 · 已验证（离线）。

**ALG-02-05｜FN-02-05 发布前验证与发布控制**

- **【功能简述】** 测试发布前按对象执行验证清单，任一失败即阻断发布，并给出可定位的失败项。
- **【输入】**`testId`；`scope{calibration, safeguarding, spectrum, script}`；`userId`。
- **【输出】**`{verdict: PASS|BLOCK, items[{name, result, objectRef, fieldRef, messageKey}], snapshotId}`。
- **【前置条件】** 测试已加载；具发布权限；引用对象可读。
- **【后置条件】** PASS → 生成发布快照（版本号递增）并写审计；BLOCK → 无状态变更。
- **【算法步骤】**
  1. 按 `scope` 收集验证项（每项含检查器 ID、对象范围）。
  2. 逐项执行检查器：引用完整性（父对象存在、未被逻辑删除）、取值范围（对照字段字典）、安全完整性（Persistence/Hysteresis 未置空、"默认值 vs 未配置"可区分）、谱合法性（区间/步长/层级引用）、脚本可解析。
  3. 汇总结果；任一 `FAIL` → `verdict=BLOCK`，返回失败项（含对象与字段定位）。
  4. 全部 PASS → 生成发布快照：`testId + version+1 + 验证结果哈希 + 时间 + 用户`。
  5. 写审计；返回 `snapshotId`。
- **【分支与异常】** 检查器异常 → 该项计 `FAIL`（不得跳过）；超时（单项 >2 s）→ 该项 `FAIL(TIMEOUT)`；并发发布同一测试 → 版本号乐观锁，冲突返回 `conflict`；数据源不可用 → 整体 `BLOCK`。
- **【性能与约束】** 常规测试 ≤5 s（P95）；大测试分片执行并显示进度；验证过程只读（不修改业务数据）。
- **【验证】** 用例 `PUB-01—06`；流程 F6（原子功能与流程节点清单 §3.6）。
- **【状态】** 自主设计 · 结构已采（F6 待补采） · 草案 · 未验证。

---

#### 4.1.3 M03 Device Gateway（设备接入层）

**ALG-03-01｜FN-03-01 多网卡选路与 UDP 广播收发**

- 【功能简述】在多网卡环境中选定可达试验内网的接口，正确收发 UDP 广播并绑定本地端口。
- 【输入】`ifaceList[]`（名称、IP、掩码、网关、是否回环/虚拟）；`targetPort = 8000`；`bindPort = 8001`（实测 `E-03`）。
- 【输出】`{selectedIface, bindResult, peers[]}`；异常：`IFACE_NONE / BIND_FAILED / FIREWALL_BLOCKED`。
- 【前置条件】网络栈可用；具备绑定低/指定端口权限；用户已指定或允许自动选路。
- 【后置条件】绑定成功并登记会话；失败时释放句柄、不留半开 socket。
- 【算法步骤】
  1. 枚举接口，过滤回环、已断开、虚拟网卡（可配置白名单）。
  2. 按"与 RTFE 同子网优先 → 有默认网关次之 → 用户指定最高"排序，取首选接口。
  3. 创建 UDP socket，`SO_REUSEADDR`（按平台差异处理），绑定 `0.0.0.0:8001` 或指定接口地址。
  4. 设置广播使能（`SO_BROADCAST`）；发送发现广播至 `255.255.255.255:8000` 与子网定向广播地址（二者其一失败不视为整体失败）。
  5. 接收循环：单线程收包 → 解析最小头部（长度、序列号）→ 投递到会话队列；**解析在会话层，不在收包线程做重活**。
  6. 登记 `device_session_id` 与 packet count 空间（每连接独立）。
  7. 绑定失败 → 回退到端口池 `8500—8596`（`E-03` 实测范围）并记录实际端口。
- 【分支与异常】无可用接口 → `IFACE_NONE` 并提示"未检测到试验内网网卡"；端口占用 → 端口池重试，全占用 → `BIND_FAILED`；防火墙拦截 → 收包超时后 `FIREWALL_BLOCKED`（附平台防火墙检查指引）；网卡热插拔 → 重新枚举并迁移绑定（不断会话则保留、断则进 Disconnected）。
- 【性能与约束】广播间隔 1 s（可配）；单包 ≤1500 B；收包吞吐 ≥5 MB/s；绑定 ≤200 ms。
- 【伪代码】
```text
FUNCTION bindAndDiscover(ifaces, cfg):
    cand = sort(filter(ifaces), by: userSpecified desc, sameSubnetAs(cfg.rtfeIp) desc, hasGateway desc)
    IF cand.isEmpty: RETURN FAIL("IFACE_NONE")
    FOR port IN [cfg.bindPort] + cfg.portPool:                 // 8001, 8500-8596
        s = udp.bind(cand[0].addr, port, reuseAddr=true, broadcast=true)
        IF s.ok: BREAK
    IF NOT s.ok: RETURN FAIL("BIND_FAILED")
    send(s, "255.255.255.255:8000", discoverPacket())
    send(s, subnetBroadcast(cand[0]) + ":8000", discoverPacket())
    session = sessionMgr.create(cand[0], port)                 // 独立 packet count 空间
    RETURN OK({iface: cand[0], bind: port, session})
```
- 【验证】用例 `NET-01—06`（多网卡/端口占用/防火墙/热插拔）；证据 `E-03`。
- 【状态】原版兼容 · 较强推断（端口与端口池实测） · 草案 · 条件不足（多网卡与防火墙待现场）。

**ALG-03-02｜FN-03-02 设备发现与端口协商（接口预留）**

- 【功能简述】识别 RTFE 身份与版本，协商会话参数并建立可用的通信通道。**当前仅固化"已确认部分"，协议字段与超时语义待 TBD-009，本节为接口预留。**
- 【输入】发现响应报文（最小头部：长度、序列号、源地址）；`clientVersion`；`targetCompatMatrix`。
- 【输出】`{deviceSessionId, deviceId, fwVersion, negotiated{mode, mtu, port}, state=Online|Degraded}`；异常：`DISCOVER_TIMEOUT / VERSION_UNSUPPORTED / NEGOTIATION_REJECTED`。
- 【前置条件】ALG-03-01 绑定成功；协议适配器已注册。
- 【后置条件】成功：会话建立、状态镜像开始同步；失败：释放会话，不留残留 socket。
- 【算法步骤】
  1. 收集发现响应（超时 3 s，重试 2 次）；无响应 → `DISCOVER_TIMEOUT`（提示网段/防火墙/设备电源）。
  2. 解析设备身份（IP、设备 ID、固件/软件版本）；按目标兼容矩阵匹配：未批准组合 → 标记"不承诺"并拒绝启用（ADR-007）。
  3. 选择版本化协议适配器（按设备版本，而非按客户端版本）。
  4. 发起协商（初始化记录 80 B 固定长度、空格填充——**已由机器码复核 + 仿真器实测**）；协商失败 → `NEGOTIATION_REJECTED`。
  5. 建立会话：登记 `deviceSessionId`、初始化 packet count、启动心跳与状态同步。
  6. 状态置 `Online`；若初始化记录字段未全部确认 → 置 `Degraded`（可离线功能可用，联机功能受限）。
- 【分支与异常】**协议字段/超时/重试/拒绝语义待 TBD-009**——未确认部分一律"预留字段 + 显式拒绝"，不猜值；版本不匹配 → 明确提示支持矩阵；协商超时 → 释放并回到 `Offline`；重复发现同一设备 → 复用会话（不重复建立）。
- 【性能与约束】发现 ≤3 s；协商 ≤5 s；并发连接数上限待 NEW-06；每连接独立 packet count 空间。
- 【验证】用例 `DISC-01—05`（待联机执行）；缺口 TBD-009 / DSGAP。
- 【状态】混合 · 待现场验证 · **接口预留** · 条件不足。

#### 4.1.4 M04 DAQ（数据会话层）

**ALG-04-02｜FN-04-02 背压与优先级调度**

- 【功能简述】采样数据洪峰时不丢关键事件、不无限堆积内存：按优先级分流 + 背压反馈。
- 【输入】`channelStreams[]`（采样率、通道数）；`criticalEvents[]`（Failsafe/断线/状态未知）；`queueCaps{}`。
- 【输出】`{enqueued, dropped, backpressureLevel, latencyP95}`。
- 【前置条件】通道已绑定；落盘线程可用。
- 【后置条件】关键事件**零丢弃**；普通数据在超限时按策略降级并留"数据缺口"标记。
- 【算法步骤】
  1. 分两条队列：`Q_critical`（容量固定小，独立线程）、`Q_data`（容量按内存预算）。
  2. 入队：关键事件 → `Q_critical`（非阻塞投递，满则**覆盖最旧的非关键**，绝不阻塞生产者）。
  3. 普通数据 → `Q_data`；水位达 70% → `backpressureLevel=1`（提示上层降采样）；90% → `=2`（丢弃可重采样通道并记录缺口区间）。
  4. 落盘消费者按批取（批大小 4096 帧）写入；写成功后才释放队列额度（信用制）。
  5. 每 500 ms 采样指标（队列深度、时延、丢弃数）→ 交可观测定时器。
  6. 队列清空后水位回落 → 解除背压，恢复全通道采样。
- 【分支与异常】磁盘写失败 → 保持队列不丢、进入"磁盘异常"态并告警（不静默丢数据）；磁盘满 → 停止采集并提示清理（保留已采数据）；关键事件线程异常 → 重启线程并记录（不影响数据线程）。
- 【性能与约束】关键事件端到端 ≤100 ms；数据时延 P95 ≤1 s；内存上限按容量矩阵；丢弃必留缺口标记（可判定）。
- 【伪代码】
```text
FUNCTION produce(evt):
    IF evt.critical: Q_critical.push(evt, dropOldestNonCritical = true)
    ELSE:
        IF Q_data.level > 0.9: dropped += dropResampled(evt); markGap(evt)
        ELSE: Q_data.push(evt, creditBased = true)
        updateBackpressure(Q_data.level)
CONSUMER:
    batch = Q_data.popBatch(4096)
    IF write(batch).ok: releaseCredit(batch.size)
    ELSE: enterDiskFault(); keepQueue()
```
- 【验证】用例 `DAQ-01—08`（洪峰/磁盘满/关键事件挤压）；判据 `AC-PERF-04`。
- 【状态】自主设计 · 已确认（结构） · 冻结 · 条件不足（待压力实测）。

**ALG-04-03｜FN-04-03 分段落盘与完整性标记**

- 【功能简述】采样数据按段写入磁盘，每段可校验；异常中断时已落盘数据仍可信、缺口可定位。
- 【输入】`sessionId`、`segmentPolicy{maxFrames, maxSeconds}`、`dataStream`、`checksumAlgo=SHA-256`。
- 【输出】`{segments[], manifest{count, ranges, hashes, gaps[]}}`；异常：`DISK_FULL / WRITE_ERROR`。
- 【前置条件】会话目录已创建且可写；磁盘余量 > 阈值。
- 【后置条件】每个段有哈希与帧范围；`manifest` 最后写入（原子重命名）。
- 【算法步骤】
  1. 按 `segmentPolicy` 切段（默认 64 MB 或 300 s，先到为准）。
  2. 逐段写：`写入帧 → 累计哈希 → 段结束 flush + fsync`。
  3. 段写作 `*.part`，完成后原子重命名为正式名（避免"半段被误认为完整"）。
  4. 段元数据（帧范围、时间范围、通道位图、哈希、缺口区间）追加写入 `manifest`（每段一提交）。
  5. 会话结束：写 `manifest` 尾 + 总校验；置 `state=Closed`。
  6. 异常中断：重启后扫描目录，`*.part` 标记为"不完整段"（可读但标残缺），已重命名段视为完整。
- 【分支与异常】磁盘满 → 停止写入、保留已有段、状态置 `DiskFull` 并告警；写失败（IO 错误）→ 重试 2 次 → 仍失败则隔离该段（记入 `gaps[]`）；断电 → 靠 `manifest` 与哈希检测残缺；同一会话重复打开 → 拒绝（避免双写）。
- 【性能与约束】写入吞吐 ≥ 采样总速率 × 1.2（余量）；`fsync` 每段一次（不逐帧）；段大小可配；单会话段数上限 10⁴。
- 【伪代码】
```text
FUNCTION writeSegment(session, frames):
    f = open(session.dir + "/" + seq + ".part", wb)
    FOR frame IN frames: f.write(frame); h.update(frame)
    f.flush(); fsync(f); f.close()
    rename(f, seq + ".seg")
    manifest.append({seq, frameRange, timeRange, hash: h.hex(), gaps})
FUNCTION recover(dir):
    FOR p IN dir.glob("*.part"): markIncomplete(p)     // 可读但标残缺
    manifest.verifyHashes()
```
- 【验证】用例 `FILE-01—06`（断电/磁盘满/残缺段恢复）；一致性判据（DBDD §4.1）。
- 【状态】自主设计 · 已确认（结构） · 冻结 · 条件不足（待实机采样）。

#### 4.1.5 M05 Data Service（数据访问层）

**ALG-05-01｜FN-05-01 分页查询与索引使用**

- 【功能简述】统一列表/检索查询：稳定排序、键集分页、索引可预期，避免深翻页与全表扫描。
- 【输入】`entity`、`filter{k=v}`、`sort{field, dir}`、`pageSize(≤500)`、`cursor`（键集游标）。
- 【输出】`{rows[], nextCursor, totalEstimate}`；异常：`QUERY_INVALID / DB_UNAVAILABLE / QUERY_TIMEOUT`。
- 【前置条件】实体映射存在；查询字段已建索引（否则拒绝深翻页）。
- 【后置条件】只读事务结束，无锁残留。
- 【算法步骤】
  1. 校验实体、字段白名单（防注入与全表扫描）；非白名单字段 → `QUERY_INVALID`。
  2. 组装 SQL：`WHERE`（逻辑删除过滤 + 条件）+ 键集游标条件 `(sortKey, id) > (:lastKey, :lastId)` + `ORDER BY sortKey, id` + `LIMIT pageSize`。
  3. 只读事务 + 语句超时（默认 2 s）；执行。
  4. 取 `pageSize+1` 行判断是否有下一页；截断并生成 `nextCursor`。
  5. `totalEstimate` 用估算（统计信息/采样），**不做精确 count**（除用户显式请求）。
- 【分支与异常】无索引且数据量 > 阈值 → 返回 `QUERY_INVALID("INDEX_MISSING")` 并给出建议；超时 → `QUERY_TIMEOUT`（界面提示缩小范围）；连接不可用 → `DB_UNAVAILABLE`（只读降级到本地副本，若配置允许）。
- 【性能与约束】10 万行 P95 ≤2 s；深翻页（>10 万行）走键集分页不劣化；单查询返回 ≤500 行；并发查询上限按连接池。
- 【验证】用例 `QRY-01—06`（分页/排序/注入/超时）；判据 `AC-PERF-07`。
- 【状态】自主设计 · 已确认 · 冻结 · 已验证（离线造数）。

**ALG-05-03｜FN-05-03 分类型迁移与三级差异报告**

- 【功能简述】旧数据（`test.db` 三类模板、`SmarTEST.mdb`）迁移到新模型：只读归档、可回退、差异可解释。
- 【输入】`source{type: DB|FILE, path, version}`、`mapping{object/field/semantic}`、`mode=DryRun|Apply`。
- 【输出】`{migrated, skipped, failed[], diffReport{objectLevel, fieldLevel, semanticLevel}, rollbackToken}`。
- 【前置条件】源文件只读可用；目标库可写；映射规则已评审。
- 【后置条件】`Apply` 成功：数据落库 + 迁移报告 + 回退令牌；失败：目标库无部分写入（事务或批次回滚）。
- 【算法步骤】
  1. 识别源类型与版本（`test.db`：28 表 + `run_mode` 0/1/2 判型；MDB：Schema 待样本）。
  2. `DryRun`：逐表/逐对象试映射，产出三级差异报告（对象缺失/字段类型或精度不符/业务语义冲突），不写目标库。
  3. 评审差异报告 → 确认忽略项与阻断项；存在阻断项 → 拒绝 `Apply`。
  4. `Apply`：按对象分批（每批 1000）事务写入；每批记录 `batchId` 与行数。
  5. 校验：迁移后按对象判据复算（哈希/字节/精确/位级/容差/语义），生成校验清单。
  6. 生成 `rollbackToken`（快照或批次反向脚本）并写审计。
- 【分支与异常】源文件损坏 → 拒绝并给出损坏位置；映射缺失字段 → 进 `skipped` 并在报告中标"未映射"（不静默丢弃）；批次失败 → 回滚该批、停止后续、保留已完成批次（可续跑）；并发写源库 → 检测锁并拒绝（强制单写者）。
- 【性能与约束】DryRun ≤5 min/万对象；Apply 分批提交；迁移期间源库只读；不留不可逆改写。
- 【验证】用例 `MIG-01—08`；一致性判据 DBDD §4.1；样本待 AQ-23/24。
- 【状态】自主设计 · 待现场验证（MDB 样本缺失） · 草案 · 条件不足。

**ALG-05-04｜FN-05-04 导出任务调度与插件隔离**

- 【功能简述】大数据量导出异步执行、与界面解耦、插件故障不拖垮主进程。
- 【输入】`exportSpec{format, templateId, filter, outputPath}`、`taskId`、`priority`。
- 【输出】`{taskId, state ∈ queued|running|done|failed|canceled, progress, outputFile, errors[]}`。
- 【前置条件】导出插件已注册并校验签名/版本；目标目录可写。
- 【后置条件】成功：文件完整 + 校验值；失败：不残留半成品（或明确标 `.partial`）。
- 【算法步骤】
  1. 校验 `exportSpec`（格式受支持、模板存在、路径可写、磁盘余量足够）。
  2. 建任务入队（`priority` + FIFO）；返回 `taskId`，界面立即解耦（不阻塞）。
  3. 调度器拉起**独立导出工作进程**（M07.02），通过契约传参；主进程只收进度事件。
  4. 插件在子进程内加载（隔离），超时/崩溃只影响该任务 → 标记 `failed(PLUGIN_CRASH)`。
  5. 写临时文件 → 完成后校验（行数、模板占位、编码）→ 原子重命名。
  6. 进度事件节流（≥200 ms 一次）；终态写审计。
- 【分支与异常】插件缺失/签名不符 → `failed(PLUGIN_INVALID)`；磁盘不足 → `failed(DISK_FULL)` 且不创建空文件；用户取消 → 杀子进程 + 清理临时文件 + `canceled`；并发导出超上限 → 排队（不并发放大）。
- 【性能与约束】单任务上限 500 万行（超出分卷）；并发导出 ≤2（默认）；进度事件 ≤5 次/s；导出期间界面满足 `AC-PERF-05`。
- 【验证】用例 `EXP-01—07`；判据"导出结果对象级等价"。
- 【状态】自主设计 · 已确认（工具层已采） · 冻结 · 条件不足（真实数据量待测）。

**ALG-05-05｜FN-05-05 对象级一致性校验与差异报告**

- **【功能简述】** 对"旧→新""新→新""导出→再导入"等场景，按对象类型选择判据并输出可定位差异。
- **【输入】**`pair{A, B}`（对象/文件/库）、`judgePolicy`（哈希 | 字节字段 | 精确 | 位级 | 容差 | 业务语义）。
- **【输出】**`{consistent: bool, diffCount, diffs[{path, expected, actual, judge, tolerance}]}`。
- **【前置条件】** 两侧数据可读且同一对象标识可对齐。
- **【后置条件】** 只读；无状态变更。
- **【算法步骤】**
  1. 按对象类型选判据：归档文件 → SHA-256；定长协议记录 → 逐字节字段；标识/枚举 → 精确；浮点保存重载 → 数值位级；标定 → 逐字段容差（NEW-01）；跨格式导出 → 规范化业务语义。
  2. 对齐对象键（稳定 ID，不用名称/行号）。
  3. 遍历字段，按判据比较；记录差异（路径、期望、实际、判据、容差）。
  4. 汇总为 `consistent / diffCount`；生成报告（可导出 CSV）。
  5. 差异归因分类（映射缺失 / 精度 / 单位 / 业务规则），供评审。
- **【分支与异常】** 一侧对象缺失 → 记 `MISSING`（不算一致）；判据未定义 → 该字段记 `UNDECIDED`（不得默认通过）；容差缺失 → 记 `UNDECIDED` 并引用 NEW-01。
- **【性能与约束】** 单对象 ≤50 ms；批量 1 万对象 ≤2 min；报告 ≤10 MB。
- **【验证】** 用例 `CMP-01—10`（每种判据两条）；判据 G3。
- **【状态】** 自主设计 · 已确认（判据框架） · 冻结 · 条件不足（容差待 NEW-01）。

#### 4.1.6 M06 Platform Service（平台服务层）

**ALG-06-01｜FN-06-01 登录、令牌与登出**

- 【功能简述】账号口令校验、会话令牌签发与失效；为全部命令提供 `user_session_id`。
- 【输入】`account`（5—32 字符）、`password`（非空）、`clientInfo{host, appVersion}`。
- 【输出】成功：`{token, expiresAt, userId, roles[]}`；失败：`{errorCode, lockRemain}`。
- 【前置条件】用户库可用；口令哈希算法已配置（待 AQ-17 确认合规算法）。
- 【后置条件】成功：会话登记 + 登录审计；失败：**不签发令牌**，失败计数 +1。
- 【算法步骤】
  1. 参数校验（非空、长度）→ `AUTH.PARAM_INVALID`。
  2. 查询用户（`account`）→ 不存在：统一返回"账号或密码错误"（防枚举），并计失败。
  3. 账号状态检查（禁用/锁定/过期）→ `AUTH.DISABLED / AUTH.LOCKED`。
  4. 口令哈希比对（加盐 + 慢哈希）；不匹配 → 失败计数 +1；达阈值（默认 5 次）→ 锁定 15 min。
  5. 生成令牌（默认有效期 8 h，可配），登记会话（`userId`、`host`、签发时间、最后活动）。
  6. 清零失败计数；写登录审计（成功/失败、来源主机、时间）。
  7. 返回令牌与角色集。
- 【分支与异常】用户库不可用 → `AUTH.UNAVAILABLE`（不降级放行）；令牌签发失败 → 拒绝登录；并发登录策略按配置（默认允许多会话、单点可选）；登出 → 会话置无效 + 审计。
- 【性能与约束】登录 ≤1 s（含慢哈希）；令牌默认 8 h；失败锁定 5 次/15 min（可配）；口令明文不落地。
- 【验证】用例 `IAM-01—07`（正确/错误/锁定/禁用/库不可用/登出/令牌过期）。
- 【状态】自主设计 · 已确认（流程） · 冻结 · 条件不足（合规算法待 AQ-17）。

**ALG-06-02｜FN-06-02 执行时权限判定**

- 【功能简述】权限**在执行点**判定（而非界面隐藏），保证越权不可绕过。
- 【输入】`userId`、`roles[]`、`permission`（如 `CAT.CREATE`）、`target{objectType, objectId}`、`context`。
- 【输出】`{allow, reasonCode}`。
- 【前置条件】会话有效；权限矩阵已加载（版本号匹配）。
- 【后置条件】判定入审计（越权必留痕）。
- 【算法步骤】
  1. 校验会话有效且未过期 → 否则 `AUTH.SESSION_EXPIRED`。
  2. 权限矩阵按 `角色 → 权限点 → 作用域` 展开；用户权限 = 角色并集（显式拒绝优先于允许）。
  3. 作用域判定：全局 / Rig 级 / Configuration 级 / Test 级；目标不在作用域 → `AUTH.DENIED`。
  4. 危险操作附加条件（如发布需"发布"权限 + 验证通过）。
  5. 返回结论；deny 时写越权审计（用户、命令、目标、时间）。
- 【分支与异常】矩阵版本与会话不一致 → 强制刷新矩阵后重判；矩阵不可用 → fail-closed；权限点未登记 → deny + 记 `AUTH.UNKNOWN_PERMISSION`。
- 【性能与约束】≤3 ms；矩阵热更新 ≤5 s 生效；判定无 IO（内存缓存 + 版本校验）。
- 【验证】用例 `IAM-11—18`（越权/作用域/过期会话）；矩阵待 AQ-10。
- 【状态】自主设计 · 待甲方输入（矩阵） · 冻结（机制） · 条件不足。

**ALG-06-04｜FN-06-04 受控配置分发与版本回退**

- 【功能简述】集中配置的版本化下发、校验与一键回退，避免"现场改配置不可追"。
- 【输入】`configKey`、`scope`、`newValue`、`operator`、`expectedVersion`。
- 【输出】`{appliedVersion, previousVersion, needRestart}`；异常：`VERSION_CONFLICT / VALIDATION_FAILED`。
- 【前置条件】操作者具配置权限；配置项已登记（类型、范围、默认值）。
- 【后置条件】成功：新版本生效（或标记需重启）+ 审计；失败：保持旧值。
- 【算法步骤】
  1. 校验 `configKey` 已登记，`newValue` 符合类型/范围/枚举。
  2. 乐观并发：`expectedVersion == currentVersion`，否则 `VERSION_CONFLICT`。
  3. 写入新版本（保留历史 N 份，默认 10）；提升 `currentVersion`。
  4. 判定生效方式：热生效（无重启）/ 需重启（标记并提示）。
  5. 广播 `EVT.CFG.Changed{key, version}`，各模块按需重载。
  6. 回退：选历史版本 → 校验兼容性 → 置为当前（同样走版本号递增，保留轨迹）。
- 【分支与异常】校验失败 → 拒绝并给出字段原因；应用后自检失败 → 自动回退到 `previousVersion` 并告警；文件不可写 → `CFG_IO_ERROR`（不静默）。
- 【性能与约束】下发 ≤500 ms；历史保留 10 份；热生效不影响运行中任务。
- 【验证】用例 `CFG-01—06`（越界/冲突/回退/自检失败）。
- 【状态】自主设计 · 已确认 · 冻结 · 已验证（离线）。

#### 4.1.7 M07 支撑程序

**ALG-07-04｜FN-07-04 备份计划、执行与恢复**

- 【功能简述】按计划备份配置与业务数据，支持定点恢复与演练，保证可回退。
- 【输入】`plan{cron, scope, target, retention}`；`restoreRequest{backupId, scope, dryRun}`。
- 【输出】`{backupId, size, checksum, state}`；恢复：`{restored, skipped[], verification}`。
- 【前置条件】目标存储可用且余量充足；备份窗口内无迁移任务。
- 【后置条件】备份成功：清单 + 校验值；恢复成功：数据一致且留审计。
- 【算法步骤】
  1. 计划触发 → 检查前置（磁盘余量 ≥2× 预估、无冲突任务）。
  2. 按 `scope` 取快照（业务库一致性快照 + 受控文件清单）；**不停机**（快照隔离）。
  3. 打包（压缩 + 清单 + 每文件哈希）→ 写临时名 → 校验 → 原子重命名。
  4. 记录备份台账（时间、范围、大小、哈希、状态）；按 `retention` 清理旧备份（先删最旧且校验通过者）。
  5. 恢复：`dryRun` 先校验包完整性与目标版本兼容性 → 再执行；恢复前自动做"恢复前快照"。
  6. 恢复后校验（对象级判据）→ 写审计；失败则回滚到恢复前快照。
- 【分支与异常】余量不足 → 跳过并告警（不产生半包）；备份中断 → 删临时文件，台账记 `failed`；包损坏 → 拒绝恢复并提示选择其他备份；版本不兼容 → 拒绝（或经批准走迁移）。
- 【性能与约束】备份期间业务可用；单包 ≤50 GB（超出分卷）；恢复演练每季度一次。
- 【验证】用例 `BAK-01—07`（计划/中断/损坏/恢复/回滚）；判定"恢复后可启动 + 一致性通过"。
- 【状态】自主设计 · 已确认（结构） · 冻结 · 条件不足（数据量待测）。

#### 4.1.8 M08 公共基础

**ALG-08-01｜FN-08-01 错误码映射与文案合成**

- **【功能简述】** 把内部错误统一映射为稳定错误码 + 资源键 + 结构化文案（发生什么/影响/是否已执行/可做什么），禁止原生异常外泄。
- **【输入】** 内部异常/失败 `{code, detail, phase, executed}`；`locale`；码表。
- **【输出】**`{errorCode, messageKey, text, fieldErrors[], executed}`。
- **【前置条件】** 码表已加载；资源键存在。
- **【后置条件】** 返回对象可直接被界面渲染；不改变业务状态。
- **【算法步骤】**
  1. 归一化：把不同层异常（DB/网络/协议/校验）映射到码表条目；无匹配 → `SYS.UNEXPECTED`（并记原始异常到诊断日志，不进界面）。
  2. 取 `messageKey`（`err.<域>.<码>`）与四段式文案模板。
  3. 填充参数（对象名、字段名、阈值），**不拼接内部路径/堆栈**。
  4. 标注 `executed`（是否已执行）：未知时置 `unknown`（界面提示"结果未知"）。
  5. 返回；同时写结构化日志（含 `correlation_id`）。
- **【分支与异常】** 资源键缺失 → 显示键名 + 通用文案（不显示堆栈）；码表未加载 → 兜底 `SYS.UNAVAILABLE`；同错重复 → 合并计数。
- **【性能与约束】** ≤1 ms；文案长度 ≤200 字符（界面可展开详情）；多语言随语言包。
- **【验证】** 用例 `ERR-01—06`；判据"界面无内部异常文本"（静态扫描 + 抽检）。
- **【状态】** 自主设计 · 已确认 · 冻结 · 已验证。

**ALG-08-02｜FN-08-02 统一入参校验**

- **【功能简述】** 所有入口（命令/查询/文件）统一的参数校验器：类型、范围、长度、必填、唯一、枚举、跨字段。
- **【输入】**`spec`（字段定义表）、`payload`。
- **【输出】**`{valid: bool, fieldErrors[{field, code, expected, actual}]}`。
- **【前置条件】** 字段字典（DBDD/IDD）与命令元数据已加载。
- **【后置条件】** 校验失败时不进入业务处理；失败原因可定位到字段。
- **【算法步骤】**
  1. 按 `spec` 遍历字段：必填 → 类型 → 长度/范围 → 枚举/格式（正则）→ 唯一性（需外部查询的延后到业务层）。
  2. 跨字段规则（如 `min ≤ max`、`end ≥ start`）在单字段通过后执行。
  3. 收集**全部**错误（不短路），供界面一次性标出。
  4. 校验通过 → 交给业务算法；失败 → 返回 `fieldErrors`。
- **【分支与异常】** 未知字段（多余参数）→ 按严格模式拒绝（`PARAM_UNKNOWN_FIELD`，防注入与误用）；`spec` 缺失 → 拒绝（fail-closed）；数值精度不符 → `PARAM_PRECISION`。
- **【性能与约束】** ≤2 ms/100 字段；不产生 IO；错误码与码表一致。
- **【验证】** 用例 `VAL-01—10`（每类规则两条）；契约测试覆盖。
- **【状态】** 自主设计 · 已确认 · 冻结 · 已验证。


### 4.2 算法登记与展开台账

| 模块 | 功能数 | 已写算法 | 覆盖功能 | 未展开原因 |
|---|---|---|---|---|
| M01 Desktop | 10 | 5（01-01/05/06/07/08/09 中 5 条完整 + 1 条在界面设计 7.12.2） | 页面装载、表格、字段态、布局、多语言、命令分发 | 对象树/生命周期/长任务为界面级，见界面设计 7.12.2 |
| M02 Host | 6 | 5 | 校验、门禁、状态机、幂等、发布 | 审计链（FN-02-06）随 M06 审计算法 |
| M03 Gateway | 5 | 2 | 选路、发现（预留） | 协议字段待 TBD-009；状态同步/适配器/回放待联机 |
| M04 DAQ | 3 | 2 | 背压、落盘 | 通道绑定随 M05 字段映射 |
| M05 Data | 5 | 4 | 查询、迁移、导出、一致性 | 事务与并发（FN-05-02）合入 ALG-05-01 步骤 3 |
| M06 Platform | 5 | 3 | 登录、权限、配置 | 审计留存（AQ-08）与诊断包见主方案五.13 |
| M07 支撑 | 4 | 1 | 备份恢复 | 仿真器/导出进程/启动服务待环境 |
| M08 公共 | 4 | 2 | 错误码、校验 | 封套/日志随 IDD 契约定义 |
| **合计** | **42** | **25** | **60%** | 其余 17 条按阶段滚动展开（优先级：M02 > M05 > M06 > M01 > M03/M04/M07） |

> **展开规则**：每批次开发前，本批次涉及的功能必须先补齐算法（含伪代码与验证用例），否则不予排期；此规则写入六（一）阶段门禁。

---


## 5 业务规则、流程与状态设计（框架）

> 本章细化技术方案 3.2.3、3.3.6 与附件 C 的规则/流程/状态模型，形成可实现的状态机与门禁设计。

### 5.1 状态维度设计
连接状态（Offline/Connecting/Online/Degraded/Disconnected）、运行状态（Off/Ready/Active/Hold/Failsafe/Unknown）、数据状态（Current/Stale/Unavailable/Inconsistent）三态独立管理，组合决定命令许可。

### 5.2 命令控制链路设计（待展开）
Desktop→Host→Gateway→RTFE→确认回传；成功判据、失败收敛与审计关联（对应 BL-RUN-001/002）。

### 5.3 启动前门禁与运行中门禁（待展开）
GT-01~GT-05 与 GT-06~GT-09 的判定输入、顺序、阻断与警告分级；与附件 C/D 对应。

### 5.4 Failsafe 与异常处置设计（待展开）
Failsafe 进入与受限命令矩阵、原因保留、恢复路径（BL-RUN-003）。

### 5.5 断线、重连与数据过期（待展开）
断线检测、数据过期标记、重连身份核对、禁止自动重放非幂等命令（FR-CON-007~009）。

### 5.6 数据下载/导出/备份恢复流程（待展开）
与第 10、11、13 章衔接。

---


## 6 算法与安全门禁设计（框架）

> 本章细化技术方案 3.3.7、附件 D 与安全模型 V0.1。算法按 L1—L4 分层：L1 确定性计算、L2 标定与换算、L3 安全判定与门禁、L4 实时控制律说明（上位机仅配置、门禁与监视）。

### 6.1 算法规格登记规则（待展开）
每条算法：编号、来源证据、输入输出、单位、数据类型、精度、舍入、溢出/无效值、测试向量、允许误差、原版对照结果。

**容差与精度来源**：逐字段容差以《实机摸底方案》附录 O（精度容差表，NEW-01）为唯一判定口径；未确认容差的字段标记“待甲方确认”，不得以全局容差代替；精度链路（传感器→增益→ADC→标定换算→显示→持久化→报文→下载→导出）逐段记录（D17-01/04/05/10）。

> **生效条件（2026-10-07 审计补）**：附录 O 当前**仅有表头**，数值待甲方按 NEW-01 确认；上述“唯一判定口径”自附录 O 产出之日起生效——在此之前，本章容差相关条目一律不得冻结。

### 6.2 L1 确定性计算（待展开）
### 6.3 L2 标定与换算（待展开）
### 6.4 L3 安全判定与门禁（待展开）
### 6.5 L4 范围边界（待展开）

---


## 8 Host 详细设计（框架）

### 8.1 领域模型与业务对象（待展开）
### 8.2 规则执行与命令门禁（待展开）
### 8.3 状态机实现（待展开）
### 8.4 验证、发布与版本管理（待展开）
### 8.5 三类测试的模型差异（待展开）
### 8.6 审计与关联标识（待展开）

---


## 9 Device Gateway 详细设计（框架）

### 9.1 内部分层（待展开）
通信平面适配层、传输层、协议层、会话层、设备模型层、上层接口。
### 9.2 通信平面适配与版本化适配器（待展开）
### 9.3 RTFE 协议规格（已确认部分与预留）（待展开）
### 9.4 会话可靠性与诊断（待展开）
### 9.5 设备模型与状态同步（待展开）
### 9.6 仿真、回放与故障注入（待展开）
### 9.7 多连接、控制权与目标兼容组合（新增）
- 多 RTFE 同时连接：每连接独立 `device_session_id`、独立 packet count 空间；连接上限与控制权规则待取证（NEW-06、D2-08/D15-09）；上限与并发行为进入容量矩阵（IF-DAQ-002 同口径）。
- 目标兼容组合矩阵：至少记录上位机、RTFE、SMC、控制/采集模块、固件、Bootmodule、接口与数据格式版本及组合状态、证据、限制（DATA-030、D11、数据字典）；未批准组合标记“不承诺”，不得启用（ADR-007）。

---


## 10 DAQ 数据会话设计（框架）

### 10.1 数据通道与隔离（待展开）
### 10.2 流控、缓冲与背压（待展开）
### 10.3 文件化落盘与完整性（待展开）

---


## 11 Data Service 详细设计（框架）

### 11.1 数据访问与事务（待展开）
### 11.2 迁移适配器（待展开）
### 11.3 导出调度与插件隔离（待展开）
### 11.4 一致性校验与差异报告（待展开）

---


## 12 Platform Service 详细设计（框架）

### 12.1 身份与权限（待展开）
### 12.2 审计与合规（待展开）
### 12.3 配置与语言包管理（待展开）
### 12.4 组件清单与诊断（待展开）

---


## 13 支撑程序与工具设计（框架）

### 13.1 RTFE 仿真器（待展开）
### 13.2 导出工作进程（待展开）
### 13.3 设备启动服务（待展开）
### 13.4 备份与维护（待展开）

---


## 14 平台适配与双平台设计（框架）

### 14.1 平台能力接口（待展开）
规划要点：路径/配置/进程与服务/动态库/网络/字体时间编码/权限/日志诊断/安装升级十类差异的统一接口（技术方案表 3-13）；接口签名与返回值在双平台行为等价。
### 14.2 双平台差异适配设计（待展开）
规划要点（消费 D14）：
1. **网络栈等价**（D14-08，L3）：UDP 广播收发、多网卡选路、绑定地址与本地端口、广播权限、防火墙规则的双平台对照与适配；
2. **共享与文件锁**（D14-05）：SMB/CIFS 与麒麟共享方式的等价性与并发写行为；
3. **进程与服务模型**（D14-06）：Windows 服务与 systemd 的统一接口，普通用户运行；
4. **本机 IPC 等价**（D14-07）：DDE/共享内存/文件映射/命名管道的替代实现与验收方式；
5. **界面与显示差异**（D14-09）：字体链与度量、DPI（含麒麟分数缩放）、多显示器、输入法、长文本、平台样式（QStyle/QSS）、文件对话框、窗口管理器行为与桌面集成；
6. **时间与时区**（D14-10）、**崩溃与诊断**（D14-16）、**休眠/锁屏/远程会话**（D14-17）。
### 14.3 同源构建与发布设计（待展开）
规划要点：同源构建、构建 ID、依赖与许可证清单、离线安装包、安装冒烟（D14-03/15；MAINT-002~005）。
### 14.4 跨平台一致性验收设计（新增）
规划要点（消费 D14-11/12/13/14、NEW-04）：同一场景两平台各跑一次的功能一致性对照表；A 造 B 读/B 造 A 读的数据互换；平台差异“归零或进入批准差异清单”的判定口径；身份/权限/审计/组件完整性双平台一致性；麒麟环境缺位时标记“条件不足”，不得以 Windows 结果代替（NEW-02、CP-007 同口径）。

---


## 15 安全设计（框架）

### 15.1 安全边界与信任模型（待展开）
### 15.2 认证、会话与授权（待展开）
### 15.3 组件与扩展安全（待展开）
### 15.4 通信与存储安全（待展开）
### 15.5 审计与漏洞处理（待展开）

---


## 16 性能、可靠性与可观测性设计（框架）

### 16.1 性能目标来源与设计策略（待展开）
### 16.2 可靠性与长稳设计（待展开）
### 16.3 可观测性与诊断设计（待展开）
### 16.4 可测试性设计（待展开）
### 16.5 并发与任务模型设计（新增，消费 D16）
规划要点：
1. **并发模型**：Desktop/Host/Gateway/DAQ/Data/Platform 各自的线程/任务模型与职责边界（对应 D16-01 原版对照与新版设计）；
2. **队列与优先级**：关键事件（Failsafe/断线/状态未知）独立高优先级通道；队列容量、速率与背压上限（SEC-023；NEW-05 容量矩阵）；
3. **任务并发行为**：监视+下载+导出+备份+语言切换并行时的资源与刷新保证（UI-041、FR-RUN-011、I18N-013；D16-05）；
4. **命令竞争**：待确认期间防重复提交；冲突命令互斥；重连不回放（FR-RUN-006、IR-07；D16-06/10）；
5. **长稳资源**：线程/句柄/内存/队列增长受控（REL-011；D16-09）。

---


## 17 安装、升级与部署设计（框架）

### 17.1 安装内容与目录布局（待展开）
### 17.2 离线安装与依赖（待展开）
### 17.3 升级、回退与数据保护（待展开）
### 17.4 服务注册与运行账户（待展开）
### 17.5 迁移期新旧共存隔离设计（新增，消费 D15 与附录 N）
规划要点：按《实机摸底方案》附录 N 的冲突面逐项给出新系统的隔离设计（默认可共存/需隔离配置/必须互斥/禁止同时写）。

> **依据状态（2026-10-07 审计补）**：附录 N 当前**仅有表头**，其输入场景 `D15-*` **未执行**；下表内容的依据是技术方案与现状证据（含 `E-01/E-02/E-03` 证据包），属**设计决策**级别；待 D15 执行、附录 N 填写后按附录 N 复核并升级证据状态。

| 冲突面 | 新系统隔离设计要求 |
|---|---|
| 发现/协商/运行端口（`8001`/`9001`/`8500-8596`） | 新版内部接口不得占用；若与旧版同机，安装前检测占用并提示（D15-01/02） |
| DDE 服务名（`FcsExplorerDDE`） | 新版不依赖；迁移期冲突检测（D15-03） |
| 启动服务端口（`67/68`、`69`、`5000`）与 TFTP Root | 新旧启动服务互斥；部署脚本检测并拒绝并行运行（D15-04） |
| 注册表键与 profile（`HKLM\...\FCS Control Systems\...`） | 新版使用独立配置根；旧键仅作导入来源（D15-05、技术方案 3.3.5） |
| 安装目录与共享文件 | 新版独立安装路径；卸载不得连带删除旧版文件（D15-06） |
| 共享数据（test.db/MDB） | 强制单写者：迁移期旧版只读或经快照交换；禁止两版交替写同一文件（D15-07；DATA-003） |
| RTFE 会话与控制权 | 同一 RTFE 同时间只允许一个控制者；控制权规则待取证（D15-09、NEW-06） |
| 日志与时间源 | 独立日志目录；时间源冲突检测（D15-11/12） |

同时产出《共存判定矩阵》与《切换/回退流程》的设计侧对接（附录 N、D15-13/14、NEW-03）。

---


## 18 设计追溯与开放项（框架）

### 18.1 设计追溯矩阵（工作稿已建）
设计条目 ↔ FR / UIV / BR / BL / GT / UC / TBD 的对应关系（附件 K）；并新增两列：对应实机摸底域/场景编号（`D<域>-<序号>`）与证据编号（`SMT-*`），使每条设计可追到“支撑它的证据条目”与“待补的证据”。
工作稿：见《附件K-设计追溯矩阵（工作稿）》（2026-10-07 建立；覆盖已写章节，随章节展开增补）。
### 18.2 设计决策记录（ADR）（工作稿已建）
工作稿：见《附件L-设计决策记录（ADR）》（汇总 ADR-001—010、DDR-001/002 与本轮审计形成的决策）。
### 18.3 待取证设计项与滚动升版机制（工作稿已建）
附件 M 的维护、升格与回归规则。与实机摸底方案的三张活表联动：结论对账表（附录 J）新增/改判 → 回填附件 M 与相关章节；共存判定矩阵（附录 N）与精度容差表（附录 O）逐格输入第 17.5 / 第 4、6 章；NEW-01~06 与 18 项 TBD 在附件 M 统一登记责任章节与升格条件。
工作稿：见《附件M-待取证设计项与缺口清单（工作稿）》（缺口总账 + 升格规则）。

---


## 变更记录

| 版本 | 日期 | 变更 |
|---|---|---|
| V0.2 | 2026-10-10 | 由主方案第 5、6、8—18 章迁入，形成 13 章框架（56 个待展开小节） |
| **V0.3** | **2026-10-21** | 新增第 2 章"模块总体设计"：2.1 模块总装配图（8 模块 38 子模块树）、2.2 模块/子模块功能说明（由主方案迁入，不可删减）、2.3 调用关系实现约束、2.4 **模块独立性与升级隔离**（四要素/五机制/影响面模板）、2.5 **可调试性与缺陷定位**（八项能力 + 五类现象排查路径）、2.6 算法登记索引；第 5、6、8—18 章章号保持不变 |


| **V0.4** | **2026-10-24** | 重组模块设计结构：第 3 章为模块功能与调用设计，第 4 章为功能算法与验证；合并原第 3、4 章内容并修正交叉引用 | 形式规范修订 |
