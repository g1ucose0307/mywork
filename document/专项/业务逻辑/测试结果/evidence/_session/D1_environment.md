# D1 环境准备记录 2026-09-06

- 操作者：Geng / Codex 协助
- 原版根目录（本轮唯一取证对象）：C:\Program Files (x86)\Moog\AeroTEST
- 可执行文件：C:\Program Files (x86)\Moog\AeroTEST\TestExplorer\TestExplorer.exe
- 软件版本：FileVersion=v2023.1.4-b170；体积 10868224 字节；文件时间 2024-04-23 22:35:16
- 当前进程已确认来自该目录：
  - PID 576 TestExplorer.exe
  - PID 7060 TestExplorer.exe /workspaces /mode manager /group SmarTEST /app SmartBAR
  - PID 25980 smartest.exe
- 窗口标题：TestExplorer - SmarTEST.Hardware.RTFE Systems；SmartBAR - SmarTEST
- 桌面汉化包路径仅作对照，本轮不作为原版证据源，不混用。
- OS 时钟：2026-09-06
- 日志：C:\Program Files (x86)\Moog\AeroTEST\TestExplorer\Logs\（最近一次 2026-06-08）
- 用户：Users.ini 仅 Administrator
- 角色：Roles.ini 仅 Administrator
- RTFE：hw_config.xml 全部 Node Enabled=NOT_AVAILABLE，IP=0.0.0.0
- 数据库：SmarTEST Database 目录存在
- 仿真器：SmarTEST Hardware Emulators 目录存在，尚未确认可替代真机

## 准备清单对照

| 项 | 状态 | 说明 |
|---|---|---|
| 原版软件与版本已记录 | 完成 | 官方安装目录 v2023.1.4-b170 |
| 测试机系统时钟正确 | 完成 | |
| 可恢复样本 A/B | 部分 | 尚未冻结运行项目副本 |
| Owner + 普通操作员 | 缺口 | 只有 Administrator |
| 联机或仿真 | 缺口 | 无可用 RTFE 节点 |
| 日志位置已知 | 完成 | 官方 Logs |
| 截图 | 已重截 | PrintWindow；查看器预览不稳定，文件非黑帧 |
| 通信抓包 | 预留 | 无联机不抓包 |
| 证据根目录 | 完成 | evidence/ |
| 台账可编辑 | 缺口 | 未见首轮基线草稿 |
