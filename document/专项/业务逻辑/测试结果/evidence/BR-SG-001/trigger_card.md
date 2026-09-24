### 触发卡
- 日期：2026-09-06
- 操作者：Geng / Codex 协助
- ID：BR-SG-001
- 标题：SG 未配置时禁止 Startup
- BR 还是 BL：BR
- 严重级别：S0
- 待证一句话：未配置或无效 Safeguarding 时，Startup 必须被禁止，且不得进入运行。
- 样本：A=可运行；B=可破坏 SG。当前均未冻结。
- 角色：Administrator（缺口：无普通操作员）
- 联机：当前 hw_config 全 NOT_AVAILABLE，本卡暂不能执行联机步骤
- 前置条件：官方原版 C:\Program Files (x86)\Moog\AeroTEST；版本 v2023.1.4-b170；未改 Users.ini
- 唯一变量：Safeguarding 是否有效配置
- 正路径步骤：
  1. 恢复样本
  2. 样本 A：有效 SG；Owner；尝试联机后点 Startup，应允许进入后续状态。
- 反路径步骤：
  1. 恢复样本
  2. 样本 B：清空/无效 SG；其余不变；点 Startup，应拒绝并提示原因，运行态不变。
- 预期成功观察：允许动作发生，状态按预期前进，日志有对应成功记录
- 预期失败观察：禁止/超时/拒绝，状态不前进，有原因提示或日志
- 必采证据：操作前状态图、动作图、结果图、log_excerpt.txt、timeline.md
- 风险注意：S0 项未备份不改安全配置；无联机不得标已确认
