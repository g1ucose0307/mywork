# 证据采集自动化脚本（留档）

> 来源：基准机 `C:\DE_ui\*.ps1`（SSH + 计划任务 Interactive 驱动 UIA/截图/点击）。
> 留档日期：2026-10-12；共 **62 个脚本**（本目录）。原始位置仍在基准机 `C:\DE_ui\`。
> 说明：脚本内的窗口坐标依赖当时的窗口几何，重跑前需按 UIA 重新定位（踩坑记录见《界面盘点走查清单》§9）。

## A. 基础工具
| 脚本 | 用途 |
|---|---|
| `de_act.ps1` | 通用动作：截图 + UIA 导出 + 可选点击（按坐标或控件名）；`-Name` 指定输出前缀 |
| `de_capture.ps1` | 纯截图/UIA 采集 |
| `de_click.ps1` | 单次点击（坐标/控件名） |
| `de_dump.ps1` | UIA 树导出（早期版本，含脚本级变量作用域踩坑） |
| `de_chk.ps1` | 现场状态核对（进程/顶层窗口/截图） |
| `de_fit.ps1` / `de_fit2.ps1` | 窗口尺寸/位置适配（2020×1290 避让任务栏） |
| `ui_probe.ps1` / `ui_probe2.ps1` / `de_probe_patterns.ps1` | UIA 控件结构探查 |
| `diag.ps1` | 诊断信息采集 |
| `launch_smartbar.ps1` | 以 `/workspaces /mode manager /group "SmarTEST" /app "SmartBAR"` 启动 SmartBAR |

## B. 菜单走查（批次 1）
`de_menus.ps1`、`de_menu_one.ps1`、`de_menu_two.ps1`

## C. 批量走查（批次 1）
`de_batch1.ps1` … `de_batch11.ps1`

## D. 证据归档
`de_archive.ps1`、`de_archive2.ps1`、`de_archive3.ps1`、`build_pack.ps1`

## E. 新建 Rig 原版实验（2026-10-07）
`de_exp1.ps1`（对话框定位失败初版）、`de_exp1b.ps1`（80 字符首测）、`de_exp2.ps1`（短名成功路径）、`de_exp3.ps1`（80 字符复测）、`de_exp5.ps1`（32/50/51/64 长度批次）、`de_exp6.ps1`（51/中文/非法字符）、`de_exp7.ps1`（重名与大小写）

## F. 删除、回滚与重启
`de_del1.ps1`（删除确认框结构）、`de_del2.ps1`（批量删除）、`de_del4.ps1`（UIA 动态定位按钮）、`de_del5.ps1`（重名删除复核）、`de_restore.ps1`（快照回滚）、`de_rollback.ps1`（静态样本回滚）、`de_restart.ps1`、`de_smartbar.ps1`

## G. 界面走查批次 2（2026-10-07）
`de_walk1.ps1` … `de_walk12.ps1`（加载测试、Safeguarding、Define Spectrum、通道属性四页签、谱条件/子节、导入导出、Operator Window、静态样本）、`de_tools.ps1`（Security Server Console / Acs Dump / SmcProxyManager）

## H. 证据包生成
`e03_make.ps1`（端口）、`e04_make.ps1`/`e04_fin.ps1`（批次 2）、`e05_make.ps1`（静态样本）

## 复现要点（踩坑记录）
1. 计划任务须 `-LogonType Interactive -RunLevel Highest`，否则看不到桌面会话窗口；
2. PowerShell 脚本必须 UTF-8 **BOM** 或走 `-EncodedCommand`（中文注释/字符串）；
3. `foreach($x in Func())` 在 PS 5.1 下是语法错误，改 `foreach($x in Func)`；
4. 函数内 `$log += ...` 不会写父作用域，须 `$script:log`；
5. 脚本内 `SetProcessDPIAware()`；屏幕 2560×1440 @125%。
