# SmarTEST UI-C02 同源 Qt 最小窗口

依据 [UI-C02 V0.2 任务单](../../../docs/ui/stages/UI-C02/01_需求分析.md)。窗口使用同一份 C++17 源码和内置资源。两端的可执行目标均为 `smartest-c02`，Qt 直接依赖为 Core、Gui、Widgets。界面状态来自进程内固定 Mock 样本，输入和语言选择也只保留在当前进程。

## 固定源码和日志

从同一交付包取出 `ui/demo/c02/` 和 `source.sha256`，保留相对目录结构。Windows 使用纯 ASCII 根路径，例如 `C:/work/smartest-ui`，工具链与生成物路径也使用 ASCII。下面的命令使用 Bash，由该根目录开始。交付包内的清单按原始字节校验，复制或解包时保留行尾。

```bash
set -o pipefail
export C02_VERSION=c02-v0.2-r1
export C02_PLATFORM=windows-ucrt64   # 麒麟桌面改为 kylin-x11
C02_ROOT="$PWD"
evidence="$C02_ROOT/output/ui-c02/$C02_VERSION/$C02_PLATFORM"
mkdir -p "$evidence"

run_logged() {
  local log="$1" rc
  shift
  { printf '$'; printf ' %q' "$@"; printf '\n'; "$@"; } 2>&1 | tee "$evidence/$log"
  rc=${PIPESTATUS[0]}
  printf 'exit=%s\n' "$rc" | tee -a "$evidence/$log"
  return "$rc"
}

run_logged source-check.log sha256sum --check --strict source.sha256
```

核对每个文件均为 `OK` 且退出码为 0 后再构建。每端首轮使用空构建目录 `output/ui-c02/build/<预设名>/`。已有构建可保留在原处，使用另一份同样校验过的新目录执行首轮步骤。

## Windows · UCRT64

在实际登录的 Windows 11 x64 桌面打开 MSYS2 UCRT64 终端。目标组合为 MinGW GCC 16.2、Qt 6.12.0、CMake 4.4.4 和 MinGW Makefiles。按本机安装位置填写路径。将 CMake 和应用的 PATH 限定为 UCRT64 与系统目录，使 MinGW Makefiles 使用对应的本机命令解释器及工具。保存当前显示设置，并在首次运行前应用 100% 缩放。

```bash
export C02_QT_PREFIX="$(cygpath -am /ucrt64)"
export C02_CXX="$C02_QT_PREFIX/bin/g++.exe"
export C02_BUILD_TOOL="$C02_QT_PREFIX/bin/mingw32-make.exe"
cmake_bin="$C02_QT_PREFIX/bin/cmake.exe"
winroot="$(cygpath -u "$SYSTEMROOT")"
native_path="$(cygpath -u "$C02_QT_PREFIX")/bin:$winroot/System32:$winroot"

run_logged windows.log cmd.exe //c ver
run_logged session.log printenv MSYSTEM PROCESSOR_ARCHITECTURE C02_QT_PREFIX
run_logged cmake-version.log env PATH="$native_path" "$cmake_bin" --version
run_logged compiler-version.log env PATH="$native_path" "$C02_CXX" --version
run_logged generator-version.log env PATH="$native_path" "$C02_BUILD_TOOL" --version

cd "$C02_ROOT/ui/demo/c02"
run_logged configure.log env PATH="$native_path" "$cmake_bin" --preset windows-ucrt64
run_logged build.log env PATH="$native_path" "$cmake_bin" --build --preset windows-ucrt64
demo="$C02_ROOT/output/ui-c02/build/windows-ucrt64/smartest-c02.exe"
run_logged run-100.log env PATH="$native_path" QT_FORCE_STDERR_LOGGING=1 "$demo"
```

每步核对退出码。Qt DLL 与编译器运行库从同一 UCRT64 环境加载。若启动报告缺 DLL 或平台插件，记录退出码和完整提示，按原摸底机的已确认运行配置核对 DLL，包括回填的 `libz-1.dll`、`zlib1.dll`。可在启动命令的 `env` 参数中加入 `QT_DEBUG_PLUGINS=1` 复查。输入法取证使用微软拼音。

## 银河麒麟 · X11

在银河麒麟 V10 SP1 2503 x86_64 的实际 X11 登录桌面打开终端。目标组合为 Qt 6.5.2、GCC 9.3.0、CMake 3.27.9、Ninja 1.10.0，以及同一 SDK 的 Fcitx Qt6 插件。下面路径按原摸底机普通用户目录示例填写。保存当前显示设置，并确认首次运行使用 100% 缩放。

```bash
kit="$HOME/aline-target-20261117/output"
export C02_QT_PREFIX="$kit/qt-sdk/6.5.2/gcc_64"
export C02_SYSROOT="$kit/toolchain"
export C02_CXX="$C02_SYSROOT/usr/bin/g++-9"
export C02_BUILD_TOOL="$C02_SYSROOT/usr/bin/ninja"
cmake_bin="$kit/cmake-3.27.9-linux-x86_64/bin/cmake"
# 按目标机原工具链已确认的附加参数填写。没有附加参数时留空。
export C02_CXX_FLAGS=''
export C02_EXE_LINKER_FLAGS=''

run_logged system.log cat /etc/os-release
run_logged architecture.log uname -m
run_logged session.log printenv XDG_SESSION_TYPE
run_logged cmake-version.log "$cmake_bin" --version
run_logged compiler-version.log "$C02_CXX" --version
run_logged generator-version.log "$C02_BUILD_TOOL" --version
run_logged toolchain-settings.log printenv C02_QT_PREFIX C02_SYSROOT C02_CXX_FLAGS C02_EXE_LINKER_FLAGS

cd "$C02_ROOT/ui/demo/c02"
run_logged configure.log "$cmake_bin" --preset kylin-x11
run_logged build.log "$cmake_bin" --build --preset kylin-x11

export QT_QPA_PLATFORM=xcb
export QT_IM_MODULE=fcitx
export QT_PLUGIN_PATH="$C02_QT_PREFIX/plugins"
export LD_LIBRARY_PATH="$C02_QT_PREFIX/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
plugin="$QT_PLUGIN_PATH/platforminputcontexts/libfcitxplatforminputcontextplugin-qt6.so"
run_logged fcitx-plugin.log sha256sum "$plugin"
demo="$C02_ROOT/output/ui-c02/build/kylin-x11/smartest-c02"
run_logged run-100.log "$demo"
```

预设从环境读取 sysroot、编译参数和链接参数。如果原工具链使用 `-B`、库搜索目录或 `-Wl,-rpath-link,...`，按目标机已验证的实际值放入对应变量，并把生效值记录到 `toolchain-settings.log`。运行时在实际桌面会话中保留上述 Qt 库和插件环境。遇到插件异常时，可执行 `run_logged plugin-debug.log env QT_DEBUG_PLUGINS=1 "$demo"`。记录 KySec 启用状态，遇到阻拦按目标机既有文件信任流程处理并登记。

## 操作和证据

每次运行在窗口打开后保存首屏，使用窗口关闭按钮正常退出，核对运行日志末尾的 `exit=0`。日志记录 Qt 构建与运行版本、平台插件、样本 ID、状态、语言、切换时的焦点控件和窗口读数。输入框原文可在使用测试文本时截图或录屏核对。

| 判据 | 操作和证据 |
|---|---|
| AC-001 | 核对源码哈希、配置与构建退出码。保存首屏、运行版本和正常关闭日志，登记实际系统、架构、工具版本和启动环境。 |
| AC-002 | 启动后记录 `connected`（模拟已连接、模拟链路可用），依次切换 `disconnected`（模拟断连、模拟链路中断）、`unknown`（模拟状态未知、模拟快照缺少连接状态）并切回 `connected`。记录每一步的界面和 Mock 标识。 |
| AC-003 | 选择 `unknown`，在输入框上屏「中文输入」。留在输入框，按 `Ctrl+L` 切为英文，再按一次恢复中文。记录两次的输入、样本与 `focus=testInput`，然后继续输入。再用鼠标点击语言按钮，确认语言、原文和样本。 |
| AC-004 | 另一次启动时加 `--missing-key-demo`。Windows 执行 `run_logged missing-key.log env PATH="$native_path" QT_FORCE_STDERR_LOGGING=1 "$demo" --missing-key-demo`，麒麟执行 `run_logged missing-key.log "$demo" --missing-key-demo`。切到 en-US 后，`ui.c02.note` 显示「样本保存在本地。」，日志应为 `target=en-US adopted=zh-CN`。同次核对标题 `ui.c02.title` 的 `target=en-US adopted=en-US`。随工程的 `resources/missing-key-case.json` 在加载阶段从英文表移除普通键，窗口的资源解析路径保持一致。常规启动同一键显示 `Samples are stored locally.` |
| AC-005 | 在记录的原生缩放档上启用本机中文输入法。输入 `zhongwen`，记录组合与候选框，主动选择「中文」上屏，再继续编辑。保存候选出现与提交后的截图或连续录屏，登记实际候选和输入法。 |
| AC-006 | 收起样本下拉列表后从样本选择开始，按 Tab 循环「样本选择 → 测试文本 → 切换语言」，Shift+Tab 逆序，记录焦点可辨识情况。聚焦样本选择用上下键切样本，聚焦语言按钮用 Space 切换，再用 Tab 返回输入框。用鼠标分别操作样本下拉和语言按钮，记录结果。 |
| AC-007 | Windows 在系统显示设置分别应用 100% 和 150%，麒麟在系统显示设置应用 100% 和 125% 并按要求重新登录。逐档重新启动，修改日志名为 `run-150.log` 或 `run-125.log`，并以同一组启动环境保留 `run-100.log`。每档收集系统缩放和原生分辨率截图、应用的初始与最小窗口截图。拖窗口边角到布局允许的最小尺寸，分别核对中英文并采集 `client`、`dpr` 和字体日志。应能使用输入、样本和语言控件，且状态原因和 Mock 标识完整可读。 |

窗口读数来自 Qt 的客户区宽高和 `QWindow::devicePixelRatio()`。客户区使用逻辑像素，窗口装饰由系统另计。日志的 `screenLogical` 为 Qt 逻辑屏幕尺寸，显示设置提供物理分辨率。字体字段记录 Qt 为输入控件解析到的字体族与字号。取证前核对缩放覆盖变量或命令行参数为空，例如 `QT_SCALE_FACTOR`、`QT_SCREEN_SCALE_FACTORS`、`QT_FONT_DPI` 和 `QT_SCALE_FACTOR_ROUNDING_POLICY`。使用实际 DPR 比对 Windows 的 1.0 / 1.5 和银河麒麟的 1.0 / 1.25，遇到差异保留设置和读数交主控。取证后恢复原系统显示设置。

截图和录屏放入对应的 `evidence` 目录，文件名标出 AC、缩放档和场景。与日志一起记录交付版本、平台和时间，换机复核时一并转存。
