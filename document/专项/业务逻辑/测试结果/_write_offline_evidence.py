from pathlib import Path
base = Path(r"C:/Users/Geng/Desktop/test/test/evidence")
for d in ["BL-AUD-001", "BR-IAM-001", "BR-PM-005", "BR-DATA-001"]:
    (base / d).mkdir(parents=True, exist_ok=True)

(base / "BL-AUD-001" / "trigger_card.md").write_text("""### 触发卡
- 日期：2026-09-07
- 操作者：Geng
- ID：BL-AUD-001
- 标题：审计字段是否可追到谁、何时、做了什么、结果如何
- BR 还是 BL：BL
- 严重级别：S1
- 待证一句话：一次短操作后，Diary 至少能追到操作者、时间、动作和结果。
- 样本：dynamic_test
- 角色：Administrator / 界面用户 Geng
- 联机：失败后的离线可读日志
- 前置条件：不改 Users.ini；不继续 Go Online
- 唯一变量：读取已有 Diary
""", encoding="utf-8")

(base / "BL-AUD-001" / "diary_excerpt.txt").write_text("""source: C:\\FcsTests\\dynamic_test\\diary\\DIARY_2026-09-07_18.40.16_V71.DIARY.001
record size: 1880 bytes, 21 records

2026-09-07 18:40:16.797 | ACS_UI | UNKNOWN USER | SmarTEST Host application started. version v2023.1.4-b170
2026-09-07 18:40:44.649 | ADMIN | Geng | USER INPUT | Go Online | Connecting to 10.30.208.220
2026-09-07 18:40:44.764 | DSS | Geng | ALERT | RTFE has terminated the session, Fatal RTFE harddisk problem: check harddisk or use -save configuration-
2026-09-07 18:40:44.807 | ADMIN | Geng | Connection change initiated by system | Go Offline | Disconnecting from hardware
2026-09-07 18:40:44.820 | ACU | Geng | ALERT | Go-Online command is terminated. Fatal error found in test configuration.
2026-09-07 18:41:11 / 18:45:53 / 19:02:04 | same Go Online -> harddisk ALERT -> Go Offline pattern repeated
2026-09-07 19:02:34.846 | ACS_UI | Geng | Monitor group SharedMemory_1 found in test.
2026-09-07 19:04:20.171 | ADMIN | Geng | USER INPUT | Go Online | Connecting to 10.30.208.220
2026-09-07 19:04:20.414 | ADMIN | Geng | Go Offline
2026-09-07 19:04:20.435 | ACU | Geng | Go-Online command is terminated. Fatal error found in test configuration.
""", encoding="utf-8")

(base / "BR-IAM-001" / "users_roles.txt").write_text("""Users.ini: C:\\Program Files (x86)\\Moog\\AeroTEST\\Users.ini
[Administrator]
Role=Administrator,

Roles.ini: C:\\Program Files (x86)\\Moog\\AeroTEST\\Roles.ini
[Administrator]
Comment=Administrator

Only one local account exists. Users.ini was not modified.
""", encoding="utf-8")

(base / "BR-IAM-001" / "trigger_card.md").write_text("""### 触发卡
- 日期：2026-09-07
- ID：BR-IAM-001
- 标题：权限矩阵最小集（离线）
- 待证一句话：本机是否存在可切换的第二角色。
- 联机：否
""", encoding="utf-8")

(base / "BR-IAM-001" / "note.md").write_text("""# BR-IAM-001 权限矩阵最小集

## 1. 结论
- 一句话结论：本机 Users.ini / Roles.ini 只有 Administrator。无法做 Owner vs 普通操作员对照。
- 置信状态：无法观察
- 证据等级：L1
- 是否建议进入正式基线：否

## 7. 判定
- 本条无法完成矩阵。补测条件：增加非管理员账户。
""", encoding="utf-8")

(base / "BR-PM-005" / "trigger_card.md").write_text("""### 触发卡
- 日期：2026-09-07
- ID：BR-PM-005
- 标题：打开损坏/不完整测试不得进入可执行上下文
- 样本：C:\\FcsTests\\broken_test_BRPM005
- 联机：否
""", encoding="utf-8")

(base / "BR-PM-005" / "note.md").write_text("""# BR-PM-005 打开损坏测试

## 1. 结论
- 一句话结论：对照损坏样本已准备：C:\\FcsTests\\broken_test_BRPM005，test.db 已破坏。当前软件仍打开完好的 dynamic_test。界面 Open Test 尚未做，不标已确认。
- 置信状态：待验证
- 证据等级：L2
- 是否建议进入正式基线：否

## 7. 判定
- 未完成界面步。下一步：Open Test 指向 broken_test_BRPM005，记录拒绝文案后关闭。
""", encoding="utf-8")

(base / "BR-DATA-001" / "data_before.txt").write_text("""PROJECT_NAME=dynamic_test
SECURITY_LEVEL=LOW
RUN_MODE=0
TOTAL_NUMBER_OF_SAFEGUARDING_CHANNELS=0
HARDWARE_DEVICE_IP=10.30.208.220
TEST_CONTROL=MANUAL
SPECTRUM_NAME=TestSpectrum
CONTROL_SYSTEM_NAME=ControlSystem
AUTOMATIC_STORAGE_ON_FAILSAFE=TRUE

monitor groups:
1 Shared Memory SHARED_MEMORY device 6 MODE OFF
2 SharedMemory_1 SHARED_MEMORY device 1 MODE ON
3 SharedMemory_3 SHARED_MEMORY device 3 MODE ON
4 SharedMemory_2 SHARED_MEMORY device 2 MODE ON
5 Unknown NO_BOARD_SELECTED MODE ON

spectrum_check_results 2026-9-7 19:4:20: SAFETY LIMIT CHECK PASSED
Note: SG channel count is 0, but spectrum check still PASSED.
""", encoding="utf-8")

(base / "BR-DATA-001" / "trigger_card.md").write_text("""### 触发卡
- 日期：2026-09-07
- ID：BR-DATA-001 / BL-DATA-001
- 标题：修改后旧验证是否失效（离线可读部分）
- 联机：否
""", encoding="utf-8")

(base / "BR-DATA-001" / "note.md").write_text("""# BR-DATA-001 / BL-DATA-001 修改后失效

## 1. 结论
- 一句话结论：库可离线读出项目名、谱名、安全通道数=0、谱检查 PASSED。还不能证明改配置后旧验证失效。谱检查 PASSED 与 SG 通道数=0 并存，是待解释冲突。
- 置信状态：待验证
- 证据等级：L2
- 是否建议进入正式基线：否

## 7. 判定
- 不通过（生命周期名称仍未知）。下一步：界面改一处非运行配置并保存，记录状态名；不要 Startup。
""", encoding="utf-8")

(base / "_index.md").write_text("""# 证据索引

更新时间：2026-09-07
取证对象：C:\\Program Files (x86)\\Moog\\AeroTEST（官方原版）。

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
""", encoding="utf-8")

print("done")
for d in ["BL-AUD-001", "BR-IAM-001", "BR-PM-005", "BR-DATA-001"]:
    print(d, [x.name for x in (base/d).iterdir()])
