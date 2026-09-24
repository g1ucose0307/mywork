# 证据索引

更新时间：2026-09-07
取证对象：C:\Program Files (x86)\Moog\AeroTEST（官方原版）。

| ID | 标题 | 类型 | 严重级 | 置信 | 证据路径 | 操作者 | 日期 | 缺口 |
|---|---|---|---|---|---|---|---|---|
| BR-SG-001 | SG 未配置时禁止 Startup | BR | S0 | 待验证 | evidence/BR-SG-001/ | Geng | 2026-09-06 | 失败原因是 harddisk 不是 SG |
| BR-SG-002 | 默认阈值不可当作已配置 | BR | S0 | 待验证 | evidence/BR-SG-002/ | Geng | 2026-09-06 | 同上 |
| BL-SG-001 | Failsafe 进入与恢复 | BL | S0 | 无法观察 | evidence/BL-SG-001/ | Geng | 2026-09-06 | 需运行中故障注入 |
| BL-RUN-001 | RUN 全状态轨迹 | BL | S0 | 无法观察 | evidence/BL-RUN-001/ | Geng | 2026-09-07 | Go Online 失败 |
| BL-RUN-002 | 命令超时不得假成功 | BL | S0 | 无法观察 | evidence/BL-RUN-002/ | Geng | 2026-09-07 | 需可阻断通信 |
| BR-SP-004 | 项目可加载（环境前提） | BR | S2 | 较强推断 | evidence/BR-SP-004/ | Geng | 2026-09-06 | 需人工核图 |
| BL-AUD-001 | 审计字段 | BL | S1 | 已确认 | evidence/BL-AUD-001/ | Geng | 2026-09-07 | 无第二账户 |
| BR-IAM-001 | 权限矩阵最小集 | BR | S0 | 无法观察 | evidence/BR-IAM-001/ | Geng | 2026-09-07 | 仅 Administrator |
| BR-PM-005 | 打开损坏测试 | BR | S1 | 待验证 | evidence/BR-PM-005/ | Geng | 2026-09-07 | 界面 Open 未做 |
| BR-DATA-001 | 修改后失效 | BR | S1 | 待验证 | evidence/BR-DATA-001/ | Geng | 2026-09-07 | 未做改配置对照 |
| BL-GW-001 | Go Online 失败过程 | BL | S0 | 已确认 | evidence/BL-GW-001/ | Geng | 2026-09-07 | 按要求不再重试联机 |
