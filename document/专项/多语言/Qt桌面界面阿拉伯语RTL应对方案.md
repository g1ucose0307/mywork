# Qt 桌面界面阿拉伯语（RTL）应对方案

| 项 | 内容 |
|---|---|
| 文档定位 | Qt Widgets / Qt Quick 桌面客户端的阿拉伯语与从右到左（RTL）落地方案 |
| 适用系统 | Windows、麒麟 Linux（x86_64 / ARM64） |
| 关联口径 | 与现有多语种路线、`I18N-04`～`I18N-07`、`UI-06` 对齐 |
| 版本 | V1.0 |
| 日期 | 2026-09-06 |
| 目标 | 在不改核心业务逻辑的前提下，支持阿拉伯语界面、RTL 布局、双向文本和可验收的切换行为 |

---

## 1. 结论先说清楚

阿拉伯语不是“多做一个翻译包”就能完成。桌面 Qt 的成熟做法是同时落地这五件事：

1. **文案切换**：加载阿拉伯语资源（`.qm` 或外部 JSON 语言包均可）
2. **阅读方向切换**：应用级切换到 `Qt::RightToLeft`
3. **布局自动镜像**：用布局管理器，不靠绝对坐标硬翻
4. **双向文本隔离**：设备号、路径、IP、公式等局部保持从左到右（LTR）
5. **图标与自定义控件受控处理**：方向图标可镜像，品牌/安全/波形不可盲目翻转

推荐主路径：

> **语言包切换 + `QApplication::setLayoutDirection(Qt::RightToLeft)` + Layout 自动镜像 + 局部 LTR + 图标策略表 + 双平台验收清单**

不推荐：

- 整窗像素级水平翻转
- 只换字符串不改布局方向
- 所有图标一刀切镜像
- 把通信协议、日志、数据库内部字段也改成阿拉伯显示格式

---

## 2. 范围与非目标

### 2.1 范围内

- 主窗口、对话框、菜单、工具栏、状态栏、设置页、告警页
- 表单、表格、树、列表、Tab、Splitter
- 文案、按钮顺序、对齐、焦点顺序
- 阿拉伯语字体、输入法、光标与选区
- 方向性图标与少量自绘控件的方向适配
- Windows / 麒麟双平台切换与回退

### 2.2 非目标 / 另册处理

- 业务算法、通信协议、设备固件逻辑本地化
- 报告导出排版引擎的完整阿拉伯语专业排版（可二期）
- 把原版 MFC 绝对坐标界面原样“翻成 RTL”（应先改为布局化）
- 未确认语种清单之外的小语种一次性承诺

### 2.3 与现有多语种架构的关系

本方案兼容两种语言包形态，优先与当前“外部语言包、尽量不改核心业务源码”的方向一致：

| 方案 | 说明 | 适用 |
|---|---|---|
| A. 外部 JSON 语言包 + `Tr(key)` | 语言包带 `$meta.rtl=true`，运行时切方向 | 推荐，利于后续加语种 |
| B. Qt 原生 `.ts/.qm` + `QTranslator` | Qt 官方标准翻译链 | 也可，适合工具链成熟团队 |

无论 A 还是 B，**RTL 都必须走应用布局方向，而不是只换文本。**

---

## 3. 总体架构

```text
用户选择 ar-SA
        |
        v
LanguageService.switchLocale("ar-SA")
        |
        +--> 加载语言包（JSON 或 .qm）
        +--> 应用 QLocale(QLocale::Arabic, QLocale::SaudiArabia)
        +--> qApp->setLayoutDirection(Qt::RightToLeft)
        +--> 通知主窗口/页面刷新文案与布局
        +--> IconService 按策略表切换方向图标
        +--> 局部控件保持 LTR（路径、ID、IP、公式）
```

### 3.1 关键运行时对象

| 对象 | 职责 |
|---|---|
| `LanguageService` | 扫描语言包、切换 locale、发出 `localeChanged` |
| `TranslationGateway` / `Tr()` | 统一取文案；缺失时回退默认语言 |
| `LayoutDirectionController` | 根据语言包 meta 设置 `Qt::LeftToRight/RightToLeft` |
| `IconService` | 管理“可镜像 / 不可镜像”图标 |
| `BidiTextHelper` | 给混合文本加隔离或强制局部方向 |
| `FontFallbackService` | Windows / 麒麟阿拉伯字体探测与回退 |

### 3.2 语言包元数据（推荐）

若使用外部 JSON，阿拉伯语包至少包含：

```json
{
  "$meta": {
    "locale": "ar-SA",
    "name": "Arabic",
    "nativeName": "Arabic",
    "rtl": true,
    "qtLayoutDirection": "RightToLeft",
    "fontCandidates": [
      "Noto Naskh Arabic",
      "Noto Sans Arabic",
      "Segoe UI",
      "Tahoma"
    ],
    "fallbackLocale": "en-US"
  },
  "ui.main.title": "...",
  "ui.action.start": "..."
}
```

规则：

- `rtl=true` 时，客户端自动 `setLayoutDirection(RightToLeft)`
- 禁止把 locale 列表写死在代码里；启动时扫描 `locales/`
- Key 一经发布不得随意改名；新增 Key 走模板同步

---

## 4. 切换流程（可直接实现）

### 4.1 启动

1. 读取用户上次语言；若无则跟随系统，再回退 `zh-CN` / `en-US`
2. 扫描 `locales/`，构建可用语言列表
3. 加载对应语言包
4. 若 `$meta.rtl==true`，设置 RTL；否则 LTR
5. 设置 `QLocale`，影响数字/日期显示（通信内部格式不变）
6. 主窗口创建前完成方向设置，减少闪烁

### 4.2 运行中切换

```cpp
bool LanguageService::switchLocale(const QString& localeId)
{
    const LocalePack pack = loadPack(localeId); // JSON 或 qm
    if (!pack.isValid()) {
        logWarn("locale pack missing/corrupt: " + localeId);
        return switchLocale(defaultLocale()); // 回退，不阻断主流程
    }

    // 1) 文案
    installTranslation(pack);

    // 2) locale（显示层）
    QLocale::setDefault(pack.locale);

    // 3) 布局方向
    const Qt::LayoutDirection dir = pack.rtl ? Qt::RightToLeft : Qt::LeftToRight;
    qApp->setLayoutDirection(dir);

    // 4) 字体回退
    FontFallbackService::applyFor(pack);

    // 5) 通知界面
    emit localeChanged(localeId, dir);

    // 6) 持久化
    saveUserLocale(localeId);
    return true;
}
```

### 4.3 回退策略

| 故障 | 行为 |
|---|---|
| 阿拉伯语包缺失 | 回退默认语言，写日志，界面可继续用 |
| 语言包损坏 / 版本不匹配 | 回退默认语言，提示“语言包不可用” |
| 个别 Key 缺失 | 回退该 Key 的默认文案，不整包失败 |
| 字体缺失 | 按候选字体链回退，避免方框字 |
| 切换失败 | 不影响已连接设备、未保存数据、后台任务 |

安全相关能力（急停、Failsafe 展示、关机）不得因语言包失败而不可用。

---

## 5. Qt Widgets 落地规范

### 5.1 必须遵守

1. 所有可翻译字符串走 `tr()` 或统一 `Tr("key")`，禁止业务代码散落硬编码中文/英文
2. 使用 `QHBoxLayout` / `QVBoxLayout` / `QGridLayout` / `QFormLayout` / `QSplitter`
3. 禁止关键页面依赖绝对 `move(x,y)` 拼布局
4. 左右边距、对齐优先按“起始/结束”语义理解，不写死“永远在左边”
5. 自定义控件监听 `layoutDirectionChanged` 或在 `localeChanged` 时重排

### 5.2 推荐设置

```cpp
// 应用级
qApp->setLayoutDirection(Qt::RightToLeft);

// 局部技术字段保持 LTR
pathEdit->setLayoutDirection(Qt::LeftToRight);
channelIdLabel->setLayoutDirection(Qt::LeftToRight);
formulaEdit->setLayoutDirection(Qt::LeftToRight);

// 文本对齐：在 RTL 下让 Qt 按有效方向处理
titleLabel->setAlignment(Qt::AlignLeading | Qt::AlignVCenter);
```

### 5.3 样式表注意点

- 少写死 `padding-left` / `margin-right` / `border-left`
- 能用布局边距就不要用样式表模拟左右结构
- 若必须用 QSS，为 RTL 提供独立皮肤变量或在切语言时切换 QSS 片段
- 滚动条、焦点框、选中态要在阿拉伯语下回归，不只看中文皮肤

### 5.4 对话框按钮

- 优先使用 `QDialogButtonBox`
- 让 Qt 按平台与布局方向排列 OK / Cancel / Apply
- 不要手写“左边取消、右边确定”的绝对顺序，除非产品规范明确要求并做 RTL 特例表

---

## 6. Qt Quick / QML 落地规范（若有 QML 页面）

```qml
ApplicationWindow {
    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true
}
```

要求：

- 锚点与 `RowLayout`/`GridLayout` 跟随镜像
- 文本使用默认有效对齐，不长期写死 `Text.AlignLeft`
- 对路径、ID、代码块等使用局部 `LayoutMirroring.enabled: false` 或强制 LTR
- 自定义 Canvas / 自绘图元自行处理原点与箭头方向

---

## 7. 双向文本（Bidi）规则

阿拉伯语界面几乎一定混有 LTR 片段。按下面规则处理：

### 7.1 整页 RTL，局部 LTR

**整页 RTL：**

- 菜单、导航、标题、说明、按钮

**局部 LTR：**

- 设备型号、通道 ID、工程路径
- IP、端口、MAC
- 十六进制、版本号、公式
- 日志原始报文、脚本名、文件扩展名

### 7.2 实现方式

1. 控件级：`setLayoutDirection(Qt::LeftToRight)`
2. 文本级：对混合字符串使用 Unicode 隔离（优先让 Qt 处理；必要时加 LRM/RLM 或隔离符）
3. 列表/表格单元格：技术列固定 LTR 对齐，文案列跟随界面方向

### 7.3 反例

- 把路径和阿拉伯说明硬拼接后不做隔离
- 让通道 ID 随 RTL 变成不易复制、不易比对的视觉顺序
- 在通信日志里“翻译”协议字段

---

## 8. 图标与视觉资源策略

### 8.1 分类

| 类型 | 是否镜像 | 示例 |
|---|---|---|
| 方向/流程图标 | 是 | 前进、后退、下一级、上一步、箭头 |
| 编辑方向图标 | 通常是 | 撤销/重做（按产品规范确认） |
| 品牌与 Logo | 否 | 软件标、厂商标 |
| 状态/安全图标 | 否 | 告警、错误、Failsafe、禁止 |
| 数据可视化 | 否（默认可） | 波形、曲线、坐标系、色条 |
| 媒体习惯图标 | 单独确认 | 播放/暂停（很多产品不镜像） |

### 8.2 推荐实现

```text
icons/
  common/
    warning.svg
    failsafe.svg
  directional/
    arrow_back.svg
    arrow_forward.svg
```

```cpp
QIcon IconService::icon(const QString& id)
{
    if (isDirectional(id) && qApp->layoutDirection() == Qt::RightToLeft)
        return mirrored(baseIcon(id)); // 或直接取 *_rtl 资源
    return baseIcon(id);
}
```

原则：

- 能提供独立 RTL 资源最好；动态水平翻转仅用于明确可镜像图标
- 禁止对截图型复杂位图做全局翻转
- 图标资源用稳定 ID，不把文件名当业务文案

---

## 9. 字体、输入与系统差异

### 9.1 字体候选（建议）

**Windows：**

1. `Segoe UI`
2. `Tahoma`
3. `Noto Naskh Arabic` / `Noto Sans Arabic`（若随包或可安装）

**麒麟 Linux：**

1. `Noto Naskh Arabic`
2. `Noto Sans Arabic`
3. 发行版预装阿拉伯字体
4. 再回退到通用 Sans

要求：

- 启动时探测，缺失则回退，并记录日志
- 验证阿拉伯字母连写、元音符号、数字混排是否出现方框或裁切
- 长文案按钮、表格单元格要做高度与省略号策略

### 9.2 输入与焦点验收

- 光标默认从右侧进入阿拉伯输入框
- 选区拖拽方向自然
- Backspace / Delete 行为正确
- Tab 焦点顺序符合阅读顺序
- 复制粘贴混合文本后仍可读、可再编辑
- 快捷键提示中的 `Ctrl+S` 等拉丁片段保持可识别

### 9.3 数字与日期

- **界面显示**可跟随 `QLocale`
- **通信、存储、脚本、协议**继续使用与语言无关的标准格式
- 是否使用阿拉伯-印度数字作为默认显示，需产品确认；未确认前建议界面可配置，默认先用西欧数字，降低试验数据对照成本

---

## 10. 自定义控件与高风险页面

下列页面最容易在 RTL 下出问题，需单独设计：

1. 波形 / 示波 / 趋势图
2. 通道表格、可编辑网格
3. 带左侧树 + 右侧详情的主壳
4. 属性页、停靠窗、浮动工具窗
5. 进度向导（上一步/下一步）
6. 告警列表与首因展示
7. 快捷工具条

处理原则：

- 壳层导航、工具栏、表单：跟随 RTL
- 坐标系、时间轴、物理量曲线：默认不镜像数据坐标
- 若需要“界面壳 RTL + 绘图区 LTR”，在绘图容器上显式固定 LTR
- 自绘控件读取 `layoutDirection()`，不要假设原点永远在左上且信息架构永远从左开始

---

## 11. 工程目录与落地任务

### 11.1 建议目录

```text
ClientRoot/
  locales/
    template.json
    zh-CN.json
    en-US.json
    ar-SA.json
  resources/
    icons/
      common/
      directional/
  i18n/
    LanguageService.*
    LayoutDirectionController.*
    IconService.*
    BidiTextHelper.*
    FontFallbackService.*
```

### 11.2 开发任务拆分

| 编号 | 任务 | 产出 |
|---|---|---|
| AR-01 | 语言包 meta 增加 `rtl` | `ar-SA` 可声明方向 |
| AR-02 | `LanguageService` 切换时设置 `layoutDirection` | 运行时可切 RTL/LTR |
| AR-03 | 主壳与高频页面去掉绝对坐标依赖 | 可镜像布局 |
| AR-04 | 技术字段局部 LTR 清单落地 | ID/路径/IP/公式可读 |
| AR-05 | 图标策略表与 IconService | 方向图标正确，安全图标不反 |
| AR-06 | 字体探测与回退 | Win/麒麟无方框字 |
| AR-07 | 关键自定义控件方向适配 | 波形壳、表格、向导可用 |
| AR-08 | 双平台验收用例 | 可回归 |

---

## 12. 验收标准（可测试）

### 12.1 功能验收

- 选择阿拉伯语后，主窗口、菜单、对话框整体为 RTL
- 切回中/英后恢复 LTR，无需重启（若当前架构已支持运行时切换）
- 语言包缺失时回退默认语言，主流程可继续
- 设备连接、采集、急停/Failsafe 展示不受语言切换阻断

### 12.2 UI 验收

- 导航、标题、表单标签、按钮组方向正确
- 无大面积控件重叠、裁切、空白异常
- 方向箭头类图标已镜像；Logo/告警/波形未错误镜像
- 路径、通道 ID、IP、公式仍可读可复制
- 标准分辨率下关键页无遮挡；高 DPI 下可接受

### 12.3 输入验收

- 阿拉伯输入、光标、选区、删除、粘贴正常
- Tab 顺序符合 RTL 阅读习惯
- 伪本地化或长词条下按钮与表格仍可用

### 12.4 最低用例集

| 用例 ID | 场景 | 期望 |
|---|---|---|
| I18N-04 | 运行中安装/切换/回退语言包 | 成功切换或安全回退 |
| I18N-05 | 阿拉伯语 RTL 页面、控件顺序、方向图标 | 方向与镜像策略正确 |
| I18N-06 | 阿拉伯语下设备 ID、端口、公式、路径 | 局部 LTR，可读可复制 |
| I18N-07 | 语言包缺失/损坏 | 回退默认语言并提示 |
| UI-06 | 关键业务页在 RTL + 标准分辨率 | 无关键节点遮挡 |

---

## 13. 实施顺序（务实版）

### 阶段 A：先打基础（1 个短迭代内可完成骨架）

1. 语言包增加 `rtl` 元数据
2. 切换语言时统一设置 `layoutDirection`
3. 主壳、登录框、设置页、通用对话框先适配
4. 建立图标策略表与局部 LTR 清单

### 阶段 B：铺开高频业务页

1. 通道/硬件映射、监控、告警、数据页
2. 表格与表单对齐
3. 字体链与长文案回归

### 阶段 C：攻克自绘与双平台

1. 波形/趋势图容器策略定稿
2. Windows + 麒麟实机验收
3. 形成阿拉伯语回归清单并纳入版本门禁

---

## 14. 风险与对策

| 风险 | 表现 | 对策 |
|---|---|---|
| 历史绝对坐标 UI | RTL 后错位重叠 | 先布局化，再开 RTL |
| 自绘控件写死左原点信息架构 | 导航反了但内容更乱 | 壳层镜像，绘图区单独定策略 |
| 图标误镜像 | 警告/Logo 翻转 | 策略表 + 代码审查 |
| 字体缺失 | 方框字、裁切 | 候选字体链 + 安装说明 |
| 只测中文皮肤 | 阿拉伯语下 QSS 破版 | RTL 专项视觉回归 |
| 把内部格式本地化 | 协议/日志难排障 | 显示层与传输层分离 |
| 运行中切换残留旧布局 | 部分页面未刷新 | `localeChanged` 统一刷新链 |

---

## 15. 给开发的最小代码约定

1. 新增 UI 文案必须进语言包 Key，不进硬编码
2. 新增左右结构必须用 Layout，不新增绝对定位依赖
3. 新增图标必须标记 `directional` 或 `fixed`
4. 新增技术字段展示默认 LTR，除非产品明确要求跟随界面
5. 新增自绘控件必须实现方向变化刷新
6. 语言切换失败不得影响安全操作入口

---

## 16. 决策待确认项（产品/甲方）

以下项不影响先做技术骨架，但影响最终观感与验收口径：

1. 阿拉伯语是否纳入 V1 必交付，还是架构预留 + 资源后置
2. 界面数字默认西欧数字还是阿拉伯-印度数字
3. 播放/撤销重做等习惯性图标是否镜像
4. 报告导出是否要求完整 RTL 排版
5. 运行中切换语言是否必须“无需重启且当前页立即全部生效”

未确认前，工程按本方案默认值推进：

- 架构与主壳支持 RTL
- 数字显示默认西欧数字
- 仅方向性图标镜像
- 报告复杂排版可二期

---

## 17. 一句话执行口径

> **阿拉伯语在 Qt 桌面端的成熟做法，是“语言包 + 应用布局方向 + 自动镜像布局 + 局部 LTR + 受控图标”，并用 Windows/麒麟双平台用例验收；禁止只翻译字符串或整窗硬翻转。**

---

## 附录 A. 局部 LTR 控件清单（首版）

- 工程路径 / 文件路径
- 设备型号、序列号、通道 ID
- IP、端口、URI
- 版本号、构建号、哈希
- 公式、十六进制、寄存器地址
- 原始日志行、报文预览
- 脚本文件名与扩展名

## 附录 B. 方向图标清单（首版）

- 前进 / 后退
- 上一步 / 下一步
- 展开 / 折叠三角（按控件规范）
- 进入下级 / 返回上级
- 列表排序方向指示（若有）

## 附录 C. 不镜像清单（首版）

- Logo / 品牌图
- 告警、错误、Failsafe、禁止
- 波形、曲线、坐标系
- 安全色标与状态灯语义图
