# SmarTEST上位机重构 总控组件详细设计

> 文档编号 SMT-DDS-004；V0.7；2026-11-06。总控模块独立分册。本文是新系统设计，不是原版内部架构实测结论；实现、运行、目标平台和实机验证状态按校核记录保留。

## 1 范围、依据与边界

本分册把 M00 AppBootstrap 总控从总体方案和模块接口分册中集中列出，作为总控启动编排、依赖就绪、生命周期、进程托管、IPC、事件和验证用例的唯一详细设计入口。M00 不新增试验业务域，不替代 Host 的业务裁决，不解析 RTFE 报文，不拥有 Data、DAQ 或设备控制结果。

本分册沿用 V0.6 已批准的 Windows 与银河麒麟 V10 SP1 x86_64 范围、安装校验、Platform 服务、Host/Gateway/Data/DAQ 边界及 05 的语言资源机制。甲方参考方案中的 ARM64、麒麟 SP2、串口/CAN 和替代语言包格式不自动纳入本分册。

自本 V0.7 起，本文为 M00 的详细设计权威来源；01 总方案保留总体定位和摘要，02 模块与接口设计保留接口索引和兼容说明。

## 2 总控总体设计

本节规定新上位机总控AppBootstrap的运行编排设计。总控以M00标识，位于既有M01至M08组件的装配与生命周期边界，负责启动、就绪、退出、恢复及支撑进程协调。它不新增试验业务域，不接管Host的业务裁决或Gateway的设备协议；八组既有模块的编号保持不变。组成和内部契约见本分册第 3 章。

本设计依据甲方《总控跨平台多语种测试软件架构设计方案》及现有双平台、安装和数据设计形成，属于新系统详细设计，不是对原版内部架构的实测结论。参考中的ARM64、麒麟SP2、串口/CAN、语言包格式替换未纳入当前批准组合；目标仍按2.4、3.1及06分册7.8执行。

### 2.1 总控定位与运行归属

总控分为机器级协调实例与Desktop接入适配。机器级实例部署在Platform服务进程的受控宿主内，由Windows SCM或麒麟systemd启动该进程；每台部署主机只有一个有效协调实例，不引入分布式主选举。Desktop在用户图形会话启动，只附着已有Host和状态通道，不创建第二个机器级总控；关闭或注销Desktop不自动结束后台服务和任务。

Platform基础能力先以维护模式装载日志、受控配置、安装检查和进程适配器；依赖业务数据库的身份、审计完整能力待Data就绪后启用。M00调用这些能力制定和执行编排，不复制密钥存储、网卡识别、操作系统服务管理或数据库代码。该两阶段初始化避免“Platform等待Data、Data又等待Platform全部就绪”的循环。

SCM/systemd是常驻服务进程的唯一物理监督者，M00负责应用层依赖和就绪判定；二者不同时对同一进程执行重启策略。进程存在只证明活性，不代表已通过安装校验、数据库检查、RTFE授权或试验门禁。

### 2.2 装配关系与职责边界

![图4-1 总控与既有模块的运行关系](figs/bootstrap_20261105/bootstrap-overview.png)

图中为新系统运行关系。部署归属与允许调用分开表达：M00可通过Platform适配器启停登记组件，但试验命令仍沿Desktop→Host→Gateway→RTFE传递；采样字节和业务事务不经过总控事件总线。

| 责任方 | 所有权与允许动作 | 交接边界 |
|---|---|---|
| M00总控 | 依赖计划、启动代次、生命周期快照、支撑任务实例及退出编排 | 不批准试验、不解析RTFE帧、不替代持久化业务结果 |
| M06平台服务 | InstallationGuard、配置、路径、服务和进程适配、IPC身份验证及诊断 | 依M00计划执行登记动作，返回真实状态及失败原因 |
| M02 Host | 业务上下文、权限、安全门禁、请求和设备动作的结果判定 | 告知能否进入维护/排空；依赖变化时在执行点重新检查 |
| M03/M04/M05 | 设备会话、采集任务及数据库/文件资源各自所有权 | 提供健康与任务快照；旧设备反馈不确认新请求 |
| M01 Desktop | 显示、用户意图、语言快照及界面附着 | 正常业务经Host；启动诊断仅可查询受限本机状态 |
| M07支撑程序 | 单个仿真、导出、设备引导或维护任务 | 按登记模式启用；物理进程终止不等于业务任务已取消 |

### 2.3 启动计划与依赖就绪

启动计划来自安装登记及受控配置，至少包含plan_revision、component_id、必需依赖、可选依赖、托管类型、允许用途、启动及退出预算、恢复策略和允许的契约版本。可执行文件只使用组件清单中的标识与哈希定位，参数为类型化白名单；计划不接受界面输入的任意路径或shell字符串。启动前检查重复ID、缺失依赖、循环、版本不兼容及多个物理监督者，错误时停留维护状态。

| 阶段 | 初始化和就绪判据 | 失败处理 |
|---|---|---|
| P0基础入口 | 最小M08、机器单实例登记、受控路径、脱敏本地日志及计划可读 | 不拉起业务组件；保留本机诊断 |
| P1安装与维护 | Platform最小能力启动，按5.9完成安装凭据、映像及既有授权检查 | 只提供诊断和正常安装包修复；不创建缺失凭据放行 |
| P2存储与平台 | Data检查目标Schema、连接及仓库权限；Platform完整身份和审计契约可用 | 不自动升级Schema或清库；Host不开放正常业务 |
| P3业务依赖 | Host初始化；Gateway/DAQ在受控待命模式报告内部契约可用 | 相关能力不可用并报告原因；不以端口可连接代替就绪 |
| P4界面附着 | Desktop自身安装来源通过检查，附着Host并取得一致版本快照；语言准备及提交成功 | 图形会话故障留在界面侧；基础语言失败提供受限诊断 |
| P5按需支撑 | Host或Data获准的导出/维护任务，或现场明确启用的设备引导服务 | 可选能力降级，不伪造整个试验失败或成功 |

P3是依赖关系上的就绪屏障，不表示固定单线程串行顺序；仅就绪依赖满足的组件可并行准备。Gateway可用不自动发现、Connect或加载测试；DAQ可用不开始采样。总控ready只表示已登记的本地必需能力满足，Host仍须分别检查链路、设备授权、数据新鲜度及安全条件。

每次启动形成boot_id；每个组件进程形成instance_id和递增generation。健康回报须匹配当前实例、契约版本及启动阶段，旧实例迟到消息不得将新实例置ready。M00在启动/退出预算内以本机单调时间计时，预算来自受控计划；具体数值须经目标环境验证，不借用原版网络超时。

### 2.4 生命周期与能力快照

总控状态为validating、starting、ready、degraded、maintenance、draining、stopped、failed；首次启动进入validating，计划和安装检查通过后进入starting，必需就绪集合齐备才进入ready。可选能力异常进入degraded；必需依赖失效进入maintenance或failed并撤销对应能力。failed保留诊断，不自行清除失败来源后假报ready。

正常退出迁移为ready/degraded→draining→stopped，需先满足3.8.5的维护条件。degraded恢复ready须重新探测全部必需能力；maintenance只在获准修复后重新进入validating，不直接跳到ready。failed只能进入受控退出，或由OS监督入口重启并生成新boot；恢复通知不使旧boot复活。状态提交由单一协调提交点串行处理，拒绝过期快照上的退出或启动决策。

组件生命周期使用registered、starting、ready、degraded、draining、stopped、failed、unknown，与Host连接/运行/数据三态、04请求状态及采样完整性不同。ServiceSupervisor原基础状态仍按starting/ready/degraded/stopped提供兼容映射，详细lifecycle_state及原因另附；unknown、failed和draining不得映射为ready。

快照包含boot_id、snapshot_revision、plan_revision、组件当前实例、生命周期、能力列表、失败原因及新鲜度。通知只是“快照可能变化”的信号，消费者按修订重读；没有新鲜回报时标记unknown并撤销该依赖能力。Host在接收和执行请求时读取有效快照，不能将总控ready缓存为永久业务授权。

### 2.5 正常退出与维护排空

退出分为关闭Desktop、停止可选工作进程、整套服务维护三类。Desktop退出仅解除界面订阅并按既有交互处理未保存输入，不发布机器停机命令。整套服务停止要求受控维护权限、明确范围及计划版本；Host先停止接收新的业务变更，报告运行、设备会话、采集、文件任务和未知结果，M00据此形成排空计划。

有活动试验、未完成采集或设备结果未知时，普通维护退出返回受限状态和原因，不由总控自动发Stop或Shutdown凑出空闲条件。是否必须采取现场安全动作，仍以批准规程及实机验证为准。管理员或操作系统强制关机无法被软件保证阻止，此时只执行预算内可完成的检查点、日志及资源关闭，并明确未完成部分，不宣称设备已安全停止。

确认可维护后，先排空Host入口，再让DAQ及文件生产者提交/关闭可确认段，Gateway按已确认的断开能力释放本机资源，Data提交任务进度和必要审计，最后撤销Platform业务能力并由OS监督者停止常驻服务。实际顺序使用依赖图逆序；外部数据流依赖必须先由所有者报告已排空。RTFE协议关闭未实现时只记录本机套接字处理与设备结果未知，不虚构设备确认。

受托管子进程先通过契约请求协作式退出。超出退出预算时，仅在该组件预先批准允许强制终止、且所有者已记录任务后果的情况下调用终止适配器。默认不对Host、Gateway、DAQ及Data自动强制终止；维护界面不能以“结束进程”冒充取消成功。事件订阅、IPC和临时凭据按实例清理。

### 2.6 异常与恢复策略

健康异常先标记对应能力失效、通知Host并保存快照，再按分类恢复。Desktop崩溃允许重新附着，不能因此重启后端；导出工作进程异常由Data确认临时文件和任务状态后决定重建；Data故障阻止依赖其持久化的业务变更；Gateway/DAQ故障的设备影响和采样缺口保持unknown或已确认的partial，不用进程重启推定恢复完成。

常驻服务若由OS策略重启，M00只观察新实例并重新执行依赖探测，不同时主动拉起第二份进程；进程内库失效则按宿主能力降级，不能承诺独立库崩溃有进程隔离。Platform/M00重启后生成新boot_id，读取本机服务清单及业务所有者的持久化检查点，重新验证安装、契约和存储，再接受当前实例回报。旧boot快照只作诊断，不能恢复ready。

恢复分为“可重新启动软件组件”和“可恢复业务任务”两个判定。前者不授权后者；文件任务依据04的哈希和检查点对账，设备请求unknown只查询或人工处理。重启不能自动恢复Connect、Start、参数下发或备份中的设备操作。恢复尝试次数、退避和窗口为配置；对已批准可恢复的工作进程可使用有界退避，未配置策略默认不自动重启，达到预算进入人工维护。

### 2.7 支撑进程与资源托管

M07.01仿真器仅在明确的仿真运行配置启用，不能向生产设备网发送RTFE控制；M07.02导出器随获准任务按需拉起；M07.03 DHCP/TFTP/HTTP由现场引导配置及OS服务管理，默认不随Desktop自动启用；M07.04备份维护按计划或受控请求启动。不得将四类程序作为无条件启动的固定清单。

每个进程登记component_id、owner、用途、task_id可选、instance_id、generation、执行身份和托管类型。OS常驻服务由ServiceSupervisor查询/请求其状态；短生命周期工作进程由ProcessLauncher拉起并由唯一所有者回收。PID可复用，不能只凭PID判断完成、取消或向新进程发送旧任务消息。临时输出、句柄和IPC端点由任务及实例归属管理。

### 2.8 IPC与事件协调

总控只暴露登记的内部生命周期和诊断契约，复用02的版本化封套、身份和关联规则；常规业务仍调用Host/Data等原有服务。Windows和麒麟分别通过受限本机传输适配器实现相同语义，端点归属、调用者身份及访问控制须目标平台验证，不默认新增对外监听端口。

IPC路由以service_id、operation和允许调用者选择目标，不接受任意地址、任意进程或动态方法执行。消息包含request_id、correlation_id、boot_id、instance_id和generation；取消只是请求，只有所有者返回终态才可显示已取消。发送后结果不明返回unknown，不由总控补发有副作用的业务操作。

事件通道有界并区分生命周期关键通知和普通进度。慢消费者、断线及重连必须收到缺口标志并重读快照；事件不是持久化事务或设备告警的唯一来源。关键状态先提交所有者状态再通知，未能投递时暴露通道异常。原始采样字节继续使用DAQ受控通道和文件任务，不穿过全局事件总线。

### 2.9 平台适配与既有机制衔接

业务编排代码只调用抽象接口，Windows服务/受控工作进程和麒麟systemd/受控工作进程分别实现；CMake按平台选择适配器。编排不自行获取管理员权限，不把用户可写目录或HOME回退当作机器级服务目录；继续使用3.1的PathService、服务账户及5.9的安装登记。Desktop安装来源仍按OS识别的调用进程核对，不信任自报路径。

M06管理受控语言包及清单，M01的LanguageService按05的Prepare/Commit和本地不可变快照完成语言切换。总控只协调启动依赖及资源可用通知，不逐控件跨进程取文、不把一个Desktop的语言广播为所有用户的强制选择、不随翻译更改设备单位。关键语言资源不完整时维持受限界面；技术状态码、IP、路径、协议字节及工程坐标保持其既有规则。

安装凭据失效、Schema不兼容、语言包损坏及RTFE Key异常分别归属安装、存储、界面资源和设备授权状态。总控不得用其中任一检查替代其他检查，也不得因一条设备提示猜测安全等级。运行中安装信息异常按5.9处理，不由总控直接结束采集或下发停机。

### 2.10 验证范围与待完成项

| 用例 | 场景与判据 | 当前状态 |
|---|---|---|
| BOOT-01 | 重复组件、缺依赖、循环及双监督者均在启动前拒绝 | 待实现及无硬件软件验证 |
| BOOT-02 | 安装检查失败、Data未就绪或Schema不兼容时不开正常业务 | 待契约及平台验证 |
| BOOT-03 | 就绪与进程存在分开；旧instance/generation回报不生效 | 待替身和真实服务验证 |
| BOOT-04 | 退出Desktop保留后台任务；重附着不重放业务命令 | 待双平台和任务验证 |
| BOOT-05 | 维护前检查试验/采集/未知请求，排空失败不强杀关键服务 | 待软件与实机分层验证 |
| BOOT-06 | 工作进程崩溃、超时、重复请求和迟到结果不产生虚假成功 | 待IPC及任务故障验证 |
| BOOT-07 | OS接管常驻重启，M00不重复拉起；新boot重建就绪 | 待SCM/systemd验证 |
| BOOT-08 | 事件积压或断线后标缺口并重读快照；内存保持受控 | 待压力及故障验证 |
| BOOT-09 | 仿真与生产配置隔离；设备引导默认不自动启用 | 待平台部署验证 |
| BOOT-10 | 独立Desktop语言、未保存输入、目录及安装凭据边界保持 | 待双平台界面及安装验证 |

本轮仅完成设计、文档和设计数据一致性检查，不报告上述运行用例已通过。依赖图、接口替身、受控进程和事件故障可在无试验硬件时验证；真实RTFE重新连接、运行中退出影响、设备引导及DAQ恢复仍需目标环境、协议证据和实机。预算、容量及恢复阈值待平台验证后登记，不填虚构原版参数。

## 3 总控内部组成与接口 总控组件组成与接口

本节定义M00 AppBootstrap的内部实现边界和生命周期契约；系统策略、部署归属及验证用例的唯一说明见本分册第 2 章。M00为运行编排组件，单列于M01至M08之外，既有业务功能、模块编号和算法登记数量不因本节自动增加。接口为新系统设计草案，尚无IDL编译或运行验证。

### 3.1 内部组成与允许调用

| 编号与组件 | 持有状态与责任 | 允许依赖 |
|---|---|---|
| M00.01 PlanLoader | 受控组件清单、plan_revision、依赖图及托管策略；加载后只读 | ConfigStore、PathService、组件清单 |
| M00.02 DependencyCoordinator | boot_id、阶段、待就绪集合及整体能力快照 | .01/.03及Platform最小能力，不调用RTFE编码器 |
| M00.03 LifecycleRegistry | 每组件instance_id、generation、状态、健康新鲜度及快照修订 | ServiceSupervisor和已认证组件回报 |
| M00.04 SupportProcessCoordinator | 工作进程登记、owner/task关联、退出和恢复计划 | ProcessLauncher、OS监督适配、任务所有者 |
| M00.05 IpcLifecycleRouter | 服务与调用方白名单、契约版本、请求关联及端点生命周期 | 02封套、Platform本机身份和传输适配 |
| M00.06 LifecycleEventHub | 有界订阅、快照变化通知、缺口和订阅回收 | .03、.05和M08日志；不持有采样数据 |

PlanLoader及Platform最小启动能力须能在Data不可用时完成维护初始化；完整身份/审计能力的就绪另经Data依赖检查。总控的状态不持久化到新的业务表。受控计划、脱敏启动日志和诊断快照使用既有机器级配置/日志位置；历史boot记录不能直接恢复当前ready。

正常业务调用仍遵循Host裁决和各数据所有权。M00只将获准的支撑调用交给登记服务，不重写业务载荷、不提供任意执行器、不持有RTFE UDP套接字。M01通过Host获取正常业务能力；启动阶段的受限本机诊断由非页面适配层调用，不开放设备控制旁路。

### 3.2 类型与身份约定

沿用02的RequestContext与RequestResult；生命周期操作附BootContext。actor_session_id来自真实会话；安装前或OS启动阶段使用可审计的系统执行身份，由IPC对端凭据及服务账户校验，不信任调用者自填用户名。契约主版本、Protobuf字段号和具体本机端点须进入受控schema，当前不分配RTFE操作码或对外端口。

| 类型 | 必需字段与规则 |
|---|---|
| BootContext | boot_id、plan_revision、request_id、correlation_id、actor_ref；更改操作带expected_snapshot_revision |
| ComponentSpec | component_id、依赖集合、hosting_mode、process_group_id、supervisor_owner、purpose、tool_id、contract_version及预算/恢复策略引用 |
| InstanceRef | component_id、instance_id、generation、owner_id、task_id可选；PID只作诊断，不能充当业务身份 |
| HealthReport | InstanceRef、boot_id、lifecycle_state、ready_capabilities、reason_code、contract_version及进度证据；接收侧记录本机单调时间 |
| ReadinessSnapshot | boot_id、plan_revision、snapshot_revision、各当前实例状态、能力、原因及freshness；不能包含可直接放行试验的全局布尔值 |
| DrainReport | InstanceRef、active_tasks、device_activity_known、checkpoint_refs、can_stop、reason_code；unknown不能当作空闲 |
| LifecycleResult | 沿用accepted/running/completed/rejected/unknown，并附operation_id、snapshot_revision、error_code及类型化参数 |

接口超时以剩余预算表达，由各接收者使用自己的单调时钟计时，不交换跨主机绝对单调时间作为截止点。原始设备时间、UTC审计时间和超时耗时分别管理。结果未知必须保留request_id和查询入口，不能创建新ID自动重试有副作用的操作。

hosting_mode区分os_service、owned_worker与in_process。合并部署的组件按process_group_id共享物理instance_id及generation，但分别报告能力；in_process只管理自身初始化与释放，不独立拉起或杀死宿主。supervisor_owner必须与托管类型一致，同一物理进程只有一个监督者。Platform的maintenance/full是同一实例的就绪阶段，不创建两份Platform进程。

ServiceSupervisor.Status兼容映射为：registered/stopped→stopped，starting→starting，ready→ready，degraded/draining/failed/unknown→degraded；详细lifecycle_state及原因保留在扩展详情中。旧消费者遇到未识别的新详情应按不可用处理，不回退为ready。

组件正常迁移为registered/stopped→starting→ready，以及ready→draining→stopped；故障可从starting进入failed、从ready进入degraded或unknown。降级恢复必须重新探测；failed/unknown后的重新启动需监督者批准的新generation，旧回报不得恢复旧实例。整个宿主重启同时改变其所含组件的实例关联，不能只修改一个子组件状态掩盖宿主退出。

### 3.3 生命周期接口登记

以下为SVC.BOOT内部契约名称，纳入既有smartest各组的版本化契约管理，不引入第二套封套。返回completed仅代表该生命周期操作的约定后置条件，不代表RTFE操作或试验成功。

| 操作 | 调用方与输入 | 结果与拒绝条件 |
|---|---|---|
| ValidatePlan | 安装维护端/OS入口；计划修订和清单引用 | 依赖拓扑、差异或错误；循环、缺依赖、未知托管方式拒绝 |
| StartPlan | 唯一机器协调入口；BootContext及已验证计划 | operation_id及阶段快照；安装检查失败保持维护，不公开给普通Desktop |
| ReportHealth | 已认证当前组件；HealthReport | 接受回报或过期实例错误；不接受客户端自报ready覆盖探测 |
| GetReadiness | Host、诊断适配及登记组件；目标集合和已知修订 | 只读快照；无法确认时返回unknown/不可用原因 |
| AttachDesktop | Desktop启动适配；本机进程身份、契约及语言偏好 | 附着标识及Host入口；映像来源由OS核验，诊断态不取得业务能力 |
| DetachDesktop | 当前Desktop；附着标识 | 释放该界面订阅；不停止后台或隐式取消业务任务 |
| RequestDrain | 授权维护入口；范围、expected_snapshot_revision及原因 | 排空operation_id及受限原因；活动或未知设备任务不自动强制停止 |
| LaunchSupport | 获准Host/Data维护调用；tool_id、purpose、task_id及类型化参数 | InstanceRef与任务关联；未登记工具、身份或配置冲突拒绝 |
| QueryOperation | 原请求调用者或授权维护者；operation_id/request_id | 实际状态和证据；不以查询触发恢复或重发 |
| SubscribeLifecycle | 登记消费者；boot_id、已知revision及过滤范围 | 订阅句柄、当前快照或gap；只订阅不能取得控制权限 |

ReportHealth必须与实际探测结合：基础安装及契约版本由监督层核对，存储就绪由Data核对，业务可用由Host核对。超出健康新鲜度预算的回报不再支持能力；详细新鲜度阈值由计划批准，不写死经验值。

### 3.4 事件与错误模型

生命周期事件使用EVT.BOOT.ComponentChanged、ReadinessChanged、SupportExited、DrainChanged和SnapshotGap，沿用EventContext，附boot_id、snapshot_revision、InstanceRef、reason_code及diagnostic_ref。LanguageChanged仍归05的Desktop语言机制，DeviceAlert仍归Gateway设备观察；总控不重命名设备原文为安全结论。

关键状态先更新所有者快照再发通知。EventHub用有界高优先状态通道及独立普通进度队列；普通进度可合并，关键变化无法保留时显式gap并要求重读快照，不能静默丢弃后继续宣称状态完整。订阅绑定调用身份和实例，Detach或连接断开后释放。队列容量、最大订阅数及消息大小为受控配置，压力实测前不填能力承诺。

| 错误码 | 处理语义 |
|---|---|
| BOOT.PLAN_INVALID | 缺依赖、循环、重复ID或托管策略不一致；不启动相关组件 |
| BOOT.INSTALLATION_INVALID | 安装检查不通过；进入5.9维护入口，不补造凭据 |
| BOOT.DEPENDENCY_UNAVAILABLE | 必需能力或Schema不可用；拒绝开放对应业务入口 |
| BOOT.STALE_INSTANCE | boot/instance/generation过期；忽略其状态变更并留诊断 |
| BOOT.DRAIN_BLOCKED | 任务活动、设备状态未知或不能确认排空；保持受限并查询 |
| BOOT.PEER_UNAVAILABLE | IPC对端不可达；仅无副作用查询可按策略重试，更改结果不明返回unknown |
| BOOT.SNAPSHOT_GAP | 通知缺口；消费者重读，不按漏过的增量推定ready |
| BOOT.POLICY_DENIED | 未授权调用、工具未登记、仿真/生产冲突或不允许终止 |

错误码及资源键为设计登记，正式实现时进入统一码表；日志和诊断不得包含安装密钥、完整激活码、RTFE Key或语言包之外的敏感配置。

### 3.5 启动编排算法

输入为受控计划和安装组件清单，输出为当前boot的能力快照。DependencyCoordinator按有向无环依赖图调度；“创建”与“允许业务”分阶段，不用构造函数返回证明ready。

```text
validate plan ids, dependency graph and sole physical supervisor
acquire machine coordination ownership; create boot_id
initialise Platform maintenance minimum in current OS-owned host
require InstallationGuard check passed for registered images
prepare Data; require compatible Schema and writable owned roots
enable full Platform identity and audit contracts
for each now-eligible component in dependency order:
  create or adopt only its registered physical instance
  probe contract and capability for current generation
  mark ready only when required dependency capabilities hold
publish revisioned readiness snapshot
attach Desktop separately; leave device actions unrequested
```

起始入口的实例登记与OS服务物理单实例约束配合，不能仅用一个用户目录锁文件阻止其他系统账户重复启动。adopt只针对受控清单及OS进程身份核验通过的现有服务；不能因端口相同就接受任意进程。预算到期后停止本次尚未就绪的新分支，回收仅本次创建且可安全回收的资源，不停止原已运行任务或其他产品服务。

伪代码中的探测为异步有界调用，慢依赖不得阻塞UI线程。新快照提交时比较plan_revision和当前generation，计划变化则终止旧操作并要求重新验证。M00内部快照采用单一协调线程或等价串行提交，外部IO在该提交段之外执行，避免持锁等待服务形成循环。

### 3.6 排空与退出算法

输入为获准维护请求和期望快照修订，输出为排空报告及退出结果。关闭一个Desktop只调用DetachDesktop，不进入以下机器维护流程。

```text
authenticate maintenance actor; compare current snapshot revision
ask Host to close new mutation admission and report activity
collect owner reports for DAQ, files, device and unknown requests
if active trial or uncertain device work:
  keep maintenance request blocked; do not issue device commands
else:
  drain producers; persist confirmed checkpoints and audit
  request cooperative exit in reverse dependency order
  query owner results when timeout leaves outcome uncertain
  stop only approved owned instances through sole supervisor
publish final snapshot; retain unfinished evidence
```

维护请求被拒绝或撤销后，由Host在重新核对依赖和当前业务状态后恢复允许的入口，不能因取消维护直接恢复试验运行。已完成的数据提交不回滚成未发生；文件临时内容按04引用和任务对账处理。OS关机的预算耗尽只记录未完成，不能把强制进程退出标成任务cancelled或设备Shutdown完成。

### 3.7 支撑路由与故障恢复算法

LaunchSupport先检查Host/Data给出的已持久化task_id及用途，再由M00核对工具白名单、安装清单、身份、配置模式和监督所有权。原任务请求request_id相同且载荷相同时返回已有实例或结果；同ID不同用途/载荷拒绝。进程创建前登记启动意图；创建后实际身份补入实例记录。进程已创建而回报丢失时先查询受托管句柄和任务，不再创建第二份。

启动意图及业务终态由任务所有者按04提交任务和关联记录；M00只持有当前运行关联，不以自己的易失快照代替Data提交，也不新增业务表。协调器重启后先查询所有者记录和受控物理实例，不能因本机内存没有request_id就再次执行原任务。

```text
on support exit or lost health:
  withdraw affected capability; publish reason and new revision
  ask owner to reconcile task, temporary files and checkpoints
  if restart not approved or budget exhausted: require maintenance
  if task side effects remain uncertain: keep unknown, no replay
  otherwise request one owned replacement and a new generation
on machine coordinator restart:
  create new boot_id; reject all previous boot health messages
  recheck installation, plan, stores and registered OS services
  rebuild readiness from probes; never restore ready from log
```

常驻进程的重启执行者仍为OS监督器；M00记录降级并等待符合策略的新实例。独立工作进程恢复由任务所有者作业务判断，M00只执行获准的进程动作。若部署为同进程库，库故障可拖垮宿主，不能填写为子进程崩溃隔离已具备；隔离验收按实际部署组合执行。

### 3.8 回归追溯与验证状态

BOOT-01至BOOT-10的系统用例见本分册第 4 章；本节补充接口负测：伪造系统身份、旧boot或generation、并发启动/退出、同ID不同载荷、超时后迟到结果、事件gap、PID复用、计划变化和跨用途工具请求。新契约须覆盖所有者状态提交和断线后的只读查询，不能只验证界面禁用。

本轮只检查文档、组件登记、依赖模型及接口描述的一致性。总控、进程托管和IPC尚未实现，未执行Windows/麒麟生命周期、语言切换、安装校验或设备实机测试。接口和策略不得因伪代码完整而标记已验证；阈值、端点及正式schema在实现与目标环境验证后登记。


## 4 与其他分册的衔接

| 主题 | 本分册职责 | 其他分册职责 |
|---|---|---|
| 安装与使用资格 | 启动前调用受控安装检查并处理不可用状态 | 01 的安装设计与 5.9 约束 |
| 业务裁决 | 只提供依赖能力快照，不批准业务操作 | M02 Host、03 通信、05 数据和 08 流程 |
| 设备通信 | 不持有 RTFE UDP 套接字，不解析设备帧 | 03 通信设计 |
| 数据与任务 | 不替代任务所有者的持久化状态和审计 | 05 数据设计 |
| Desktop 附着与语言 | 提供启动依赖和资源可用通知 | 06 界面与多语言设计 |
| 样板与原子流程 | 只提供启动、退出、恢复上下文 | 07 样板与 08 原子功能流程 |

## 5 独立分册后的追溯规则

01 的总体架构引用本分册第 2 章；02 的 M00 接口索引引用本分册第 3 章；BOOT-01 至 BOOT-10 以本分册的验证矩阵为准。旧 V0.6 文档中的 01 第 3.8 和 02 第 2.8 是历史落点，V0.7 不再作为新的独立权威正文。

本分册只记录静态设计与可执行验证边界。总控、进程托管和 IPC 尚未实现；Windows/麒麟生命周期、语言切换、安装校验、RTFE 重连、DAQ 恢复和设备安全影响仍不得写成已通过。

## 6 变更记录

| 版本 | 日期 | 内容 | 状态 |
|---|---|---|---|
| V0.7 | 2026-11-06 | 将 M00 总控从 01/02 独立为 SMT-DDS-004；集中启动、生命周期、支撑进程、IPC、事件和 BOOT 验证；保留 V0.6 界面分册现版本 | 阶段性设计，待实现和运行验证 |
| V0.6 | 2026-11-05 | 总控设计首次并入 01 第 3.8 及 02 第 2.8 | 历史落点 |
