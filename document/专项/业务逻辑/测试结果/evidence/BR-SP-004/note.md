# BR-SP-004 项目可加载（环境前提）

## 1. 结论
- 一句话结论：官方原版 TestExplorer v2023.1.4-b170 正在运行，窗口打开到 SmarTEST.Hardware.RTFE Systems。库内有演示台架 MAJOR-RIG EH101。这只是环境前提，不是 S0 业务确认。
- 置信状态：较强推断
- 证据等级：L2（进程路径、版本、库线索、重截窗口）
- 是否建议进入正式基线：否

## 2. 环境
- 原版根目录：C:\Program Files (x86)\Moog\AeroTEST
- 进程路径已核对
- 用户：Administrator
- RTFE：主机与仿真器配置均为 NOT_AVAILABLE

## 4. 步骤与观察
| 步 | 操作 | 期望 | 实际 | 证据 |
|---|---|---|---|---|
| 1 | 核对进程路径 | 官方原版 | 是 | D1_environment.md |
| 2 | 重截主窗口 | 非黑帧 | 715x637 非黑 | 01_before_state.png |
| 3 | 读库线索 | 有项目名 | MAJOR-RIG EH101 | sample_plan.md |
| 4 | 冻结样本A | 只读副本 | 已复制到 sample-A-backup | sample-A-backup/ |
| 5 | 联机/仿真 | 可用节点 | 无，未改配置 | conflict_list.md |

## 7. 判定
- 通过/不通过：环境可启动；项目是否当前打开仍待人工看图确认
- 剩余缺口：联机节点、样本B、普通账号、台账原稿
- 需要复测：是。具备节点后再做 P0-SG-01 / P0-RUN-01
