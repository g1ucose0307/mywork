from pathlib import Path
base = Path(r"C:/Users/Geng/Desktop/test/test/evidence")
gw = base / "BL-GW-001"
gw.mkdir(parents=True, exist_ok=True)

(gw / "trigger_card.md").write_text("""### 触发卡
- 日期：2026-09-07
- 操作者：Geng
- ID：BL-GW-001 / BL-RUN-001 前置
- 标题：Go Online 失败过程（停止联机尝试）
- BR 还是 BL：BL
- 严重级别：S0（环境阻塞）
- 待证一句话：联机失败是否可见、是否假成功、失败后状态是否停在 Off line。
- 样本：dynamic_test
- 角色：Administrator / 界面用户 Geng
- 联机：失败；本条之后不再重试 Go Online
- 前置条件：官方原版 v2023.1.4-b170；未改 Users.ini
- 唯一变量：发出 Go Online
- 正路径步骤：Operate Test 后 Go Online
- 反路径步骤：不适用（本条就是失败过程）
- 预期失败观察：会话被终止；界面 Off line；不进入 Startup/Start
- 必采证据：操作员原文、Diary 摘录、状态结论
- 风险注意：不再重复 Go Online
""", encoding="utf-8")

(gw / "operator_messages.txt").write_text("""ALERT: RTFE has terminated the session, Fatal RTFE harddisk problem: check harddisk or use -save configuration-
Go-Online command is terminated. Fatal error found in test configuration. Please check the Operator Messages, correct test settings and try again.
""", encoding="utf-8")

(gw / "timeline.md").write_text("""| 时间 | 步 | 动作 | 连接态 | 运行态 | 结果 |
|---|---|---|---|---|---|
| 2026-09-07 18:40:16.797 | 0 | Host 启动 | Off | Off | SmarTEST Host application started. v2023.1.4-b170 |
| 2026-09-07 18:40:44.649 | 1 | 用户 Go Online | 尝试连接 10.30.208.220 | Off | USER INPUT by Geng |
| 2026-09-07 18:40:44.764 | 2 | 下位机终止会话 | 断开 | Off | Fatal RTFE harddisk problem |
| 2026-09-07 18:40:44.807 | 3 | 系统 Go Offline | Off line | Off | Connection change initiated by system |
| 2026-09-07 18:40:44.820 | 4 | 命令终止 | Off line | Off | Go-Online command is terminated |
| 18:41:11 / 18:45:53 / 19:02:04 / 19:04:20 | 5 | 多次重复同一命令 | 均 Off line | Off | 同一 harddisk / terminated 模式，无一次 Online |
""", encoding="utf-8")

(gw / "note.md").write_text("""# BL-GW-001 Go Online 失败过程

## 1. 结论
- 一句话结论：Go Online 明确失败，没有假成功。界面停在 Off line，未进入 Startup/Start/Hold/Stop。失败原因原文是 Fatal RTFE harddisk problem，随后 Go-Online command is terminated。按操作者要求，本条之后不再重试联机。
- 置信状态：已确认（失败过程）
- 证据等级：L1（操作员消息 + Diary）
- 是否建议进入正式基线：可作为环境阻塞记录，不能当作 RUN 全轨迹通过
- 关联：BL-RUN-001、BL-RUN-002、BR-SG-001、P0-GW、P0-RUN

## 2. 环境
- 软件：C:\\Program Files (x86)\\Moog\\AeroTEST，v2023.1.4-b170
- 用户：Administrator / Diary 用户 Geng
- 项目：C:\\FcsTests\\dynamic_test
- 目标：rtfe 10.30.208.220
- 窗口：SmartBAR [Default] - SmarTEST.dynamic_test；TestExplorer DiskStorageSystem
- 操作者决定：直接记录失败，不再努力 Online

## 4. 步骤与观察
| 步 | 操作 | 期望 | 实际 | 证据 |
|---|---|---|---|---|
| 1 | Go Online | 成功或可见失败 | 可见失败，会话被 RTFE 终止 | operator_messages.txt |
| 2 | 看连接态 | 不假成功 | 系统自动 Go Offline，停在 Off line | timeline.md / BL-AUD-001/diary_excerpt.txt |
| 3 | 看是否进入 RUN | 失败则不应进入 | 未出现 Startup/Start | timeline.md |
| 4 | 停止重试 | 按操作者要求停手 | 本条之后不再 Go Online | 本 note |

## 5. 状态轨迹
见 timeline.md。多次重复均为同一失败，不增加新信息。

## 7. 结论判定
- 通过/不通过：失败过程记录通过；联机成功不通过
- 与台账：覆盖“连接失败原因可见、不得假成功”
- 已知例外：失败原因是 harddisk / test configuration，不是 Safeguarding 未配置。BR-SG-001 不能用这条当 SG 阻断证据
- 剩余缺口：DiskStorageSystem 未在失败当时截到 Store Active 值；按要求不再为取该值而联机
- 是否需要复测：否，除非硬件存储条件变化且操作者明确要求重新开测联机链

## 8. 附件
- operator_messages.txt
- timeline.md
- 交叉：evidence/BL-AUD-001/diary_excerpt.txt
- 交叉截图：evidence/BL-RUN-001/03_go_online_fatal.png
""", encoding="utf-8")

# freeze BL-RUN notes as blocked, not pending retry
(base / "BL-RUN-001" / "blocked.md").write_text("""# BL-RUN-001 冻结

Go Online 失败，RUN 全状态轨迹无法观察。
操作者 2026-09-07 决定：直接记录失败，不再尝试 Online。
本条置信：无法观察。失败过程见 evidence/BL-GW-001/。
""", encoding="utf-8")

(base / "BL-RUN-002" / "blocked.md").write_text("""# BL-RUN-002 冻结

未测到运行中超时。仅观察到 Go Online 明确 terminated，没有假成功。
操作者决定不再联机。完整超时场景仍无法观察。失败过程见 evidence/BL-GW-001/。
""", encoding="utf-8")

(base / "BR-SG-001" / "blocked.md").write_text("""# BR-SG-001 冻结

未执行 Startup。Go Online 已在 harddisk 失败处终止，不能解释为“因未配 SG 而阻断 Startup”。
操作者决定不再联机。本条保持待验证/无法用当前失败证明。
""", encoding="utf-8")

idx = (base / "_index.md").read_text(encoding="utf-8")
if "BL-GW-001" not in idx:
    lines = idx.strip() + "\n| BL-GW-001 | Go Online 失败过程 | BL | S0 | 已确认 | evidence/BL-GW-001/ | Geng | 2026-09-07 | 按要求不再重试联机 |\n"
    (base / "_index.md").write_text(lines, encoding="utf-8")
print("wrote", gw)
print([x.name for x in gw.iterdir()])
