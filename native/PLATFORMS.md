# 各平台原生侧实现契约（Qt 版）

Qt 版把 UI、窗口控制、本地扫描、音源宿主桥全部收进同一个 C++ 进程，
不再有 MethodChannel / EventChannel / JNI 桥接。剩下的"原生侧待办"只有解码后端
与少数平台增强，全部通过信号与函数接入点连接。

## 已经落地的部分

| 能力 | 实现位置 |
| --- | --- |
| 音源脚本宿主 | `add_subdirectory(native)` → `halite_script` 静态链接；`src/sourcehost.cpp` 调 `hs_load` / `hs_call` / `hs_unload` |
| HTTP 代理 | `SourceHost::httpSync()` 用 `QNetworkAccessManager` + `QEventLoop`，经 `hs_set_http` 注入；强制 HTTPS（本地回环放行）、10 s 超时、4 MB 响应上限 |
| bootstrap 注入 | `src/main.cpp` 把 qrc 里两个 `.js` 释放到 `AppLocalDataLocation/bootstrap`，再 `hs_set_bootstrap_dir()` |
| 无边框窗口 | `Qt::FramelessWindowHint` + `qml/CmpTitleBar.qml` 自绘；`QQuickWindow::startSystemMove()` 拖动 |
| Windows 阴影/吸附 | `src/windowstyle.cpp` 的 `DwmExtendFrameIntoClientArea(-1)`；`DWMWA_SYSTEMBACKDROP_TYPE` 仅在 `enableBackdrop=true` 时启用 |
| macOS 透明标题栏 | `WindowStyle::apply(..., true)` 时设置 `titlebarAppearsTransparent` / `isOpaque=NO`（默认关闭） |
| 本地媒体库 | `src/library.cpp` 用 `QDirIterator` 扫 `QStandardPaths::MusicLocation`，10 种音频后缀、20000 文件上限；分组/统计现算，**零示例数据** |

## 平台解码后端（唯一的核心待办）

`src/player.h` 的 `Player` 是纯状态机，不持有 PCM、不模拟进度（拒绝假数据）。
平台后端连这些信号/函数即可：

| 信号（Player → 后端） | 参数 | 后端动作 |
| --- | --- | --- |
| `requestPlay` | `id, queue, index` | 设置队列并从 `id` 对应 `path` 打开解码器 |
| `requestPause` / `requestResume` | — | 暂停 / 恢复 |
| `requestSeek` | `ms` | 跳转 |
| `requestVolume` | `0..1` | 设置输出音量 |
| `requestLoop` | `"0"/"1"/"2"` | 列表循环 / 顺序 / 随机 |

| 接入点（后端 → Player） | 说明 |
| --- | --- |
| `pushPosition(int ms)` | 真实播放进度；不调用就一直是 0，QML 显示 `--:--` |
| `setMeta(int id, int durationMs)` | 解码器读出时长后回填；`Library` 里 `durationMs` 默认 0 不是编造值 |
| `setPlaying(bool)` | 解码器实际状态 |

建议后端：
- Windows：Media Foundation `IMFMediaEngine` 或 WASAPI + minimp3/miniaac；`IPropertyStore` 读元数据
- macOS / iOS：AVFoundation `AVPlayer` / `AVAudioEngine`
- Linux：GStreamer 最小 pipeline 或静态 minimp3/miniaac
- Android：Media3 ExoPlayer；`MediaStore.Audio` 可替换 `QDirIterator` 扫描

后端连上后，`src/library.cpp` 里"中文曲目统一归 `#`"也可以换成本地化排序键
（Windows `GetLocaleInfoEx` + 排序键，Apple `NSString` 本地化比较，Linux ICU）。

## 其他可选增强

- **拖放识别**：`PageLibrary.qml` 的提示区目前只画边框；Windows 用
  `WM_DROPFILES`/`IDropTarget`，macOS 用 `NSView` 的 dragging 协议，Linux 用 Xdnd/Wayland DnD，
  收到路径后调 `Library::rescan()`。
- **自定义文件夹目录 / 扫描排除规则**（如 DSD `.dff/.dsf`）：需要持久化配置，
  可在 `Library` 加 `setRoots()` 与 `setExcludedSuffixes()`。
- **封面**：`CmpCover.qml` 现在是渐变 + 自绘音符；后端按 `coverKey` 返回字节后
  换成 `Image`，并保留 12 张 / 24 MB 的缓存上限。
- **系统亚克力**：`WindowStyle::apply(window, true)`；纯白实底是默认口径，
  开启 Mica/NSVisualEffectView 会让白底出现灰色渐变块，需同步调整 `Theme` 颜色。

## 沙箱边界（所有平台一致）

每个脚本一个独立 `JSContext`，共用单个 `JSRuntime`（16 MB 硬上限）；只注入
`__haliteHttp` / `__haliteCrypto` / `__haliteLog`，不注入 `std`/`os` 模块、DOM、
Node 标识、`require` 外部模块。生产版另需：`JS_SetInterruptHandler` 执行超时、
HTTP 域名白名单与响应体上限、脚本卸载时释放 context。
