# SaltPlayerNext

[![ci](https://github.com/zhouchentao666/SaltPlayerNext/actions/workflows/ci.yml/badge.svg)](https://github.com/zhouchentao666/SaltPlayerNext/actions/workflows/ci.yml)
[![build](https://github.com/zhouchentao666/SaltPlayerNext/actions/workflows/build.yml/badge.svg)](https://github.com/zhouchentao666/SaltPlayerNext/actions/workflows/build.yml)

轻量、原生渲染的跨平台音乐播放器。界面参考 Salt Player for Windows：纯白内容区、分组曲目列表、侧边导航、底部播放条与自绘标题栏。

**技术底线**：不使用 WebView / Electron / Web 引擎；不引入第三方 Dart package；五个平台共用一套 Dart UI，
平台能力全部走 MethodChannel 由原生侧实现。

### 名称口径

| 位置 | 值 |
| --- | --- |
| 显示名 / 窗口标题 / MaterialApp title | `SaltPlayerNext` |
| Dart 包名（`pubspec.yaml`） | `saltplayernext` |
| Flutter project / org（`flutter create`） | `saltplayernext` / `dev.saltplayernext` |
| Windows / macOS 原生可执行名 | `saltplayernext.exe` / `saltplayernext.app` |
| 产物与 artifact 名 | `SaltPlayerNext-Windows-x64.zip`、`SaltPlayerNext-android-arm64.apk`、`SaltPlayerNext-Linux-x64.tar.gz`、`SaltPlayerNext-macOS.zip`、`SaltPlayerNext-iOS-unsigned.ipa` |

**保留为实现契约、未随软件名更改**：`halite_script.*` 文件名与 CMake target、`HALITE_*` CMake 选项、
`__halite*` JS 注入全局名、`hs_*` C API、`halite/native` / `halite/events` / `halite/sources` 三个通道名。
它们是内部约定（见 `native/PLATFORMS.md`），改动会牵动 C 适配层、bootstrap、CI 与自检脚本，且不影响用户所见。

> 注意：`--org dev.saltplayernext` 决定了 Android `applicationId` 与 macOS `PRODUCT_BUNDLE_IDENTIFIER`。
> 如果之前装过旧标识的 apk，新包会被系统视作**另一个应用**，无法覆盖安装，需先卸载旧版。

## 界面

- **字重统一**：全局只用 `w400` 常规与 `w500` 中等两档，不再混用 `w600` / `w700`。
  中文字体普遍没有 600/700 字面，Flutter 会做"合成加粗"，与真实字重并排就出现粗细参差不齐；
  `AppTheme.text()` 是唯一的文字样式入口，所有 `TextStyle` 都带同一条中文 `fontFamilyFallback` 链，
  保证中英文不落到不同字体。
- **纯白背景**：内容区、卡片、播放条 `#FFFFFF`，侧边栏 `#F7F8FA`，描边 `#E6E8EC`；
  移除环境光渐变与 `BackdropFilter` 玻璃层，`applyAcrylic` 默认收 `tint=0xFFFFFFFF, opacity=1.0`。
  系统级亚克力能力保留为可选增强，但默认不再参与画面。
- **设置界面**：侧边栏「设置」进入分组卡片页，分组为
  `SaltPlayerNext` / `外观 · 歌词 · 音频引擎 · 标签 · 键盘快捷键` / `语言 · 无障碍 · 实验室 · 第三方 App`；
  **不含创意工坊**，音源导入统一走「音源管理」。点击任一分类**整页切换到子界面**
  （返回箭头 + 分类标题 + 内容卡），不在列表下方展开详情。音质选择、HQ 标记开关全局生效；
  语言/主题色/快捷键等按 `native/PLATFORMS.md` 契约标注为需原生侧实现，不假装已接通。
- **自定义标题栏**：`lib/titlebar.dart` 自绘 40 px 纯白标题栏（应用图标、状态胶囊、工具按钮、
  最小化/最大化/关闭），风格对齐 Salt Player for Windows。
  Windows 侧由 `tools/patch_windows_runner.py` 在 CI 里改掉 `WS_OVERLAPPEDWINDOW`、
  处理 `WM_NCCALCSIZE` 并注册 `halite/native` 窗口动作处理器，**系统标题栏不再叠一层**；
  详见 `native/PLATFORMS.md`。macOS / Linux 未接时按钮静默降级，不崩溃。
- **本地音乐**：侧栏只保留 `歌曲 · 专辑 · 艺术家 · 文件夹 · 音乐库 · 设置`，删掉「曲风」
  和 Bilibili / 网易云 / QQ 音乐 / Apple Music / 酷狗音乐这些在线音乐入口。
  五个本地视图在 `lib/library_views.dart`：分组曲目列表、专辑封面网格、艺术家头像网格、
  文件夹卡片行、音乐库统计页（含「刷新音乐库」）。**在线音乐能力没有删**——在线搜索、
  音源管理、取链仍走标题栏搜索 / 主区搜索 / 侧栏「音源管理」，只是不再占导航项。
- **拒绝示例数据**：五个视图只消费 `scanLibrary()` 返回的真实曲目，专辑/艺术家/文件夹分组与
  统计全部在 Dart 侧现算；库为 `null` 显示载入态，空库显示空态，不塞任何内置曲目。

## GitHub Actions

两个工作流，分工是「快速门禁」与「五平台出包」：

| 工作流 | 触发 | 做什么 |
| --- | --- | --- |
| `.github/workflows/ci.yml` | PR、push main、手动、**被 build.yml 复用** | 编译 QuickJS 音源宿主 → 跑 8 项双协议自检 → `flutter analyze` |
| `.github/workflows/build.yml` | push `v*` 标签、`workflow_dispatch` | 复用 ci.yml 做门禁，然后并行构建 5 个平台，最后自动发 Release |

PR 只跑 `ci.yml`，不启动五台构建机；`build.yml` 里各平台 job 都 `needs: verify`，门禁红了就不出包。
`ci.yml` 声明了 `workflow_call`，`build.yml` 用 `uses: ./.github/workflows/ci.yml` 复用，验证逻辑只有一份。

### 构建矩阵与产物

| Job | Runner | 关键步骤 | 产物 |
| --- | --- | --- | --- |
| `build-windows` | `windows-latest` | CMake 出 `halite_script.lib` + `quickjs.lib` → `link_native.py` 链进 runner → `flutter build windows --release` | `SaltPlayerNext-Windows-x64.zip`（含 exe） |
| `build-android` | `ubuntu-latest` | JDK 17 + NDK 26 → `libhalite_script.so` 放进 `jniLibs/arm64-v8a` → `flutter build apk --release --target-platform android-arm64` | `SaltPlayerNext-android-arm64.apk` |
| `build-linux` | `ubuntu-latest` | GTK3 依赖 → 静态库链进 runner → `flutter build linux --release` | `SaltPlayerNext-Linux-x64.tar.gz` |
| `build-macos` | `macos-latest` | Apple 工具链编译静态库 → `flutter build macos --release` | `SaltPlayerNext-macOS.zip` |
| `build-ios` | `macos-latest` | `flutter build ios --release --no-codesign` → 手工打成 Payload ipa | `SaltPlayerNext-iOS-unsigned.ipa`（未签名） |
| `release` | `ubuntu-latest` | `download-artifact` 合并 → `softprops/action-gh-release` | 全部产物挂到 tag Release 上 |

仓库只维护 `lib/` 与 `native/`，平台 runner 目录不入库（见 `.gitignore`），由 CI 用
`flutter create . --platforms=<...> --project-name saltplayernext --org dev.saltplayernext` 现场生成，
避免提交大段模板代码。`tools/link_native.py` 是幂等的，负责把 C 适配层追加链接到生成的 Windows / Linux runner。

**出包方式**：

```bash
git tag v0.1.0 && git push origin v0.1.0   # 全自动：构建 + 发 Release
```

或在 Actions 页手动 `Run workflow`，`only` 下拉可只构建单个平台（手动触发只上传 artifact，不误发 Release）。
Release 需要根级 `permissions: contents: write`（已配置），**不需要额外 secrets**；
`GITHUB_TOKEN` 由 Actions 自动注入。iOS 签名分发若后续要接，再引入证书与 provisioning profile 相关 secrets。

缓存：QuickJS 源码（`native/third_party/quickjs`，key `quickjs-src-<OS>-v1`）、Flutter SDK（`flutter-action` 自带 cache）。
想强制刷新 QuickJS，把 `build.yml` 里的 `QUICKJS_CACHE_VERSION` 与 `ci.yml` 里的 key 后缀一起 bump。

> 以下排障记录按当时真实情况保留旧产物名 `Halite-*` 与旧项目标识；改名后对应 `SaltPlayerNext-*` 与 `saltplayernext`。
> 内部库文件名、CMake 选项与通道名属于实现契约，未随软件名更改。

### 排障记录：首个 `workflow_dispatch` build #1

首次手动触发的结果：`verify` 绿、`macOS app` 绿（产出 16.5 MB `Halite-macOS`），
`Windows x64 exe` / `Android arm64 apk` / `Linux x64` 红，`iOS` 排队未完成，`发布 Release` 因 `needs` 失败被跳过。
所以用 `actions/runs/<id>/jobs` 的 step 级结论定位到三处：

| Job | 失败步骤 | 根因 | 修复 |
| --- | --- | --- | --- |
| Linux x64 | `把音源宿主链入 runner`（0 秒挂） | `link_native.py` 硬编码 `target_link_libraries(runner ...)`；Flutter 官方模板的 target 是 `${BINARY_NAME}`（= `--project-name halite`），脚本检查字符串不存在直接 `FAIL: 结构与预期不符` | 改为追加 `${BINARY_NAME}`，只检查 `add_executable` 存在；已用 Flutter `stable` 分支的真实 `linux.tmpl` / `windows.tmpl` runner CMakeLists 做本地回归 |
| Windows x64 exe | `编译 QuickJS 音源宿主静态库` | quickjs-ng 使用 `<stdatomic.h>`，MSVC 必须开 `/experimental:c11atomics`（官方 CMakeLists 里 `xcheck_add_c_compiler_flag` 就是干这个的），我们的 CMake 没加，编 `quickjs.c` 报 C1083 | CMake 里 `check_c_compiler_flag("/experimental:c11atomics")` 探测后加到 `quickjs`，同时补 CRT 弃用告警屏蔽；generator 改为明确 `-G "Visual Studio 17 2022" -A x64` |
| Android arm64 apk | `NDK 编译 libhalite_script.so` | 依赖 `sdkmanager` 现场装指定 NDK 版本，路径不确定 | 改为优先探测 runner 预装 NDK（校验 `build/cmake/android.toolchain.cmake` 存在），装新版本只作兜底 |

顺带做的三件加固：
- 静态库统一输出到 `native/build/lib`（含 `CMAKE_ARCHIVE_OUTPUT_DIRECTORY_<CONFIG>` 覆盖 VS 多配置 generator 的 `Release/` 子目录），桌面 runner 链接路径不再分平台猜；
- 三个易挂 job 的 CMake 步骤 `set -eo pipefail` + `tee cmake-<platform>.log`，**失败时自动上传 `cmake-log-<platform>` artifact**，下次再挂直接看日志，不用猜；
- `actions/setup-java` 升到 v5，消掉弃用告警。

> `actions/checkout@v4` / `actions/cache@v4` 的 "Node.js 20 is deprecated ... forced to run on Node.js 24" 是 runner 的强制升级提示，不影响结果，可以忽略。

本地复现验证：`cmake -S native -B ... -DHALITE_BUILD_CLI=ON` 产出 `lib/libquickjs.a` + `lib/libhalite_script.a`，
`tools/verify_sources.sh` 8 项全过，`link_native.py` 对真实 Flutter 模板幂等追加成功。

### 排障记录：build #2

手动重跑后 **4/5 平台已成功出包**：

| Artifact | 大小 |
| --- | --- |
| `Halite-macOS` | 16.5 MB |
| `Halite-Linux-x64` | 9.17 MB |
| `Halite-android-arm64` | 8.19 MB |
| `Halite-iOS-unsigned` | 6.55 MB |

只有 `Windows x64 exe` 仍红（1 error: `Process completed with exit code 1.`），`发布 Release` 因 `needs` 含失败 job 被跳过（0s）。
`cmake-log-windows` 只有 **285 Bytes**，说明日志停在 CMake configure 附近、编译输出几乎没有——
可能是 generator/探测阶段报错，也可能是多配置 generator 把 `.lib` 落在 `build/Release/` 导致 `test -f build/lib/*.lib` 落空。
两种可能都不需要再猜，本轮做了覆盖式加固：

- 去掉写死的 `-G "Visual Studio 17 2022"`，回到 #1 已验证能过 configure 的 `-A x64`；
- 新增 `tools/collect_libs.py`：递归找 `.lib`/`.a` 并统一归位到 `native/build/lib`，同时把实际路径打进日志；
- `cmake-log-windows` 改为 **`if: always()`** 上传，并附带 `CMakeConfigureLog.yaml` / `CMakeOutput.log` / `CMakeError.log`，
  无论哪一步挂都能一次拿到完整上下文。

> 手动触发的 run 在 `main` 分支上，`release` job 的 `startsWith(github.ref, 'refs/tags/v')` 不成立，所以**手动跑永远不会发 Release**；
> 想要 Release 页面带全部产物，需要在 Windows 全绿后 push 一个 `v*` tag。

### 排障记录：build #3（`only=windows`）

这次是手动触发且 `only=windows`，所以只有 `verify`（56s 绿）与 `Windows x64 exe`（1m47s 红）实跑，
其余 5 个 job 显示 skipped 是**预期行为**，不是失败；`发布 Release` 跳过也是预期（needs 含失败 job + 无 `v*` tag）。
页面 1 error + 2 warnings，唯一的新 artifact 是 `cmake-log-windows` **10.2 KB**
（sha256 `28e17103c0b45cb3a15c35e1bac86a6e1649610cb4dae3704e971e6b67611e03`）——
说明 `if: always()` 的日志收集生效了，日志比 #2 的 285 Bytes 完整得多。

step 级结论确认：失败仍在 `编译 QuickJS 音源宿主静态库`（27s），后面的链接/构建/打包全部 skipped。
GitHub 对公开仓库的 artifact 下载要求登录（API `401 Requires authentication`、job logs `403 Must have admin rights`），
所以那轮先把 C 层降级为诊断项保证 exe 能出包；随后用户把 10.2 KB 日志正文贴了出来，**根因一锤定音**：

```
-- Building for: Visual Studio 18 2026
-- The C compiler identification is MSVC 19.52.37032.0
-- Performing Test QJS_HAVE_C11ATOMICS - Success
-- Configuring done (17.4s)
...
vcruntime_c11_stdatomic.h(16,1): error C1189: #error: "C atomics require C11 or later"
```

`QJS_HAVE_C11ATOMICS - Success` 曾误导排查方向：`check_c_compiler_flag` 只测"编译器接不接受这个 flag"，
不测"`<stdatomic.h>` 能不能真编过"。MSVC 默认不定义 `__STDC_VERSION__`，
其 `vcruntime_c11_stdatomic.h` 要求 `__STDC_VERSION__ >= 201112L`，所以光有 `/experimental:c11atomics`
仍会 C1189。对照 quickjs-ng 官方 `CMakeLists.txt` 第 9–11 行：

```cmake
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_STANDARD 11)
```

我们的 CMake 少了这两句。修复：

- `native/CMakeLists.txt` 补 `CMAKE_C_STANDARD 11` / `CMAKE_C_STANDARD_REQUIRED ON` / `CMAKE_C_EXTENSIONS OFF`；
- MSVC 分支用 `check_c_source_compiles` **真编一段 `atomic_fetch_add`**，把 `/std:c11 /experimental:c11atomics`
  在 configure 阶段就验证掉，不再等 27 秒后 build 阶段才炸；并显式 `target_compile_options(quickjs PRIVATE /std:c11 ...)`；
- Windows 步骤去掉 `-DCMAKE_BUILD_TYPE=Release`（VS 多配置 generator 忽略它，产生 `unused-cli` 警告）；
- 保留 `continue-on-error` 解耦、`link_native.py` 库守卫与 `always()` 日志作为安全网：
  C 层修好后 `collect_libs.py` 会归位两个 `.lib`，链接脚本自动把宿主链进 exe。

本地回归：`cmake -S native -B ...` 产出的 `flags.make` 里出现 `-std=c11`（证明标准设置生效），
两个静态库正常生成，8 项音源协议自检全过。

### 排障记录：verify 门禁（`CMAKE_C_EXTENSIONS OFF` 的副作用）

这轮挂的**不是 Windows**，而是 `ci.yml` 的「编译 halite_script_cli」步骤（27s，ubuntu-latest / GCC 15.2.0）：
`needs: verify` 一红，`build.yml` 的 5 个平台 job 全部 skipped，所以页面上看不到任何安装包，属于预期连锁。

```
native/halite_script.c:108:46: error: implicit declaration of function 'strdup'
native/halite_script.c:108:46: error: returning 'int' from a function with return type 'char *'
```

上一轮为了修 MSVC C1189 加了 `CMAKE_C_EXTENSIONS OFF`，等价于严格 `-std=c11`
（本地 `flags.make` 显示 `-O3 -DNDEBUG -std=c11`）。glibc 在 `__STRICT_ANSI__` 下
不再从 `<string.h>` 声明 POSIX 的 `strdup`；GCC 14+ 又把 `implicit-function-declaration`
从 warning 升级为 error，于是两个错误一起爆。之前本地 gcc 11 默认 `gnu11`，
且 `halite_script_cli` target 单独挂了 `_GNU_SOURCE`，所以只有 STATIC 库 target 中招——
日志里 `[88%] Built target halite_script_cli` 成功、STATIC 库失败，正好印证。

修复（不靠加宏掩盖，直接去掉依赖）：

```c
/* 不用 strdup：POSIX 而非 ISO C，MSVC 里叫 _strdup */
static char *xstrdup(const char *s) {
    s = s ? s : "";
    size_t n = strlen(s) + 1;
    char *p = malloc(n);
    if (p) memcpy(p, s, n);
    return p;
}
```

同时把 `snprintf(err, sizeof(err), "cannot read %s", path)` 改成 `%.900s`，
消掉日志里那条 `-Wformat-truncation` 警告，避免下次换编译器又被噪音干扰。

本地回归三重验证：
`gcc -std=c11 -Werror=implicit-function-declaration -Werror=int-conversion` 直接编译通过；
CMake 完整构建（两个 target 的 `flags.make` 都是 `-std=c11`、无 `_GNU_SOURCE`，
与 CI 配置一致）三个 target 全部 `Built target`；8 项音源协议自检全过。

> 经验：`CMAKE_C_STANDARD 11` 是修 MSVC 的正解，但 `CMAKE_C_EXTENSIONS OFF`
> 会顺手收紧 POSIX 可见性；写跨平台 C 时，凡是 `strdup` / `strcasecmp` /
> `getline` 这类 POSIX-only 函数都值得换成纯 ISO C 实现，别依赖 glibc 扩展。

### 排障记录：Windows runner 补丁的 cp1252 输出编码

`自定义标题栏原生补丁` 步骤 1s 挂掉：

```
File "...\Lib\encodings\cp1252.py", line 19, in encode
UnicodeEncodeError: 'charmap' codec can't encode characters in position 33-36
```

`windows-latest` 的 Python 3.12 stdout 默认 **cp1252**（不是 UTF-8），而
`tools/patch_windows_runner.py` 的 progress label 里有中文（`CreateWindow style -> 无标题栏`），
`print` 在编码阶段就抛异常——补丁逻辑本身一行都没跑到。

修复（两层，都不依赖 runner 的区域设置）：

- 脚本所有**运行时输出**（progress / FAIL / OK）改成纯 ASCII；同时把**写进 C++ 文件的注释**
  也改成英文，生成物全 ASCII，顺带避免 MSVC 在 cp936 环境下读 UTF-8 无 BOM 源文件报 C4819；
- 入口加 `sys.stdout.reconfigure(errors="backslashreplace")` 兜底：即使 checkout 路径含中文，
  `print` 也只会输出 `\uXXXX` 转义而不是崩溃。

本地用 `PYTHONIOENCODING=cp1252` 完整模拟 Windows runner 跑了两遍（首次补丁 + 幂等重跑），
再跑 `link_native.py windows`，产物 7 个文件全部 `non_ascii=0`；并核对了 Flutter engine
`FlutterViewController::engine()` 返回 `FlutterEngine*`，与通道注册函数签名一致。

### 已知边界

- iOS 只产**未签名** ipa：签名分发必须有 Apple Developer 证书与 macOS/Xcode 配置，Action 里不硬塞。
- macOS runner 是 Xcode 工程，CI 里验证了 C 适配层能用 Apple 工具链编译，但把 `.a` 链进 Xcode target
  以及各平台的 `hs_set_http` / JNI 桥接仍需按 `native/PLATFORMS.md` 契约补齐；在此之前 apk 能装能跑 UI，
  音源导入会走 `bridge.dart` 里的 `MissingPluginException` 降级而不崩溃。
- `flutter analyze` 目前带 `--no-fatal-infos --no-fatal-warnings`，等本地跑过一次全量 lint 后可收紧。

## 本次新增：LX Music 与 MusicFree 音源支持

两套音源生态的载体都是 JavaScript 脚本，但**"拒绝 WebView"与"支持音源"并不冲突**——
不用隐藏 BrowserWindow，也不用 Chromium，直接嵌入 **QuickJS** 原生引擎即可：

- QuickJS 是纯 C 的几个文件、无外部依赖，极简程序约 210–367 KiB x86 代码，
  ES2025 近乎全支持，引用计数 GC 让内存确定可控，runtime 完整生命周期 < 300 µs，MIT 许可；
- 已有同类实现把 lx-music 兼容格式跑在 QuickJS 原生引擎上，验证了这条路可行。

### 协议差异与统一方式

| | MusicFree 插件 | LX Music 自定义音源 |
| --- | --- | --- |
| 形态 | 导出特定数据结构的 CommonJS 模块（`module.exports`） | 事件驱动脚本，全局 `globalThis.lx` + `EVENT_NAMES` |
| 元信息 | 导出字段 `platform` / `version` / `author` | 文件头块注释 `@name` / `@description` / `@version` / `@author` / `@homepage` |
| 能力声明 | 导出函数本身（`search` / `getMediaSource` / `getLyric` / `getAlbumInfo` …） | `lx.send(EVENT_NAMES.inited, {sources})` 声明平台与音质 |
| 取链 | 调用 `getMediaSource(musicItem)` → `{url, headers}` | `lx.on(EVENT_NAMES.request, handler)`，宿主发 `musicUrl` 事件，脚本 `sendResponse` |
| 网络 | `fetch` / axios（宿主代理） | `lx.request(url, options, callback)`（宿主代理） |
| 加密 | 无固定要求 | `lx.utils.crypto` 提供 `md5` / `aesEncrypt` / `rsaEncrypt` / `randomBytes` |
| 搜索 | 有 `search` | **协议里没有 search**，只负责取址 |

统一入口 `hs_call(id, method, argsJson)`，method 只有 `search` / `resolve` / `lyric` / `pic`：

```
Dart  ── halite/sources ──►  原生插件  ──►  halite_script.h (QuickJS)
                                            ├─ bootstrap_musicfree.js  CommonJS + fetch 注入
                                            └─ bootstrap_lx.js         lx / EVENT_NAMES / crypto 注入
```

取链策略：LX 音源没有搜索能力，所以搜索走 MusicFree 插件或自建搜索源；
播放时按「曲目所属源 → 有能力且平台匹配的源」依次尝试解析，任一失败静默回落。
曲目对象保留插件返回的完整 `musicItem`（`songmid` / `hash` / `albumId` 等）在 `extra` 里，
LX 脚本需要这些平台专属 id 时不会被裁掉。

### 音质映射（宿主统一值 → 协议值）

| SaltPlayerNext | 展示 | LX `info.type` | MusicFree key |
| --- | --- | --- | --- |
| lq | 流畅 | `128k` | low |
| sq | 标准 | `192k` | standard |
| hq | 高品 | `320k` | high |
| lossless | 无损 | `flac` | super |
| hires | Hi-Res | `flac24bit` | super |

LX 脚本 `qualitys` 声明的合法值为 `128k` / `320k` / `flac` / `flac24bit`。

### 预算核算（约束：内存 < 100 MB、存储 < 100 MB）

| 项 | 估算 |
| --- | --- |
| QuickJS 静态链接进二进制 | +0.3–0.8 MB（strip 后） |
| 每音源 JSContext | 约 1–3 MB，共用单个 JSRuntime，硬上限 16 MB |
| 音源脚本 | 用户导入的文本，几十 KB，**不打进安装包** |
| 宿主 HTTP 代理 | 复用系统网络栈（WinHTTP / NSURLSession / OkHttp），不打包 curl/openssl 发行文件 |
| 图片缓存 | 上限 12 张 / 24 MB（`main.dart` 里设定），封面按需取不常驻 |
| 解码缓冲 | 原生侧环形缓冲 < 4 MB，Dart 侧不持有 PCM |
| 窗口背景 | 纯白实底，Dart 侧不生成位图、不做 `BackdropFilter` 模糊 |
| 典型常驻内存 | 桌面约 45–70 MB，移动端约 35–60 MB（取决于解码器与系统 Flutter 引擎） |

## 目录

```
.github/workflows/
  ci.yml                    PR 门禁 + 可复用验证作业
  build.yml                 五平台构建 + 自动发 Release
lib/                        Dart UI 与状态层
  app.dart                  主框架、侧边栏、曲目列表、播放条、音源/搜索浮层
  settings.dart             设置页（分组卡片 + 详情展开）
  titlebar.dart             自定义标题栏与窗口三按钮
  theme.dart                设计令牌：统一字重 / 纯白配色
  acrylic.dart              窗口策略与实底容器
  library_views.dart        本地音乐五视图（全部由媒体库派生）
  bridge.dart / models.dart / player.dart / sources.dart
native/
  halite_script.h/c         统一音源适配层 + 协议自检 CLI
  bootstrap_*.js            两套协议的宿主环境注入
  CMakeLists.txt            跨平台 CMake（含 Android SHARED 产物）
  PLATFORMS.md              五平台原生实现契约
  examples/                示例插件、示例音源脚本、HTTP 链路自检
  bin/halite_script         已编译的 Linux 自检原型
tools/
  fetch_quickjs.sh          拉取 quickjs-ng（CI 缓存配合）
  verify_sources.sh         8 项协议自检（CI 与本地共用）
  link_native.py            把静态库链入生成的桌面 runner
  collect_libs.py           归位多配置 generator 产出的静态库
  patch_windows_runner.py   去掉系统标题栏 + 接通自绘标题栏窗口动作
```

## 已经跑通的验证（Linux x86_64，gcc 11 + quickjs-ng）

C 适配层无外部依赖：MD5 用内置实现（结果与 OpenSSL 一致），随机数用系统 CSPRNG
（POSIX `/dev/urandom`、Windows `BCryptGenRandom`），curl 版 HTTP 代理只在 POSIX 自检里启用。

```bash
bash tools/fetch_quickjs.sh
cmake -S native -B build/native -DCMAKE_BUILD_TYPE=Release -DHALITE_BUILD_CLI=ON
cmake --build build/native --parallel 2
bash tools/verify_sources.sh build/native/halite_script_cli
```

`verify_sources.sh` 共 8 项断言，本地实测 `ALL 8 CHECKS PASSED`：

```
mf descriptor → {"kind":"musicfree","capabilities":["search","getMediaSource","getLyric"],...}
mf search    → {"data":[{"title":"曹操 (示例结果)","id":"mf-001",...}]}
mf resolve   → {"url":"https://example.invalid/audio/mf-001.mp3","headers":{...}}
mf lyric     → {"rawLrc":"[00:00.00] SaltPlayerNext 音源适配层已就绪"}
lx descriptor→ {"kind":"lxmusic","platforms":["kw"],"qualitys":["128k","320k","flac"],...}
lx resolve   → {"url":"https://example.invalid/kw/123?q=flac&sig=902fbdd2b1df0c4f70b4a5d23525e932"}
lx search    → {"error":"LX 音源协议没有 search 动作：..."}
http 代理    → {"url":"https://example.invalid/stream.mp3?id=mf-001"}
```

## 合规说明

应用**不内置任何可播放音源**。MusicFree 插件与 LX Music 音源脚本均由用户自行导入，
脚本运行在受控的 QuickJS 沙箱中，只能经宿主代理发起网络请求；请自行鉴别第三方脚本的安全性，
并遵守所用音源的服务条款与版权要求。

## 参考

- QuickJS 官方主页与文档：https://bellard.org/quickjs/
- LX Music 自定义源脚本编写说明：http://lxmusic.toside.cn/mobile/custom-source
- LX 兼容协议（音质/事件/网络）：https://sakura-player.pyabunny.com/plugins/lx.html
- MusicFree 插件机制简介：https://musicfree.catcat.work/plugin/introduction.html
- MusicFree 基本媒体类型：https://musicfree.catcat.work/plugin/basic-type
