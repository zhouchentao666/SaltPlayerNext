# SaltPlayerNext

轻量、原生渲染的跨平台音乐播放器，界面观感参考 **WinUI 3 / Fluent Design**。

**技术底线**：不使用 WebView / Electron / Web 引擎 / Qt WebEngine；UI 由 Qt Quick 基础元素
（`Item` / `Rectangle` / `Text` / `Canvas` / `Repeater`）**自行绘制**，不引入
`QtQuick.Controls`、图标字体或第三方 QML 组件库；五个平台共用一套 QML，
音源脚本跑在 **QuickJS 原生沙箱**里（非浏览器 JS 引擎）。

> 关于"参考网上现有但不复制"：只参考 WinUI 的**设计语言**（导航视图、分组设置卡片、
> 圆角描边、纯白内容区、状态胶囊、自绘标题栏三按钮、hover 反馈），
> 所有组件与图标路径都在本仓库内用 QML/Canvas 从零写出，没有拷贝任何
> 开源项目的代码、图标字体、图片或样式表。

## 为什么换成 Qt

Flutter 版里 Dart ↔ 原生之间要维护 `halite/native` / `halite/events` / `halite/sources`
三条通道、序列化层与 4Hz 事件流，去掉系统标题栏还要给 `flutter create` 生成的
Win32 runner 打补丁。换成 Qt 后：

| 项 | Flutter 版 | Qt 版 |
| --- | --- | --- |
| 音源宿主 | 静态库链进生成的 runner，需 `link_native.py` / `collect_libs.py` | `add_subdirectory(native)` 直接 `target_link_libraries` |
| HTTP 代理 | 各平台待实现 `hs_set_http` | `QNetworkAccessManager` 同步代理已实现（强制 HTTPS / 10s / 4MB） |
| 窗口控制 | `patch_windows_runner.py` 改模板 | `QQuickWindow::startSystemMove()` + `showMinimized/Maximized`，同一份 C++ |
| 构建入口 | Flutter SDK + CMake 两套 | 单一 CMake（Kitware 的"平台/编译器无关配置文件生成原生 makefiles 与 workspaces"正好是这层） |
| UI 层 | Dart / Flutter engine | Qt Quick 场景图 / QV4 |

代价见文末「已知边界」：许可证、移动工具链版本锁定、解码后端仍为契约。

## 界面

- **字重统一**：`src/theme.h` 的 `T` 上下文属性只暴露 `fwNormal(400)` 与 `fwMedium(500)`，
  所有 QML `Text` 都显式指定 `font.family: T.fontFamily`；`fontFamily` 由
  `QFontDatabase` 按平台挑第一个真实存在的中文字体（微软雅黑 / 苹方 / Noto Sans CJK /
  文泉驿），避免中英文落到不同回退字体，也不触发 600/700 的合成加粗。
- **纯白背景**：内容区/卡片/播放条 `#FFFFFF`，侧边栏 `#F7F8FA`，描边 `#E6E8EC`；
  系统标题栏由 `Qt::FramelessWindowHint` 移除，`qml/CmpTitleBar.qml` 自绘 40px 标题栏，
  Windows 侧 `DwmExtendFrameIntoClientArea(-1)` 保住阴影/圆角/贴边吸附。
  Mica / NSVisualEffectView 为**可选增强**，默认关闭。
- **图标**：`qml/CmpIcon.qml` 用 Canvas 2D 归一化坐标自绘约 40 个线条图标，
  零图标字体、零图片资源、零外部依赖。
- **本地音乐**：侧栏 `歌曲 · 专辑 · 艺术家 · 文件夹 · 音乐库 · 设置`，
  在线音乐（搜索 / 音源管理 / 取链）保留在标题栏搜索、歌曲页搜索与「音源管理」按钮里。
  **拒绝示例数据**：`src/library.cpp` 只扫 `QStandardPaths::MusicLocation` 下的真实音频文件，
  五个视图的分组与统计全部由扫描结果现算，库为空时显示空态。
- **设置**：点击分类**整页切换**到子界面（返回箭头 + 分类标题 + 内容卡），
  不在列表下方展开；分组为 `SaltPlayerNext` / `外观 · 歌词 · 音频引擎 · 标签 · 键盘快捷键`
  / `语言 · 无障碍 · 实验室 · 第三方 App`，不含创意工坊。

## 音源支持

`native/halite_script.h` 的 C API 未改（`hs_load` / `hs_call` / `hs_unload` / `hs_set_http`），
新增 `hs_set_bootstrap_dir()` 让 Qt 宿主把 qrc 里的两个 bootstrap 释放到可写目录后注入路径。

- **MusicFree 插件**：CommonJS，`search` / `getMediaSource` / `getLyric`
- **LX Music 音源**：事件驱动，声明平台与音质，只负责 `musicUrl` 取链
- 两套协议在 C 层收敛成 `search` / `resolve` / `lyric` / `pic` 四个 method
- 脚本独立 `JSContext`，共用单个 `JSRuntime`（16 MB 硬上限），只注入
  `__haliteHttp` / `__haliteCrypto` / `__haliteLog`；应用**不内置任何可播放音源**

音质 `流畅/标准/高品/无损/Hi-Res` 映射为 LX `128k/192k/320k/flac/flac24bit`
与 MusicFree `low/standard/high/super/super`。

## GitHub Actions

| 工作流 | 触发 | 做什么 |
| --- | --- | --- |
| `.github/workflows/ci.yml` | PR、push main、手动、**被 build.yml 复用** | 装 Qt 6.8 → 单一 CMake 构建（C 宿主 + Qt 应用）→ 8 项音源协议自检 → `qmllint` 语法检查 |
| `.github/workflows/build.yml` | push `v*` 标签、`workflow_dispatch` | 复用 ci.yml 门禁，然后并行构建 5 个平台，最后自动发 Release |

`git tag v0.1.0 && git push origin v0.1.0` 即全自动出包 + 发 Release；
手动 **Run workflow** 可用 `only` 下拉只构建单平台，且只传 artifact 不误发 Release。

| Job | Runner | 产物 |
| --- | --- | --- |
| build-windows | windows-latest | `SaltPlayerNext-Windows-x64.zip`（windeployqt 后打包） |
| build-android | ubuntu-latest | `SaltPlayerNext-android-arm64.apk` |
| build-linux | ubuntu-latest | `SaltPlayerNext-Linux-x64.tar.gz` |
| build-macos | macos-latest | `SaltPlayerNext-macOS.zip`（macdeployqt + ditto） |
| build-ios | macos-latest | `SaltPlayerNext-iOS-unsigned.ipa` |

`permissions: contents: write` 已配好，无需额外 secrets。所有 CMake 步骤都
`tee cmake-*.log` 并 `if: always()` 上传对应日志 artifact，排障不用猜。

## 目录

```
CMakeLists.txt              单一 Qt 6 CMake 入口（qt_add_executable + qt_add_resources）
.github/workflows/          ci.yml / build.yml
src/
  main.cpp                  上下文属性注入、frameless 窗口、bootstrap 释放
  theme.h/cpp               设计令牌（颜色/字号/两档字重/中文字体）
  appcontroller.h/cpp       窗口动作与 UI 状态
  library.h/cpp             真实本地扫描、分组与统计（零示例数据）
  player.h/cpp              播放状态机 + 平台解码后端接入点
  sourcehost.h/cpp          QuickJS 宿主桥 + QNetworkAccessManager 代理
  windowstyle.h/cpp         DWM 帧扩展 / 可选 Mica / NSVisualEffectView
qml/                        Main.qml + 13 个 Cmp* 自绘组件 + 6 个页面 + 2 个浮层
native/
  halite_script.h/c         统一音源适配层（纯 C，QuickJS）
  bootstrap_*.js            两套协议的宿主环境注入
  CMakeLists.txt            quickjs + halite_script 两个 target
  examples/                 示例插件、音源脚本、HTTP 链路自检
tools/
  fetch_quickjs.sh          拉取 quickjs-ng（CI 缓存配合）
  verify_sources.sh         8 项协议自检（CI 与本地共用）
```

## 预算核算（内存 < 100 MB、存储 < 100 MB）

| 项 | 估算 |
| --- | --- |
| Qt 模块 | 只用 Core/Gui/Quick/Qml/Network，不链 Controls / WebEngine / 3D |
| QuickJS 静态链接 | +0.3–0.8 MB（strip 后） |
| 每音源 JSContext | 约 1–3 MB，共用单个 JSRuntime，硬上限 16 MB |
| QML 资源 | 全部进 qrc，几十 KB 文本，无图片/字体资源 |
| 封面 | `CmpCover` 是渐变 + Canvas 图标，不生成位图 |
| 解码缓冲 | 平台原生后端 < 4 MB，本进程不持有 PCM |
| 窗口背景 | 纯白实底，不做 `BackdropFilter` / 大位图模糊 |

## 已知边界

- **本仓库未在本地编译过 Qt 工程**（沙盒没有 Qt SDK）；CMake/C++/QML 只做了结构、
  词法与 YAML 校验，能真编译的是 `ci.yml` 的 Linux 桌面构建那一步。
- **解码后端仍是契约**：`Player` 暴露 `requestPlay` / `requestPause` / `requestResume` /
  `requestSeek` / `requestVolume` / `requestLoop` 信号与 `pushPosition` / `setMeta` 接入点，
  由平台后端连上系统解码栈（见 `native/PLATFORMS.md`）。在此之前不模拟进度、不造假时长。
- **拖放识别、自定义文件夹目录、扫描排除规则**同样标为需原生侧实现；
  中文曲目按拼音首字母分组目前统一归 `#`。
- **Android / iOS 部署**对 Qt 版本与工具链敏感：Android 需与 Qt 构建匹配的 NDK
  且 Qt for Android 不支持静态构建；iOS 必须静态链接 Qt 并生成 Xcode 工程、签名需
  Apple Developer 证书。CI 里已给出完整命令，首次运行建议单独用 `only` 验证这两个 job。
- **许可证**：Qt 采用 LGPLv3 / GPLv3 / 商业三选一。闭源分发需履行 LGPLv3 义务
  （完整源码或书面要约、公布对 Qt 的修改、允许用户重链接修改版 Qt 库）；
  iOS 静态链接会触发更严义务，工程上通常等价于商业授权。上线前请自行确认许可路径。
- Linux 产物是动态链接的可执行，运行需要系统 Qt 6 运行库（`libQt6Quick` / `Qt6Qml` / `Qt6Network`）。
