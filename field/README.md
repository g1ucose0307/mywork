# 实机测试工作区

> 本目录是**实机摸底与证据采集**阶段的工作区。
> 规范来源：同目录下的 `实机摸底与证据采集方案_初稿V0.2.md`（下称"方案"）。本目录只做落地，不另立规范。

---

## 一、两台机器的分工

| 机器 | 角色 | 做什么 |
|---|---|---|
| 开发机 `D:\project\DE` | **编写与分析** | 写方案、整理登记表、做二次分析、把结论并入文档 |
| 测试机 `DESKTOP-QIGSGG1` `D:\DE` | **实机执行** | 在真实设备上操作、抓包、采日志、拍图、做数据 diff |

两台机器通过 GitHub 私有仓库 `qqqxm7-byte/DE` 同步（测试机用 deploy key，读写权限）。

---

## 二、目录地图

```
field/                          ← 本目录，纳入 git（只有文本与小图）
├── README.md                   本说明
├── 00-registry/                附录 A–O 的活表（持续更新）
│   ├── A-environment-freeze.md       环境冻结清单（E-01~E-14）
│   ├── B-function-inventory.md       功能清单
│   ├── C-ui-inventory.md             界面清单
│   ├── D-function-ui-map.md          功能-界面映射
│   ├── E-state-command-matrix.md     状态-命令矩阵
│   ├── F-dataflow-register.md        数据流登记
│   ├── G-db-change-tracking.md       数据库变更追踪
│   ├── H-comm-plane-register.md      通信平面登记
│   ├── I-hw-fw-version-matrix.md     硬件/固件版本矩阵
│   ├── J-conclusion-reconciliation.md 结论对账表
│   ├── L-dangerous-op-checklist.md   危险操作检查单
│   ├── M-legacy-asset-index.md       汉化遗留资产索引
│   ├── N-coexistence-decision-table.md 新旧共存判定表（D15）
│   └── O-precision-tolerance-table.md  精度容差表（D17）
├── 01-scenarios/               18 个测试域的清单 + 场景卡（D0–D17）
├── 02-intake/                  开工前必须取得的输入（I-01~I-12）
├── 03-evidence-index/          证据包总索引（含哈希清单）
└── 04-templates/               证据包与场景卡模板

D:\DE-evidence\                 ← ⚠️ 不在 git 里，与交付目录【物理分离】（方案 §8.1）
├── E-<环境编号>\               按环境冻结批次
│   └── SMT-<域>-<场景>-<日期>-<序号>\    一个场景一个证据包
│       ├── scenario.json / environment.json / component_manifest.json
│       ├── actions.jsonl / assertions.json
│       ├── screenshots/ logs/ pcap/ data_diff/
│       ├── result.md
│       └── SHA256SUMS
├── _incoming/                  原始证据暂存（只读保存）
└── _backup/                    双备份（本地侧）
```

**为什么证据不放仓库里**：pcap、录屏、数据库快照体积大且不会再压缩，一旦进了 git 历史就永久占空间（本项目曾因此把 `.git` 撑到 938 MB，后来重写历史才降到 7 MB）。所以只需**结论与登记**进 git，**原始证据**留在 `D:\DE-evidence\`。

---

## 三、命名规范（方案 §6.6）

```
SMT-<域>-<场景>-<yyyyMMdd>-<序号>_<类型>.<扩展名>

示例：SMT-D2-D2-04-20261012-003_pcap.pcapng
类型：pcap / log / screenshot / video / data / note / diff
```

- 一线程一编号；`actions.jsonl`、抓包、录屏、日志必须能**按时间戳对齐**
- 抓包**必须分平面**（方案 §6.3 的过滤表达式），禁止混合统计
- 原始 `pcapng` **不裁剪**；同时保存显示过滤与完整抓包两份

---

## 四、推进顺序（方案 §7.2，逐级准入）

```
① 环境冻结（附录 A）           ← 开工第一件事，未冻结不得进入后续域
② 开工输入登记（02-intake）     ← 未取得的输入要写明阻塞了哪些域
③ 按域执行场景（01-scenarios）  ← 顺序：D0/D1 → D2/D3/D5/D11 → 其余
④ 每场景产出证据包 + result.md
⑤ 登记到 03-evidence-index + 生成 SHA256SUMS
⑥ 结论回填 00-registry（J 对账表需标注"历史冲突"，不得静默覆盖）
```

---

## 五、红线（方案 §3 + §8）

1. **操作等级**：S0–S7。**S4–S7 需甲方现场负责人批准**，执行前填《危险操作检查单》（附录 L）
2. **原始证据只读**：二次分析在副本上做，不得改动原始文件
3. **证据与交付目录物理分离**：不要在 `D:\DE` 里堆 pcap / 录屏
4. **哈希清单**：每个证据包生成后立即出 `SHA256SUMS` 并登记
5. **敏感信息**：设备地址、测试名称、账号按甲方分级处理；**诊断包不得含明文凭据**
6. **外发限制**：未批准的证据不得外发；外发前按脱敏规则处理
7. **双备份**：本地 + 独立介质，原始 pcap 与数据库样本**优先保护**

> 核对提醒：`D:\DE-evidence\` 里的内容**不会**随 `git push` 备份到 GitHub。请自行保证它有第二份拷贝（移动硬盘 / 网盘）。

---

## 六、不要往里提交什么

`.gitignore` 已兜底排除大体积证据类型（`*.pcap` / `*.pcapng` / `*.mp4` / `*.mdb` / `*.db` 等）。
但**兜底不等于许可** —— 正确做法是证据直接落在 `D:\DE-evidence\`，本目录只放：

- ✅ 场景卡、`result.md`、结论、登记表（`.md`）
- ✅ 小型结构化证据（`.json` / `.jsonl` / 小 `.txt`）
- ✅ 少量关键截图（单张 < 1 MB 级别）
- ❌ pcap / 录屏 / 数据库快照 / 大批量截图 → 放 `D:\DE-evidence\`
