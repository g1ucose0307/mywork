# BL-GW-001 Go Online 失败过程

## 1. 结论
- 一句话结论：Go Online 明确失败，没有假成功。界面停在 Off line，未进入 Startup/Start/Hold/Stop。失败原因原文是 Fatal RTFE harddisk problem，随后 Go-Online command is terminated。按操作者要求，本条之后不再重试联机。
- 置信状态：已确认（失败过程）
- 证据等级：L1（操作员消息 + Diary）
- 是否建议进入正式基线：可作为环境阻塞记录，不能当作 RUN 全轨迹通过
- 关联：BL-RUN-001、BL-RUN-002、BR-SG-001、P0-GW、P0-RUN

## 2. 环境
- 软件：C:\Program Files (x86)\Moog\AeroTEST，v2023.1.4-b170
- 用户：Administrator / Diary 用户 Geng
- 项目：C:\FcsTests\dynamic_test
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
