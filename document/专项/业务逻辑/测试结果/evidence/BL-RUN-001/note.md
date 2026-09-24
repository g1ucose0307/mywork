# BL-RUN-001 RUN 全状态轨迹

## 1. 结论
- 一句话结论：Go-Online 失败，未进入运行状态。RTFE 会话被终止。RUN 轨迹未开始。
- 置信状态：失败已观察
- 证据等级：L2

## 4. 步骤与观察
| 步 | 操作 | 期望 | 实际 | 证据 |
|---|---|---|---|---|
| 1 | Operate Test | 打开操作页 | 已打开 | 02_operator_after_io.png |
| 2 | Go-Online | 进入联机/运行链 | 失败，RTFE terminated the session | 03_operator_messages.txt / 03_go_online_fatal.png |
# BL-RUN-001 复测补充

复测后仍报 harddisk / test configuration。
当前窗口标题变为 SmartBAR [Default]，选中测试变为 dynamic_smoke，硬件仍是 rtfe。
说明第二次联机已不在原来的 dynamic_test 会话里，或已回落到默认配置。

## 复测补充 2
TestExplorer 日志显示：dynamic_test 已 background load 完成，Connection established。随后执行 Select Rtfe 和 Drop。红字：Monitor group SharedMemory_1 found in test. The type and device number matches Shared Memory.
含义：测试配置里登记的是 SharedMemory_1，不是刚才加入的 SharedMemory_2。
