# 各平台原生侧实现契约

Flutter 的 Dart 侧只负责画 UI（Impeller/Skia 原生渲染，无 WebView）；解码、媒体库、窗口特效、音源脚本宿主全部由原生侧实现，通过三个通道通信：

| 通道 | 方向 | 内容 |
| --- | --- | --- |
| `halite/native` | MethodChannel | initWindow / applyAcrylic / minimize / maximizeOrRestore / close / startDrag / scanLibrary / setQueue / play / pause / resume / stop / seek / setVolume / setLoop / cover |
| `halite/events` | EventChannel | `{type: position\|state\|track, ...}`，固定 4 Hz 推送，Dart 不做计时器 |
| `halite/sources` | MethodChannel | install / remove / list / call → 直接映射 `halite_script.h` 的 `hs_load` / `hs_unload` / `hs_call` |

`hs_call` 的 method 收敛为 4 个：`search` / `resolve` / `lyric` / `pic`。

### 自定义标题栏（桌面三平台）

Dart 侧 `lib/titlebar.dart` 自绘 40 px 标题栏（应用图标、状态胶囊、工具按钮、最小化/最大化/关闭）。

**Windows 已落地**：`tools/patch_windows_runner.py` 在 CI 的 `flutter create` 之后对生成的
`windows/runner/` 做幂等补丁，新增 `salt_window_channel.cpp` 并注册 `halite/native` 处理器：

| 环节 | 实现 |
| --- | --- |
| 去掉系统标题栏 | `CreateWindow` 样式 `WS_OVERLAPPEDWINDOW` → `WS_POPUP \| WS_THICKFRAME \| WS_SYSMENU \| WS_MINIMIZEBOX \| WS_MAXIMIZEBOX` |
| 客户区铺满 | `Win32Window::MessageHandler` 里 `WM_NCCALCSIZE` 且 `wparam==TRUE` 直接 `return 0` |
| 保留阴影/圆角/贴边吸附 | `DwmExtendFrameIntoClientArea(window, &{-1,-1,-1,-1})` |
| `initWindow` / `applyAcrylic` | 返回 `true`；不再启用半透明 backdrop，纯白底上不会出现灰色渐变块 |
| `minimize()` | `ShowWindow(hwnd, SW_MINIMIZE)` |
| `maximizeOrRestore()` | `IsZoomed` → `SW_RESTORE` / `SW_MAXIMIZE` |
| `close()` | `PostMessage(hwnd, WM_CLOSE)` |
| `startDrag()` | `ReleaseCapture()` + `SendMessage(WM_SYSCOMMAND, SC_MOVE \| HTCAPTION)` |
| 其他 method | `NotImplemented()`，Dart 侧按 `PlatformException` 降级，不崩溃 |

此前只画了 Dart 标题栏、原生侧没动窗口样式，导致**系统标题栏与自绘标题栏叠成两层**；
补丁后系统标题栏消失，自绘三按钮真正生效。runner 目录不入库，所以补丁必须在每次
`flutter create` 后、 `flutter build windows` 前运行。

macOS / Linux 若也要自绘标题栏，按同样的通道名实现：
`[NSWindow miniaturize:]` / `[NSWindow zoom:]` / `[NSWindow close]` /
`[NSWindow performWindowDragWithEvent:]`，或 `gtk_window_iconify` / `maximize` / `close` /
`begin_move_drag`，并把系统 titlebar 去掉（`titlebarAppearsTransparent` / GTK headerbar 移除）。
未实现时按钮静默降级，不影响 UI。

视觉口径：内容区与播放条为纯白 `#FFFFFF`，侧边栏 `#F7F8FA`，卡片描边 `#E6E8EC`。

### 本地音乐契约

`lib/library_views.dart` 的五个视图（歌曲 / 专辑 / 艺术家 / 文件夹 / 音乐库）**只**消费
`scanLibrary()` 返回的扁平曲目列表，Dart 侧现算专辑、艺术家、文件夹分组与统计，
不内置任何示例曲目；`scanLibrary()` 返回空列表时显示空态。

`Track.path` 的父目录用于文件夹分组，须为真实本地路径（或可解析的 `file://` / `content://` URI）。
`音乐库` 页里仍标注「需原生侧实现」的能力：拖放文件/文件夹识别、自定义文件夹目录、
扫描排除规则（如 DSD `.dff/.dsf`）；「刷新音乐库」已直接重新调用 `scanLibrary()`。

## Windows（exe）

- 窗口：由 `tools/patch_windows_runner.py` 改成无边框 + 自绘标题栏（见上表）；
  `DwmExtendFrameIntoClientArea(-1)` 把 DWM 帧扩到客户区，系统阴影/圆角/贴边吸附由合成器完成，
  **不占应用内存**。默认纯白实底，不再设置 `DWMWA_SYSTEMBACKDROP_TYPE` 的 Acrylic/Mica backdrop；
  该能力保留为可选增强。
- 解码：MediaFoundation `IMFMediaEngine`（系统自带，无需打包 ffmpeg）；或 WASAPI + minimp3/miniaac 最小解码器。
- 媒体库：`IShellItem` / `Windows.Storage` 遍历音乐目录，`IPropertyStore` 读标题、艺术家、专辑、时长，
  按本地化排序规则生成 `sectionKey`（拼音首字母走 `GetLocaleInfoEx` + 排序键，中文回退 `#`）。
- 音源宿主：CMake 静态链接 `halite_script.lib`，`hs_set_http` 注入 WinHTTP 实现（强制 TLS、10 s 超时、4 MB 响应上限）。
- 产物：`build/windows/x64/runner/Release/saltplayernext.exe` + `flutter_windows.dll` 同级目录，单目录绿色分发。

## macOS

- 窗口：`NSVisualEffectView`（`.popover` / `.sidebar` material）+ `NSWindow.titlebarAppearsTransparent`、
  `NSWindow.isOpaque = false`；WindowServer 合成模糊。
- 解码：AVFoundation `AVPlayer` / `AVAudioEngine`；媒体库走 `MPMediaLibrary`（授权后）或文件夹扫描 + AVAsset 元数据。
- 音源宿主：静态库 + `NSURLSession` 作为 `hs_set_http`。
- 产物：`build/macos/Build/Products/Release/saltplayernext.app`。

## Linux

- 窗口：无边框 + 自定义标题栏（见上表）；Wayland 下 blur-behind 为可选增强，
  默认纯白实底，不再用应用内渐变或 `BackdropFilter`。
- 解码：GStreamer 最小 pipeline（系统库）或静态 miniaac/minimp3；媒体库用 GIO 扫描 XDG 音乐目录。
- 音源宿主：静态库 + libsoup/curl 作为 HTTP 代理。

## Android（apk）

- 入口：`android/app/src/main/kotlin/.../MainActivity.kt`（`FlutterActivity`），
  `halite_script` 由 NDK 编成 `libhalite_script.so`（只出 `arm64-v8a` 可显著压包）。
- 解码：`Media3 ExoPlayer`，只保留音频与所需容器/编码模块；`MediaStore.Audio` 扫描本地音乐。
- 视觉：系统无"窗口背后"概念，移动内容为纯白实底；API 31+ 的 `RenderEffect.createBlurEffect` 仅作可选增强。
- 音源宿主：JNI 桥接 `hs_load/hs_call`；`hs_set_http` 注入 OkHttp。
- 产物：`flutter build apk --release --target-platform android-arm64`，输出 `build/app/outputs/flutter-apk/app-release.apk`。

## iOS

- 需要 macOS + Xcode + 签名证书（Linux/Windows 无法产出 ipa）。
- 纯白实底（`UIVisualEffectView` 毛玻璃为可选增强）+ `AVAudioSession` / `AVPlayer`；QuickJS 静态库编进 Runner；`URLSession` 作 HTTP 代理。
- 音源脚本属于用户导入内容，上架时需按 App Store 规则说明脚本执行能力（QuickJS 解释器，非 WKWebView）。

## 沙箱边界（所有平台一致）

每个脚本一个独立 `JSContext`，共用单个 `JSRuntime`（16 MB 硬上限）；只注入 `__haliteHttp`、
`__haliteCrypto`、`__haliteLog`，不注入 `std`/`os` 模块、DOM、Node 标识、`require` 外部模块。
生产版另需：`JS_SetInterruptHandler` 执行超时、HTTP 域名白名单与响应体上限、脚本卸载时释放 context。
