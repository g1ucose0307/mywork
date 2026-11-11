# 上下位机通信设计

> 文档编号 SMT-DDS-003；版本V0.5；2026-11-05。阶段性详细设计。本轮将甲方通信附件与原03分册统一为一套职责、报文处理、内部接口、状态及异常规格；原版RTFE保持，原V0.4接口分册内容仍归02。

## 1 证据基线与能力范围

### 1.1 设计目标和证据等级

本册以尽可能对齐原版上位机与RTFE接口为目标，明确已经取得的字节事实、可设计的上位机机制和未闭合的设备协议。重构对象为Windows/银河麒麟上位机，原版Linux RTFE、固件、板卡驱动和实时算法不重做。本轮只读取本地文件和离线分析，不重新连接设备、不发送发现或控制报文、不恢复远程桌面。

原版TestExplorer为2022.1.2-b96，P2基准EXE SHA-256为785e1cf89213b59ffa6e892b6809be43557315c5b2dd50b51d215e6fdcddbdbf；RTFE发现应答报告v2022.1.2-b96。该组合提供样本边界，不能由相似版本字符串推导其他固件兼容。P1历史材料与P2当前样本分开，后续03E对类型1字段的修正优先于03D早期解释。

| 性质 | 可支持的结论 | 不能替代 |
|---|---|---|
| 原版实包与现场观察 | 明确时间窗、端点、原始字节、界面文字 | 全版本协议、动作因果、故障恢复或硬件效果 |
| 同哈希静态线索 | 已定位构造/解析分支、缓冲常量 | 原生函数执行、对端接受和完整状态机 |
| 原厂历史资料 | 指定文档/版本的能力说明 | 当前RTFE授权范围、传输和实际会话上限 |
| 新系统自主设计 | 内部契约、资源所有权、隔离、失败报告 | 原版实现事实或已实现的软件 |
| 候选解释 | 按当前样本复算的分段/确认/周期模型 | 完整可靠传输协议和可上线控制编码 |
| 待验证 | 原因、影响、前置条件和关闭判据 | 不能用缺失证据补造默认值或通过结论 |

### 1.2 当前事实与范围

| 范围 | 当前直接证据 | 可细化的设计和剩余边界 |
|---|---|---|
| 发现与身份 | 03B双向原版请求/应答，入口port=9000 | 多网卡、候选记录和诊断；身份过期/多设备仍待测 |
| Connect协商 | 03D的40/80字节请求、两条40字节应答 | 离线字节编码、端点登记；8502、重试和完整状态机未闭合 |
| UDP会话 | 四个方向及序号对应；03F菜单显示Disconnect | 本地会话隔离和原始观察；关闭菜单不证明实际远端关闭 |
| 帧和候选重组 | 类型1/2、12字节头、973条流和770组候选 | 类型分派和有界离线重组；乱序/重传/回绕/并发规则未知 |
| 告警 | 设备原包与界面均有RTFE key INVALID文字 | 保留原文及独立授权观察；等级、安全门禁、解除条件未知 |
| 对象控制及DAQ | 局部对象文字、树节点及历史手册 | 明确unsupported接口；控制码、对象全集、真实采样不可验收 |

03H已经阶段收口。连接、断开、重连和部分软件行为可以在无末端I/O时取证，但本阶段未做；不得把所有缺口统称缺硬件，也不因文档细化而关闭它们。

### 1.3 本轮可用原始样本

本轮实际读取四份LINKTYPE_RAW 101的PCAP。它们包含主机侧IPv4记录，没有以太网头，不是交换机镜像；记录可能重复，不能直接作为线上唯一包数、丢包率或重传次数。完整路径、哈希和解析结果见维护校核记录communication_offline_validation_20261105.json，原始PCAP不进入发布包。

| 样本与来源目录 | 字节数及记录数 | SHA-256 |
|---|---|---|
| 03B发现 P2-RTFE-RETRY-20261027-1625/current_rtfe_link.pcap | 8829字节；56条IPv4，51条UDP | ab2405b92f5f9f0a7dc81cbc0a09cb1f685d663356108337fffa89ed6e651bc6 |
| 03D Connect P2-NATIVE-SESSION-20261028-162337/original_native_session.pcap | 891592字节；2776条IPv4/UDP | ab415c9b417034c1dfd57ad5a982574314620850f157ce38b6ae3e8c81695050 |
| 03E周期 P2-NATIVE-SESSION-20261028-171920/original_native_session.pcap | 87598字节；817条IPv4/UDP | b9937a52990560692aea423343269a9a63eeb4252a00c409b4b20bb52ae01b0b |
| 后续窗口 P2-NATIVE-SESSION-20261028-172540/original_native_session.pcap | 136822字节；1277条IPv4/UDP | 11dd56d40eb7c5c2335da2277c121eceaa330b8b0da1a7509b713a7d517e1d1f |

上述目录均位于开发机D:/DE-evidence。前三份哈希与P2报告/证据核对，第四份与本地capture.json核对；四份结构解析未遇到记录截断、IPv4长度或UDP长度错误。这不代表已核验网络校验和、原版应用全部逻辑或每个对象含义。

## 2 通信架构与七项职责

### 2.1 内部契约与外部线协议

![图3-1 上下位机通信职责与证据边界](figs/v05_comm.png)

Desktop只向Host提交类型化意图并订阅结果。Host拥有业务上下文、权限、门禁、请求编排及任务依赖；Gateway独占设备UDP套接字、会话及原版协议适配器。DAQ拥有采集/下载任务和数据完整性，Data拥有受控持久化，Platform提供网卡、配置、时钟、路径和服务管理。应用内协议封套不能发送给RTFE。

沿用01的3.1及02的3.7版本化契约。部署可以合并进程，也可以通过受控内部传输隔离服务；本册定义逻辑接口，不把Host/Gateway强制固定为内存调用，不默认开放远程监听。进程内适配仍遵守相同异步、取消、身份、版本和错误语义。甲方C#示例仅作伪代码参考，不改变现有技术栈或引入新的RTFE传输协议。

管理面HTTP、SDK线索、上位机DHCP/TFTP/HTTP引导服务与原版实时UDP分别配置、授权和诊断。HTTP读成功、waitingForSdkConnection或服务进程存在都不能替代UDP连接或业务可用性证据。本版不新增SDK业务控制路径。

### 2.2 七项Gateway职责与输入输出

| 职责 | 输入及输出 | 所有权和依赖 |
|---|---|---|
| G1 设备发现 | interface_id、兼容配置 → 候选ID、身份多值项、原文及诊断 | 发现器拥有发现socket和窗口；依赖Platform网卡/时钟，不决定业务可用 |
| G2 Connect协商 | 候选、profile、请求上下文 → 本地会话句柄、协商观察 | 协商器只使用批准profile的编码/步骤；当前只有样本编码可离线核对 |
| G3 UDP会话 | 端点分配、关闭意图 → socket生命周期、会话状态和资源结果 | 会话管理器独占socket、generation和端点映射；Host决定任务影响 |
| G4 帧编解码 | 完整UDP数据报、会话/profile → 帧分类、原始字段及诊断 | 编解码器不做业务裁决，不自动生成控制命令；按消息族解释字段 |
| G5 候选重组 | 已分类类型2帧、流键及资源限制 → 候选组/未完成报告 | 仅离线候选profile；单流单未完成组；不能假造消息组ID |
| G6 事件与诊断 | 原始观察、解析/资源/会话错误 → Observation、Alert、SessionUnknown | 保留来源/原文/解释版本；Data持久化，Host投影业务状态 |
| G7 对象控制与DAQ入口 | 明确命令/任务上下文 → 已支持结果或unsupported原因 | 未知对象、动作编码和采样格式只保留原始观察；DAQ任务不由普通对象流替代 |

这七项为Gateway内部职责分解，不是全系统模块与界面映射。G7不把Host的权限裁决复制到Gateway，Gateway仍需校验会话/profile与传输结构，拒绝不支持的线协议操作。

### 2.3 资源所有权与并发

每个本地device_session_id绑定不可变generation、所选interface_id/地址快照、兼容profile版本和端点角色表。generation只用于上位机隔离，不是RTFE字段。关闭后取消接收、定时器和候选重组，等待本地回调退出再释放socket；旧回调携带旧generation，不能更新新句柄或确认新请求。

同一套socket由单一会话事件循环管理，不允许UI线程等待UDP或直接重入发送。发包队列、原始观察、关键状态事件和候选分组分别有界；慢消费者不能使内存无限增长。关键事件通道超限时记录可见的缺口/健康故障、撤销新鲜快照资格并要求重新查询，不静默丢增量后仍标完整。关键告警保留重读入口，不将“有界”解释为无条件丢弃安全相关信息。

发现/协商绑定失败、端口冲突或本地资源不足时只释放本次成功分配的资源，不改变现存其他会话、网卡、防火墙或引导服务。业务关闭不等于RTFE停止；设备副作用已发生与否未知时先保留请求及影响记录。

### 2.4 兼容profile与保护上限

profile登记上位机版本/哈希、RTFE报告身份、已验证消息族、各方向端点规则、编码器版本、候选重组开关和证据引用。单个Connect样本不是批准的完整协商profile；当前可启用离线分析，不能据样本脚本开放实机控制。profile不匹配时返回unsupported并记录原始来源。

| 新系统配置项 | 约束和超限行为 | 验证状态 |
|---|---|---|
| max_datagram_bytes | 本地接收保护上限；截断须可检测，超限隔离并记录实际可得长度 | 待平台/代表样本批准；不是原版协议最大长度 |
| max_observation_queue / max_event_queue | 有界队列；溢出记录缺口、降级并限制生产 | 待压力及慢消费者试验 |
| max_group_bytes / max_pending_flows / max_recent_frames | 拼接前检查总和，超限保留失败摘要及原始引用 | 候选分析资源保护，不推导设备窗口 |
| discovery_window / fragment_timeout / idle_threshold | 使用单调时钟，必须为明确正值；缺值禁止相应活动模式 | 不填原版经验秒数，待软件/设备对照 |

静态20000字节只证明某接收缓冲线索，不是通用报文上限，也不批准默认保护阈值。软件配置的防护拒绝需要明确显示为本地策略，不能报成RTFE发送了非法协议。

## 3 设备发现与身份解析

### 3.1 原始请求和应答

样本上位机10.30.208.200/16、RTFE 10.30.208.220、广播10.30.255.255均为实验室事实，新系统不写死。03B网卡由上午ifIndex6变为下午ifIndex4，说明不能把历史接口编号视为永久设备网身份。

| 方向 | 原始载荷事实 | 解释限制 |
|---|---|---|
| .200:8001 → 广播:8000 | 请求58字节；13条记录中7种载荷，time文本变化；末尾分号后有NUL | 包内port=8200与UDP源8001是不同字段，不能替换为应答9000 |
| .220:8000 → .200:8001 | 应答127字节；6条载荷相同，以分号结束，无NUL | port=9000是设备返回的入口；NAME不是稳定硬件ID，VERSION=1语义未完全还原 |

第一条请求的原始ASCII示例如下，最后的NUL以转义表示而不作为两个普通字符发送：

```text
ping SmarTESTExplorer;time=2026/10/27 16:26:14;port=8200;\0
```

应答原文：

```text
SmarTESTExplorer;port=9000;type=RTFE;commtype=realtimefrontend;
NAME=RTFE;VERSION=1;HWTYPE=SmarTESTRtfe;SWVERSION=v2022.1.2-b96;
```

上面为阅读换行，原始应答没有换行；编码器不得据排版加入换行或NUL。time是无时区的原始文本，不能未经证据改写为UTC；请求端口字段8200的完整公告语义及对端严格性仍待取证。离线fixture保留捕获原字节，动态字段只在有明确profile时按逐字段规则处理，不全局忽略差异。

### 3.2 发现窗口与解析算法

前置为经配置选择的设备网卡、已知子网和批准发现profile。Platform提供当前接口地址；Gateway将接口快照与发现task_id绑定，网卡失效/地址改变即结束本窗口并返回原因，不能悄悄换到默认网卡。

```text
validate interface_id,address_snapshot,discovery_profile,window
bind discovery_socket to selected local address and source port
send only profile-approved discovery bytes to selected subnet
until cancelled or monotonic_deadline:
  receive complete datagram with source/destination metadata
  persist raw_bytes,receive_utc,monotonic_offset,payload_sha256
  parse exact prefix and ordered key=value tokens
  retain duplicate keys,unknown keys and unparsed bytes
  validate required fields and numeric port without guessing defaults
  emit candidate or diagnostic with original source endpoint
close own socket; return candidates and window diagnostics
```

伪代码表示新系统设计，不是本轮已执行网络动作。解析先以有界ASCII视图识别已知格式，非法编码保留原始字节；终止符只按消息族处理。重复键用有序多值项保留，禁止Dictionary最后值静默覆盖；关键字段重复时不形成可自动连接的候选。端口必须是十进制且1至65535，空值、符号、越界或不支持类型形成明确诊断，不用9000补默认。

### 3.3 候选更新和身份边界

local_candidate_id为本地临时标识，同发现窗口内按interface_id、源地址/端点和身份原文关联观察；NAME、SWVERSION、MAC文本或仅IP均不能独立充当永久硬件身份。相同端点身份变化标记冲突，不将两个设备合并；多网卡同设备关系须有证据再合并。

候选过期依据受控窗口/时效配置，新一轮发现保留历史来源及最后观察时间。发现超时表示窗口无有效观察，不等于RTFE不存在、授权无效或设备停止。设备身份、控制连接与授权分别显示；收到发现应答不会自动触发Connect。

## 4 Connect协商与端点登记

### 4.1 40和80字节样本

03D首次协商为2026-10-28 16:25:46.978 UTC+8。下表是该窗口中的字节事实及捕获顺序，不将其直接定义为完整请求应答状态机。

| 原版方向 | 长度及布局 | 样本结果 |
|---|---|---|
| .200:50119 → .220:9000 | 80字节；偏移0 ASCII 5，偏移40起8500，其他空格 | 一条 |
| .220:56360 → .200:9001 | 40字节；前36字节空格，末尾9100 | 第一条观察应答 |
| .200:50119 → .220:9000 | 40字节；0至10 MAINTENANCE，11至38空格，39 ASCII 0 | 窗口共六条，不据次数定义重试 |
| .200:50119 → .220:9000 | 80字节；偏移0 ASCII 6，偏移40起8501，其他空格 | 一条 |
| .220:56360 → .200:9001 | 40字节；前36字节空格，末尾9102 | 第二条观察应答 |
| .200:50119 → .220:9000 | 80字节；偏移0 ASCII 6，偏移40起8502，其他空格 | 本窗口未见对应第三条9001应答，原因未知 |

kind=0/1/2是既有静态调用分支的线索，线上实际观察为MAINTENANCE、ASCII 5/6等字节；新契约不把这些内部标记当设备业务操作码。8502无对应应答不能直接判连接失败，也不能照附件在生产流程中无条件跳过等待并宣称协商成功。

### 4.2 样本编码与应答视图算法

离线编码器输入样本布局ID、明确ASCII标记和端口，输出精确40/80字节及哈希。整数按ASCII十进制写入指定字段，不发送本机结构体内存、wchar_t或自动尾零。端口字段的支持范围由profile限定，离线允许整数范围检查不代表原版接受所有端口。

```text
if layout='maintenance40':
  bytes = 40 ASCII spaces
  bytes[0:11] = ASCII 'MAINTENANCE'; bytes[39] = ASCII '0'
else if layout in approved80_layouts:
  bytes = 80 ASCII spaces
  bytes[0] = approved ASCII '5' or '6'
  bytes[40:40+digit_count] = ASCII decimal(port)
else: return rejected with error_code='unsupported'
return exact bytes and sha256
```

40字节应答样本可提取末尾端口文本作为观察值，同时保留全部字节及实际源端点。其他长度、未知前缀、多个候选应答或非法端口不凭空修正；返回unknown布局及原始引用。匹配时间邻近不能独立证明因果，8502角色、完整失败响应与MAINTENANCE间隔需补原版实验。

### 4.3 上位机协商编排边界

Host先检查目标profile、请求去重及任务上下文；Gateway分配本地device_session_id和generation，核对端口可绑定后进入connecting。只有经过批准的完整profile才可驱动实际协商；本轮样本仅供离线编码/分析，未实现可连接原版RTFE的运行器。

发出字节后若超时或被取消，不能把可能已到达设备的协商说成未发生。记录已分配端点、已观察收发和不确定阶段，连接结果为unknown；本地资源可受控清理，但远端状态仍未知。不按样本六次MAINTENANCE复制重试，不自动重新Connect，不通过网络变化自动重新下发配置。

### 4.4 会话方向和端点角色

| 原版实际方向 | 记录数及类型 | 关联边界 |
|---|---|---|
| .200:50120 → .220:9100 | 85条类型2 | 上位机发送方向；50120是该次实际源端口 |
| .220:53134 → .200:8500 | 85条类型1 | 与上方向序号集合一致；源53134不能强制写成9100 |
| .220:49484 → .200:8501 | 973条类型2 | RTFE发送方向；不同长度与候选分段 |
| .200:8501 → .220:9102 | 973条类型1 | 与上方向序号集合一致，不能推导业务执行一次 |

session端点表独立登记local_bind_endpoint、remote_observed_source、remote_send_target及direction，不采用“回包必须来自发送目标端口”的对称假设。新的未绑定来源先隔离为观察，不自动改写活动会话端点；完整端点绑定算法仍待多轮及多主机样本。历史8500至8596池只是线索，不批准固定池、复用方式或所有端口角色。

## 5 UDP数据报与帧分类

### 5.1 接收边界和原始观察

运行时以完整UDP数据报为接收边界，保存实际可得长度、截断标记、本地绑定地址、对端来源、接收UTC和单调时刻。未进入会话的发现/协商数据报走各自解析器，不能因不足12字节就按运行期帧丢弃。操作系统完成IP分片重组与上层候选分段是不同层次；离线IP片段未重组时不能当完整UDP帧。

先检查本地generation、socket所有权及profile允许的端点方向，再进入运行期分类。被隔离或超限的报文仍保留可获得的原始引用和原因，不能用“丢弃业务解码”表示销毁全部证据。主机抓包校验和卸载及重复观察独立登记，不据此自动判设备坏包或重传。

### 5.2 已观察12字节头

| 偏移与宽度 | 样本字段解释 | 适用边界 |
|---|---|---|
| 0至3，4字节 | 大端uint32序号候选 | 跨会话、重启、回绕和窗口未定 |
| 4至7，4字节 | 大端uint32类型，本窗口为1/2 | 其他类型保留unknown，不猜操作码 |
| 8至9，2字节 | 大端uint16原字段word8 | 类型2的0/1/2/3为候选分段标记，其他类型不强赋同义 |
| 10至11，2字节 | 大端uint16原字段word10 | 类型2的1058条均等于后续体长；类型1不能当作载荷长度 |

真实类型1示例为000000010000000100000000及000000010000000100000001，两者总长均12字节。word10=1的85条报文没有附加1字节载荷。历史18字节形态仅为待补原件的线索，本轮18字节负测是合成输入，不能写成真实18字节报文已回放。

### 5.3 按消息族分类算法

前置为完整运行期UDP数据报和已关联profile。初步视图使用raw_word8/raw_word10，只有进入明确消息族后才赋局部长度含义。

```text
if generation is retired: quarantine old_session; return
if datagram.truncated or size<12: emit incomplete; return
read seq,type,raw_word8,raw_word10 explicitly as big-endian
if type=1:
  if size=12: classify ack12_candidate; body is empty
  else: classify unknown_ack_extension; retain bytes[12:]
else if type=2:
  if size != 12+raw_word10: classify incomplete_length_family
  else: classify data2_candidate with exact body bytes
else: classify unknown_type; retain whole datagram
emit raw observation,classification,diagnostics and interpretation_version
```

类型2长度不符时不截掉多余字节、不补零、不自动把尾部当下一帧。若将来有同数据报多帧规则，须另有profile和原始样本证明后实现。类型1的未知扩展同样不按word10切尾部，不把保留的6字节视为已支持18字节确认语义。类型未知时不套类型2长度规则，保留已安全提取的头字段和全载荷。

帧分类成功只说明结构与当前样本族相符，不等于对象已知。映射04的device_observation.decode_state时，未解释对象内容仍为unknown，截断/长度不足为incomplete；只有批准的对象解码及业务来源明确时才可为known。header已识别、候选组闭合与工程量有效必须分别表达。

### 5.4 确认候选和业务结果分离

离线对85及973两个方向分别复算数据与对向类型1序号集合相同。新系统ACK候选关联键至少含device_session_id、generation、profile、方向/端点及序号，不能只凭seq相等确认新请求。未知扩展、旧会话或方向不符的帧不参与已知ACK匹配。

即使传输确认成立，也只能登记“此传输帧有对应确认候选”；不能把command_request.result_state改为completed。业务完成还需已知对象/命令响应和明确反馈，配置应用还需目标修订、会话及回读一致证据。当前没有这些协议语义，查询和诊断不得伪装控制成功。

### 5.5 错误分类与限界

短头/截断、消息族长度不符、未知类型、未知尾部、端点不匹配、profile缺失及资源策略超限分别形成稳定内部错误码，例如COMM.FRAME.SHORT、COMM.FRAME.TYPE_UNKNOWN、COMM.FRAME.TYPE2_LENGTH、COMM.SESSION.OLD_GENERATION和COMM.RESOURCE.LIMIT。代码为新系统设计，不是RTFE错误码；原文字节、原始状态和来源不翻译覆盖。

解析失败不能诱发自动回包、NACK、重传或重连。接收保护也不能据未知帧发出错误控制命令。所有回应的字节和时序都必须由批准的线协议profile支持，本轮没有新增线上确认生成器。

## 6 候选分段重组与周期观察

### 6.1 样本复算和候选限制

03D中RTFE .220:49484→.200:8501的973条类型2记录，序号按捕获顺序为1至973，无缺号或重复。word8统计为0共568条、1共202条、2共1条、3共202条。候选0单帧、1首段、2中段、3末段在该样本中形成568个单帧、201组1/3、1组1/2/3，共770组。

序号3/4/5的数据体为1400/1400/953字节，拼接3753字节，SHA-256为0b15ebf48f2c5c12dae380034b21e9b3e1e96e76dd8d232b3a782a6274bab638。本轮重新读取PCAP复算一致，只证明当前候选模型重现旧统计及该字节拼接，不证明770个对象已经正确解码。

### 6.2 保守候选重组算法

当前头中没有得到证据确认的消息组ID或分片总数，因此不采用附件的“在pendingGroups查找某组并按接收顺序拼接”作为通用实现。候选分析只在确定的session/generation、方向和端点流内维护一个未完成组，要求捕获顺序及相邻序号严格递增；不猜多个并行组归属，不自动修复乱序或回绕。

```text
key = session_id,generation,profile,direction,endpoint_tuple
if candidate_profile_disabled: emit raw_unknown; return
if identical_recent_seq_and_bytes: record duplicate_observation; do not append
if same_recent_seq_different_bytes: invalidate pending; emit conflict; return
if marker=0:
  invalidate unfinished pending with explicit gap diagnostic
  emit standalone_candidate retaining original frame reference
else if marker=1:
  if pending exists: invalidate ambiguous pending; report new_start_collision
  start a new candidate only at explicit first marker
else if marker in {2,3}:
  require pending and seq=previous_seq+1 without uint32 wrap
  require monotonic_deadline and total_bytes_within_configured_limit
  on any failure: invalidate pending; retain raw and incomplete report
  append once; if marker=3: emit candidate_complete; release pending
else: invalidate pending; emit unknown_marker
```

新首段与旧组冲突时旧组不输出成功，报告中保留两者来源；新候选仍不具有对象业务可信度。遇乱序、缺号、末段先到、冲突重复或回绕时停止该组候选成功输出，不按接收顺序拼成“完整”。如果未来需要重排/重传窗口，应先取得独立分组和顺序语义，不能仅增加一个缓存字典解决未知协议。

candidate_complete只表示上述候选条件闭合，输出保留每个原始packet/frame引用、seq、marker、原始哈希、拼接哈希及candidate-fragment-v1解释标签。它不是04中的sample_session.completeness=verified，也不能直接输出为已知控制对象或可发布配置。

### 6.3 资源和异常恢复

追加前检查组总字节、活动流数和去重窗口上限，使用单调时钟判超时，溢出/超时后标未完成并释放该组；关闭会话、profile切换或generation失效清理所有旧组，保留诊断摘要。单帧也要检查本地接收上限，不能绕过资源保护。

针对乱序、重复、缺首/中/末段、并发组、超限、超时和回绕的负测列入COM-04扩展。本轮未执行真实网络故障或原版可靠性测试，不声称这些保守策略等于原版重组算法。离线严格分组统计也不批准在线使用候选profile。

### 6.4 周期载荷与时间

03E被动窗口的四个会话方向各111条；两个类型2方向的16字节包体均为00000010，并有12字节类型1对应。本轮复算该事实。旧报告约1.01秒中位周期是窗口统计，不能冻结为重试、保活超时或原版参数，0x10也不能赋名Start/Stop。

接收UTC用于观察时间线，单调时钟用于本地耗时/过期，source_time及sync_state保留设备原始时间和同步状态。03C确认过未同步与PC未提供该路NTP服务，不能用两端墙钟差算网络延迟，也不能通过改变时钟配置来掩盖原状态。后续172540窗口的流计数仅作附加观察，不将它当成第二次Connect或断开测试。

## 7 独立状态与会话生命周期

### 7.1 状态维度和所有权

| 维度 | 内部设计取值及来源 | 禁止的推导 |
|---|---|---|
| ConnectionState | discovered、connecting、transport_active、degraded、disconnected、unknown；Gateway根据本地过程和可信观察 | transport_active不代表授权有效、试验运行或设备安全 |
| AuthorizationObservation | unknown、reported_invalid、verified；Host保存证据来源/时效 | 不是unknown→invalid→verified的必经顺序；告警确认不能置verified |
| DeviceBusinessState | 原始状态代码/文字和解释版本；无已知映射时unknown | 不能把Disconnect菜单、周期载荷或类型1ACK当作Ready/Active等业务状态 |
| SafetyObservation | 来源明确的原始安全反馈；无可信反馈为unknown | Key无效或链路断开不等于Failsafe/安全停机 |
| DataFreshness | fresh、stale、unknown及时间依据；Host按批准阈值投影 | 不新鲜时保留最近值及标记，不自动归零 |
| TaskResult | accepted、running、completed、rejected、unknown；按02/04契约及持久化阶段 | 请求受理、字节发送、传输确认、业务接纳与回读一致分别表达 |

上述为新系统内部代码，不是RTFE枚举字典。设备业务/安全状态未知时不编造设备代码，显示和门禁由Host可信快照提供。设备授权观察与01总方案5.7.1、5.9的本机安装使用资格也是不同维度，不能互相替代。

### 7.2 连接状态迁移

| 触发和条件 | 本地迁移及结果 | 远端和业务边界 |
|---|---|---|
| 有有效发现观察 | 生成discovered候选 | 不自动连接或授予授权 |
| Host批准Connect且profile可执行 | 分配新ID/generation，进入connecting并记录阶段 | 当前完整执行profile未闭合，运行实现应拒绝unsupported |
| 明确profile要求的交换及端点绑定通过 | transport_active并记录依据与时间 | 仅传输层活动，其他维度保持各自值 |
| 畸形帧、事件缺口、时效超限 | degraded或unknown，旧工程量标stale/unknown | 不宣称设备停止、不自动重连/重发 |
| Host批准本地关闭，资源释放完成 | disconnected，本地关闭结果可completed | 设备断开报文及远端状态未知；未终结设备请求仍unknown |
| Gateway崩溃/旧回调/网卡丢失 | 持久化可得诊断，连接unknown并退休旧generation | 新进程不能恢复旧socket会话或自动继续控制 |

超时只说明观察不足；不能按附件将所有空闲超时直接定义为“远端已断开”。本地策略若关闭socket，必须同时记录local_resources_closed和remote_state_unknown。disconnected表示本地句柄关闭，不是对RTFE状态的承诺。

### 7.3 业务门禁与未知结果

Host执行设备变更前检查身份/权限、本机安装资格、目标修订、当前device_session_id/generation、明确能力profile、设备授权证据、业务/安全状态及数据新鲜度。具体动作的原版条件尚未明确时返回rejected并附unsupported或state_unknown原因，不从控件可点击推定可执行。

作为新系统保守门禁，unknown或reported_invalid不能开放未经验证的设备变更；这不是认定原版Key无效会禁用全部功能。诊断、历史查看等只读能力按独立权限和支持范围处理。verified必须有批准的判据、来源、目标会话及有效时段，不能由未再收到告警、重启或UI确认自动获得。

具有副作用的命令超时后只允许查询和对账，不自动重发。新业务意图用新request_id，同意图重试沿用原ID并比较载荷及目标会话；稳定request_id不能使未知RTFE操作自动幂等。发现和离线解析的可重做不扩展为控制可重放。

### 7.4 本地关闭与取消算法

```text
Host validates permission,session and task dependencies
persist close intent and affected unfinished requests
Gateway marks generation retiring; reject new sends
cancel own timers and receivers; finish or fence callbacks
release pending groups,queues and only owned sockets
emit local close result with unresolved_remote_effects
Host keeps unfinished device requests unknown and audits outcome
```

本地关闭只处理资源。原版Disconnect协议未取得，不构造UDP断开码；运行中关闭/崩溃的现场安全行为依批准规程，不用“关闭socket”代替Stop、Shutdown或急停。取消等待也不能撤销可能已发出的动作。

## 8 内部接口与数据追溯

### 8.1 请求结果和版本

沿用02的3.7：RequestContext含request_id、correlation_id、actor_session_id、expected_revision和上下文对象ID；设备变更附device_session_id。本文新增generation及profile_version作为Gateway隔离元数据，正式IDL字段号仍待受控schema落地，不宣称已编译proto。

RequestResult含result_state、object_ref、actual_revision、error_code、typed_arguments和diagnostic_ref。Gateway内部结果仍采用accepted/running/completed/rejected/unknown；unsupported放error_code并以rejected返回，不新增04枚举中不存在的result_state='unsupported'。Host再按既有面向Desktop契约投影冲突/不可用/任务进度，不能混淆持久化请求状态和UI展示状态。

### 8.2 查询和会话契约

| 逻辑契约 | 输入与输出 | 失败及完成口径 |
|---|---|---|
| SVC.CON.DiscoveryService.ListCandidates | interface_id、兼容配置版本、请求上下文 → 候选列表、身份原文、源端点、received_at、decode_state及诊断 | 返回缓存须带来源时效；主动发现使用受控任务。窗口结束不是设备全量发现完成保证 |
| SVC.CON.ConnectService.Connect | device_candidate_id、adapter_profile、request_id及上下文 → device_session_id、阶段及accepted/rejected/unknown | accepted只表示受理；无完整可执行profile时rejected/unsupported，不模拟连接成功 |
| SVC.CON.ConnectService.Disconnect | device_session_id、reason、request_id → 本地资源关闭结果、未终结业务影响 | 原版远端断开未测；只关闭本地资源不能宣称设备停止 |
| SVC.CON.DeviceModelQuery.GetSnapshot | device_session_id、可选snapshot_revision → 对象、来源时间、解释版本、未知字段/缺口 | 未知对象保留原始观察；未形成可信全量快照时返回unknown/incomplete诊断，不凭增量凑全量 |

所有长任务异步；客户端取消、内部超时和Gateway失联分别记录。不能把通信超时映射成rejected再允许自动重试控制。传输绑定方式不影响逻辑接口；内部身份来自实际会话鉴别，不信任消息中自填用户名。

### 8.3 事件封套和字段草案

EventContext沿用event_id、object_ref、device_session_id可选、receive_time、source_time、sync_state、adapter_version可选。Gateway事件另提供profile_version、generation、direction、endpoints、raw_payload_ref、raw_sha256和diagnostic_ref。raw_word8/raw_word10、seq、type和候选分组引用作为观察元数据保存，不新增未经评审的设备协议字段。

| 事件 | 载荷与来源 | 消费约束 |
|---|---|---|
| EVT.CON.DeviceObservation | 原始数据报引用/哈希、分类、头视图、decode_state、候选解释版本 | Host只有在类型/单位/来源与业务上下文明确后才投影工程量 |
| EVT.CON.DeviceAlert | 设备原文、来源端点、原始等级可空/unknown、received_at和证据引用 | 内部分类不能覆盖原始等级，UI确认不能解除设备事实 |
| SessionUnknown内部通知 | 句柄/generation、原因、最后可信观察、受影响请求和诊断 | Host使关联快照失去新鲜资格，查询对账，禁止自动重放 |

事件有缺口时附缺口范围/原因并重新读取可信快照；若协议无法重建全量，状态保持unknown，不伪造重放序号。event_id仅是上位机事件ID，不能当成RTFE事件唯一键。

### 8.4 与04数据设计的对应

Gateway不直接写业务表。Data为每条持久化观察生成UUID，写device_observation.device_session_id、endpoint_ref、adapter_version、raw_sha256、decode_state、received_at和capture_ref。本册约定raw_sha256对原始UDP载荷字节计算，不能改成规范化对象哈希；原始IP记录及PCAP整文件哈希在关联证据清单分别保存。

capture_ref使用受控索引，指向可解析的原始证据及观察元数据；文件清单保存PCAP源哈希/packet_index、原始IP和UDP载荷的哈希、方向、seq/type/raw_word8/raw_word10、generation/profile及候选组引用。上述详细字段不是现有device_observation列，本轮不修改SQL；正式结构/存取契约需与Data评审，缺原件或索引时明确标证据不完整。

command_request.request_id关联已持久化业务意图；command_code、target_id、payload_sha256及device_session_id必须匹配。无业务响应语义的ACK不能写completed。审计由Host/Data记录actor_id、对象、结果、correlation_id及时间；解析失败和原始设备文字不是安全审计的同义物。raw载荷、日志及诊断包按权限管理，密钥、凭据不进入通用诊断输出。

## 9 原始告警与RV-03衔接

### 9.1 Key INVALID的已知来源

03D本轮重新定位packet_index 443和759，两条.220:49484→.200:8501的UDP载荷为85、415字节，均含RTFE key is INVALID；首条文字起于UDP载荷偏移36。03E界面文字为RTFE key is INVALID. Please contact support.。这些事实支持设备返回含该文字，并与界面观察一致；不证明GUI的完整处理函数、首次产生时刻或根因。

17:18至17:19左右恢复画面才看到Alert，不能把弹窗显示时间当设备告警发生时间。告警期间仍有双向周期报文；链路活动与授权异常可以同时存在，不能推导“完全可用”或“已安全停机”。

### 9.2 内部分级与确认语义

新系统将该记录的原始组件保留为rtfe、raw_message保留原文，原始severity和解除条件为unknown。可使用稳定内部诊断码COMM.AUTH.REPORTED_INVALID和分类device_authorization_report方便检索；这是新系统分类，不宣称原版已经定义为严重安全告警。

| 动作或观察 | 允许改变的内部记录 | 不能触发或推导 |
|---|---|---|
| 收到对应设备原文 | 当前会话AuthorizationObservation=reported_invalid，追加原始观察/诊断 | 不自动设置SafetyObservation=Failsafe、远端停机或全部功能失效 |
| UI确认已读 | 操作者、event_id、确认时间的已读记录 | 不清除设备事实，不置verified，不自动Connect/下发/Stop |
| 后续未再收到该消息 | 记录最后观察及新鲜度 | 不视为设备解除，不恢复运行门禁 |
| 取得明确授权核实证据 | 按批准判据更新独立授权观察及审计 | 不通过修改数据库/报文或猜Key绕过合法授权 |

Host的新系统保守门禁按7.3执行；原版告警等级、影响范围、清除条件及试验联动仍待现场/原厂证据。操作员已读和设备告警条件解除必须保留为不同事件。

### 9.3 05的定点后续事项

RV-03在本册完成语义澄清，登记COMM-UI-01：05的7.14.21、UIV-306图及对应资源文案后续须将当前Key提示表述为“设备原始提示/授权观察”，避免图例暗示已确认安全等级；展示连接、授权、业务、安全和时效各维度，并保持确认只读语义。本轮不修改05图纸、不增加全系统模块/界面映射，不据此开展视觉返工。

COMM-UI-01的关闭需对照本节及批准的原版/厂商证据，完成05定点文字/图源/资源键同步并渲染复核。本册澄清不表示05已经同步，也不关闭Key根因或原版门禁缺口。

## 10 对象控制DAQ与辅助平面

### 10.1 对象查询与配置应用

原始帧→候选结构→版本化对象解释→Host上下文校验→Data受控保存是分层路径。未知对象、未知单位、不完整分段或旧会话对象可以归档为原始观察，但不能作为有效工程量、可发布配置或设备已应用结果。GetSnapshot没有完整对象字典/快照增量语义时明确unsupported或unknown，不返回空列表冒充设备没有对象。

已保存、已封存、已发布、Gateway受理、实际发送、传输确认、业务接纳和回读一致分别表达；04的test_publication及content_sha256不能从通信ACK自动生成。实际参数对象、序列化、引用和逐字段精度尚未闭合，不从test.db列名反推线上字段。

### 10.2 控制意图与unsupported路径

Start、Stop、Hold、Continue、Shutdown等沿用内部命令名称和Host门禁，本册不赋RTFE操作码。不支持的意图在产生网络副作用前返回result_state=rejected、error_code=unsupported及缺口/diagnostic_ref；request_id持久化结果可查询。不把四字节00000010或历史00000007命名为控制码。

离线替身只验证契约形态和拒绝路径，不能假装设备已接纳或RTFE已停止。对已经可能发出的设备操作，如果结果不明必须为unknown；此时不能再按unsupported当作“确定未发”处理。紧急/故障安全措施由经批准的设备及现场规程决定，不增加未经验证的自动停机报文。

### 10.3 DAQ与采样完整性

原厂历史资料提到5963至5967及受RTFE Key限制的Host Session，但所引页面只写Ethernet port number，当前不能在本册确认TCP/UDP、方向、授权上限或帧格式。03F/03G看到8个Session树对象、部分通道为0，不证明8个DAQ授权连接或全系统空闲。

DAQ任务使用task_id、device_session_id、revision_id、profile和进度/部分结果；持久化任务状态沿用04的queued/running/succeeded/failed/cancelled/unknown，不照附件另造Idle/PartialComplete数据库枚举。sample_session.completeness沿用unknown/partial/verified；候选分段770组不是采样完整性清单。

未知采样格式、通道/单位、时标、期望覆盖或关闭来源时不得置verified。下载、断点、样本数、丢样标记和导出读回需真实数据及明确DAQ契约。本轮只预留unsupported能力，不实现自定义采样字节布局，不拿普通对象UDP流替代DAQ。

### 10.4 管理引导与时钟

03C管理面HTTP200/500及waitingForSdkConnection只对相应路径和当时环境成立，不证明原版TestExplorer一定依赖这些调用，也不能据管理面失败关闭UDP业务判断。SDK、维护诊断、引导和实时通信分平面处理，内部接口不得暴露任意shell或未登记维护命令。

上位机侧DHCP/TFTP/HTTP是否启用取决于批准的现场引导拓扑，不能为了通信自动开启DHCP或改RTFE固件/网络配置。ClockService提供UTC、单调时钟及同步状态；时间源服务由Platform/部署负责，Gateway只报告所见状态。麒麟网卡、端口复用/独占、权限、计时与吞吐仍需原生环境验证，不能复制Windows选项名称就认定等价。

## 11 本轮校核与设计差异

### 11.1 实际离线校核

本轮18项校核由工作区offline.py执行：11项原始PCAP/观察复算、6项合成帧边界输入和1项真实类型1分类检查。它是读取文件、比较字节和候选统计的分析脚本，没有网络发送、没有调用原版原生函数、没有启动Gateway，不是“重放给设备”或端到端兼容验收。

| 校核范围 | 实际结果 | 结论上限 |
|---|---|---|
| 四份原件和结构 | 哈希核对，IPv4/UDP长度结构解析完成 | 仅所列文件；不证明以太网/校验和或全量网络覆盖 |
| 发现样本 | 请求13条/7种58字节载荷；应答6条127字节；终止符分别核对 | 原始字节事实，不验证新实现发现成功 |
| 40/80布局 | 三种80字节载荷各命中一条；MAINTENANCE40命中六条；两条应答9100/9102 | 固定样本离线编码一致，完整协商未验证 |
| 会话和帧头 | 四方向85/85/973/973；1058条类型2长度关系；类型1的word10=1/0 | 序号集合和消息族事实，ACK不证明业务执行 |
| 候选分段 | 770组及3753字节示例哈希与旧记录一致 | 不是完整对象字典或原版可靠性协议 |
| 告警/周期 | 两条Key原文；03E四方向各111条周期观察 | 不确定告警等级、根因或0x10控制含义 |
| 合成和分类防护 | 11字节短头、未知类型、类型2不足/多余、12字节word10=1、合成18字节扩展处理通过 | 合成输入明确标记；未证明原版故障行为或18字节真包已回放 |

样本metadata、packet_index和哈希保存在communication_offline_validation_20261105.json。四份PCAP结束时重新哈希应与开始一致；文档、Markdown全文、目录和图表另按documents流程校核。实际执行记录与本节不符时以校核失败处理，不修报告凑通过。

### 11.2 COM-01至COM-07验证矩阵

| 用例 | 场景及预期 | 本轮状态和后续 |
|---|---|---|
| COM-01 | 发现终止符和40/80布局逐字节核对，不混用字段 | 原件离线比较已执行；新Gateway编码器和真实协商未执行 |
| COM-02 | 类型1总长12且word10=1时不读越界；类型2按族检查；18字节扩展保留 | 真实类型1及合成边界模型已执行；原版18字节原件及语义未补 |
| COM-03 | 973条流、770组候选、解释版本和来源哈希 | 离线复算已执行；对象含义、分组并发和可靠传输未验证 |
| COM-04 | 未知帧、截断、旧generation、乱序/重复/缺段、回绕、资源超限、慢消费者 | 6类合成帧分类已执行；服务会话/缓存/故障场景待实现测试，不算原版已测 |
| COM-05 | 链路有活动且授权reported_invalid；UI已读不改设备/安全事实，不自动重连或停机 | 本轮设计澄清及原文定位完成；Host/事件/UI契约测试待实现，COMM-UI-01待同步 |
| COM-06 | 原版Disconnect/Connect、断网、重启、迟到回复、其他主机和多Session | 未重新执行；后续需可恢复原版软件/RTFE及安全现场，不都依赖末端I/O |
| COM-07 | 配置应用、控制、真实DAQ、报警联动、入库/导出/恢复 | 缺真实设备数据和完整协议；unsupported占位，不能验收 |

每项后续记录冻结部署组合、输入来源/哈希、次数/故障条件、时间线、原始帧、期望和实际结果。离线模型断言、界面树可见、端口相同、抓到某个ACK均不能单独判“原版RTFE兼容”。

### 11.3 附件差异处理清单

| 附件或旧设计条目 | 统一处理 | 落点 |
|---|---|---|
| Desktop/Host/Gateway分层及七职责 | 继承职责边界并补Data/DAQ/Platform所有权 | 2、8、10 |
| 固定内存内部接口和C#示例 | 修正为版本化逻辑契约，部署传输与技术栈沿用01/02 | 2.1、8.1 |
| 发现只写“原版文本” | 用当前PCAP补58字节请求、变化time、8200字段及独立应答 | 3 |
| 所有类型的word10均为长度 | 按类型分派；类型1不取不存在载荷，未知扩展保留 | 5 |
| 20000为接收最大长度 | 降为静态缓冲线索，本地资源上限独立配置待批准 | 2.4、5.1 |
| pendingGroups按接收顺序拼接，允许覆盖重复 | 改为单流单未完成组的保守候选；冲突/乱序/缺段不输出成功 | 6 |
| idle超时直接disconnected | 观察不足置degraded/unknown；若本地关闭仍保留远端未知 | 7.2 |
| 关闭socket就是Disconnect成功 | 仅本地资源关闭，原版远端协议及运行安全动作待证据 | 7.4、8.2 |
| invalid→verified及安全告警分类 | 状态独立，确认仅已读，严重等级和影响未知 | 7、9；RV-03 |
| unsupported作为通用结果或DAQ另造状态 | 对齐02/04，rejected+unsupported原因；任务与完整性分别建模 | 8.1、10.2/3 |
| 未知对象禁止存储 | 禁止业务投影但允许受控原始归档，不丢未知证据 | 5.3、8.4、10.1 |
| 770组回放即可上线或同ACK等于成功 | 仅候选离线结果，传输确认与业务/回读分列 | 5.4、6、11 |

### 11.4 跨册衔接和发布口径

本轮只修03正文、对应Markdown、必要图源与校核，不改01安装设计、02契约基线、04 SQL或05规则。RV-03通信语义澄清已落本册，05的COMM-UI-01仍待定点同步。RV-01/02涉及00/01旧D1至D8、33表和进度摘要，继续留统一收口阶段，不能为本任务覆盖其他分册。

维护和发布仍为V0.5。发布目录及ZIP只含8份DOCX，当前03替换前后核对所有其他分册哈希，保留并行成果。原始PCAP、Markdown、图源、PNG/PDF和校核只在维护/工作区保存，不进发布目录。

## 12 未完成项与流程任务交接

### 12.1 通信缺口及关闭条件

以下沿用P2的COMM-G01至G13并按03B至03H及本轮原件复算更新描述；取得部分正向证据不等于整项关闭。

| 缺口 | 当前影响和归因 | 关闭条件 |
|---|---|---|
| COMM-G01 发现及公告 | 有双向发现原件；多设备、身份过期、8200至8204公告依赖未知，主要是协议/软件实验缺口 | 多网卡/多设备原版窗口、完整字段与身份/时效规则 |
| COMM-G02 协商及端口 | 40/80和两应答明确；8502、完整失败/重试/资源回收未明 | 多轮冷/热Connect与Disconnect、端口冲突/占用及精确时间线 |
| COMM-G03 控制动作 | 无可靠Start/Stop/Hold等编码及效果，依赖完整设备业务条件 | 批准动作、原始请求/确认/业务反馈及实际设备状态 |
| COMM-G04 对象字典 | 树和局部文字不等于全量对象/参数/单位/引用序列化 | 原厂字典或原版只读/编辑往返、大对象及版本样本 |
| COMM-G05 确认和重组 | 有序号对应及候选770组；乱序/重复/丢段/回绕/18字节扩展未知 | 原件与受控故障对照，确认和业务响应分开核验 |
| COMM-G06 异常恢复 | 没有断网、重启、迟到反馈及未知命令恢复实测 | 可恢复现场、故障时间线、对账流程及无错误重放证明 |
| COMM-G07 多设备/Session | 部分Session通道为0，不能证明空闲/授权数量或互斥 | 全现场占用确认、多设备/多实例/Session并发和端口回收 |
| COMM-G08 兼容及Key | 同构建号和Key提示已见；固件/授权根因/功能范围未闭合 | 部署组合清单、合法授权核实、原厂/原版判据与回归 |
| COMM-G09 DAQ | 历史端口线索，无当前传输/格式/时标和黄金采样 | 真实会话、采样及通道/单位/时间/样本数/落盘/导出对账 |
| COMM-G10 管理面 | 已测维护路径不等于原版业务依赖，部分500另存 | 原版调用证据、目标必需接口和独立权限/失败策略 |
| COMM-G11 引导和时钟 | 热运行/配置线索不能覆盖冷启动；曾观察未同步 | 批准拓扑下冷启动、服务配置/冲突、时间源与同步精度验证 |
| COMM-G12 采集及来源 | 本轮四原件可读且哈希一致；历史18字节原件、独立镜像和更广覆盖仍缺 | 补原件/操作时间线，多采集点及已知正向流量检验；不再统称所有PCAP缺失 |
| COMM-G13 双平台 | 尚无重构Gateway/麒麟通信及规模/时序结果 | 冻结Windows/麒麟环境，同一原RTFE与代表负载执行相同矩阵 |

### 12.2 按条件安排后续验证

待原版软件实验包括多轮发现/协商、断开/关闭、端口释放、对象只读和多实例；需要可恢复软件环境、RTFE及明确现场状态，不一概等末端I/O。待样本包括历史18字节原件、对象/错误/并发分组、故障时间线及DAQ黄金文件。待实现包括内部IDL、会话事件循环、generation隔离、资源策略、原始证据存储、诊断与Host门禁，模型通过不证明这些服务已存在。

待实机包括控制动作、真实通道/标定/安全联动、运行变量和真实DAQ端到端；待目标环境包括麒麟网卡、权限、端口复用、计时、吞吐、长稳及恢复。每类都需记录证据完整性/准确性影响和单独关闭条件。当前不发起这些远程或现场动作。

### 12.3 交给07原子功能流程的稳定入口

| 后续流程 | 使用的本册规格 | 必保留的分支 |
|---|---|---|
| 发现候选 | 3、8.2 | 网卡失效、缺/重复字段、超时无观察、仅候选 |
| 连接与本地关闭 | 4、7.2/4、8.2 | profile不支持、端点冲突、结果未知、关闭不等于设备停止 |
| 帧观察与候选重组 | 5、6、8.3/4 | 类型1字段差异、未知尾部、乱序/缺段、只归档不投影 |
| 告警已读与授权观察 | 7、9 | 链路/授权/业务/安全独立，确认不解除事实、不自动重连/停机 |
| 控制和DAQ入口 | 7.3、10 | unsupported、设备副作用未知只对账、采样unknown/partial |

此表供流程任务追溯，不展开用户已排除的全系统模块与界面映射。本轮没有修改07，也没有把设备依赖分支画成已验证闭环。对应工作记录与待同步事项存于校核记录/通信整合差异与后续事项_20261105.md。

### 12.4 证据索引和适用版本

甲方意见来自甲方相关/Q/suggest/意见.docx；参考附件为SmarTEST上位机软件重构—通信分册完善开发方案.docx。附件不是厂商正式协议，也不是新增实机测试报告。

原版事实以软件资料/一级提取资料/P2中的03主记录、03B身份、03C管理面和时钟、03D Connect、03E告警/帧头修正、03F只读界面、03G候选分段及03H收口为依据；对应证据目录的脚本/JSON与本轮原始PCAP复算相互核对。P1通信文档、软件分析和历史原厂DAQ说明仅按各自版本引用，不冒充2022版同一次实测。

新系统架构及请求事件字段受01的3.1/5.9、02的3.7约束；原始观察/请求持久化与采样状态对齐04的4.4、4.5、4.10及4.11；05的7.14.21只作为RV-03后续同步入口。所有未确认线上字段和行为继续保留缺口，阶段性设计完成不等于原版RTFE通信已经复现。
