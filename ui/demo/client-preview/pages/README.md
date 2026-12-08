
# SwifTEST 首批纯界面页面

此目录包含 UIV-201、UIV-301、UIV-303 页面及 UIV-501 模态对话框。全部内容为本地固定 Mock，不连接服务或设备。页面库入口是 `page_factory.h` 中的 `swiftest::client_preview::createPage`；未知编号返回空指针。主壳可用 `add_subdirectory` 引用并链接 `swiftest-client-pages`，独立构建会额外生成 `swiftest-client-pages-preview`。

## 构建与运行

需要 C++17、CMake 3.27+、Qt 6.5.2+ 的 Core/Gui/Widgets。本机 Windows UCRT64 示例：

```powershell
cmake -S ui/demo/client-preview/pages -B output/client-preview-pages-build -G Ninja -DCMAKE_BUILD_TYPE=Debug
cmake --build output/client-preview-pages-build
./output/client-preview-pages-build/swiftest-client-pages-preview.exe
```

其他 Qt kit 可在配置时传入 `-DCMAKE_PREFIX_PATH=<Qt安装前缀>`。预览顶部下拉框可打开四个编号；UIV-201 中的「新建试验台」也能打开 UIV-501。页面仅支持中文样板文案，图标以 `iconKey` 属性留位，由主壳统一接入资源。

## 自检与回传

分别检查目录行选择及属性同步、对话框空名称禁用确认与取消/ Escape、监视控制禁用、示波器空态和 Mock 固定波形。以约 1280×720 的逻辑客户区检查滚动、按钮与文字可见性。截图存入忽略的 `output/`，回传实际系统、Qt 版本、构建命令、截图、已知缺项和提交号。当前目录独立提供页面，不包含主壳菜单、导航及全局状态条。
