# 反编译与静态分析脚本（阶段 1）

各项静态分析任务的**复现脚本**。它们与 `document/专项/` 下的报告一一对应，
作用是把"结论"变成"可复核的过程"。

## 清单

| 脚本 | 做什么 | 关联产出 |
|---|---|---|
| `_inspect_installer.py` | 安装包结构检查 | — |
| `unpack_nsis.py` | 解 NSIS 安装包（数据段起始 `0x11C00`） | `nsis_block0.bin`（不入 git） |
| `strings_block0.py` | 从 block0 提取 ASCII / UTF-16 字符串 | 字符串清单 |
| `scan_const.py` / `scan_dir.py` | 扫描 K1 常量（`3D7897E9A155` / `…A157`）与 `getProductKey`、`checkSmarTESTKey`、`fcsdll` 等符号 | 常量与符号位置 |
| `_pe_exports.py` | PE 导出表 | `fcsdll.dll` 导出清单 |
| `_decompile_core.py` / `_decompile_fcs.py` / `_decompile_helpers.py` / `_decompile_real.py` / `_decompile_subs.py` | IDA 9.1 反编译驱动（子函数 / 核心 / 辅助 / 目标函数） | `ida_out/`（不入 git） |
| `_dump_funcs.py` / `_follow.py` / `_ptrs.py` / `_rdata.py` / `_calls.py` / `_te_strings.py` | 反编译结果的辅助检索（函数清单、调用关系、指针、只读数据、字符串） | 分析记录 |
| `_getadapters.py` / `_getadapters.ps1` / `_gai_oneliner.ps1` | 用 `GetAdaptersInfo` 复现 `fcsdll.dll` 的 MAC 枚举顺序（判据 A） | `document/专项/安全与门禁/SmarTEST许可证校验机制说明.md` |
| `_make_license_report.py` | 生成许可证机制说明的 docx | 同上（`.docx`） |
| `_make_compare_report.py` | 由 `对比原始数据/` 生成对比报告 | `对比报告_安装包版vs移植版.*` |
| `_export_docx_pdf.py` / `_md_to_pdf.py` | docx / pdf 导出 | 各报告的 `.docx` / `.pdf` |
| `_subs.log` | 反编译过程日志 | — |

## ⚠️ 已知问题（搬入本目录时发现）

以下脚本内含**早期工作树的绝对路径** `C:\Users\yyy\orca\workspaces\DE\hack_setup\...`，
该工作树已删除，脚本**当前不能直接运行**：

| 脚本 | 位置 |
|---|---|
| `_make_license_report.py` | 第 9 行 `out_path` |
| `_export_docx_pdf.py` | 第 10、15 行（`docx` / `out_dir`） |

修复思路：把该常量改为基于 `Path(__file__).resolve().parents[2]`（仓库根）推导的目标路径。
**未修复前，这两个脚本仅作过程记录保留。** 同理，凡是脚本里写死的输出目录都需要按当前
仓库结构调整后再运行。

## 安全提示

`_getadapters.py` / `_getadapters.ps1` 里的**本机实测值**（ProductKey、生效网卡 MAC 前缀）
已改为**环境变量传入**（`OBSERVED_PK` / `SIBLING_PREFIX`），仓库内只保留占位符。
新增脚本请沿用这一做法，不要把机器指纹写进代码。
