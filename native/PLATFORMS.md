# 各平台原生侧实现契约

Flutter 的 Dart 侧只负责画 UI（Impeller/Skia 原生渲染，无 WebView）；解码、媒体库、窗口特效、音源脚本宿主全部由原生侧实现，通过三个通道通信：

| 通道 | 方向 | 内容 |
| --- | --- | --- |
| `halite/native` | MethodChannel | initWindow / applyAcrylic / minimize / maximizeOrRestore / close / startDrag / scanLibrary / setQueue / play / pause / resume / stop / seek / setVolume / setLoop / cover |
| `halite/events` | EventChannel | `{type: position\|state\|track, ...}`，固定 4 Hz 推送，Dart 不做计时器 |
| `halite/sources` | MethodChannel | install / remove / list / call → 直接映射 `halite_script.h` 的 `hs_load` / `hs_unload` / `hs_call` |

`hs_call` 的 method 收敛为 4 个：`search` / `resolve` / `lyric` / `pic`。

### 自定义标题栏（桌面三平台）

Dart 侧 `lib/titlebar.dart` 自绘 40 px 标题栏（应用图标、状态胶囊、工具按钮、最小化/最大化/关闭）；
`initWindow()` 必须去掉系统标题栏与边框，并提供以下窗口动作，否则标题栏按钮静默降级
（`MissingPluginException` 在 `bridge.dart` 里已降级处理，不会崩溃，但按钮无效果）：

| 方法 | Windows | macOS | Linux (GTK) |
| --- | --- | --- | --- |
| `minimize()` | `ShowWindow(hwnd, SW_MINIMIZE)` | `[NSWindow miniaturize:]` | `gtk_window_iconify` |
| `maximizeOrRestore()` | `IsZoomed` → `SW_RESTORE` / `SW_MAXIMIZE` | `[NSWindow zoom:]` | `gtk_window_maximize` / `unmaximize` |
| `close()` | `PostMessage(hwnd, WM_CLOSE)` | `[NSWindow close]` | `gtk_window_close` |
| `startDrag()` | `ReleaseCapture()` + `SendMessage(WM_SYSCOMMAND, SC_MOVE \| HTCAPTION)` | `[NSWindow performWindowDragWithEvent:]` | `gtk_window_begin_move_drag` |

视觉口径：内容区与播放条为纯白 `#FFFFFF`，侧边栏 `#F7F8FA`，卡片描边 `#E6E8EC`；
`applyAcrylic` 默认收到 `tint=0xFFFFFFFF, opacity=1.0`（纯白不透明），
原生侧应据此关闭半透明合成，避免白底上出现灰色渐变块。系统级亚克力能力保留为可选增强。

## Windows（exe）

- 窗口：`flutter build windows` 生成的 Win32 Runner 里，`DwmSetWindowAttribute` 设置
  `DWMWA_SYSTEMBACKDROP_TYPE = DWMSBT_TRANSIENTWINDOW`（Acrylic）或 `DWMSBT_MAINWINDOW`（Mica），
  配合 `DwmExtendFrameIntoClientArea` 与无边框窗口实现通透背景。系统合成器完成模糊，**不占应用内存**。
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
