#!/usr/bin/env python3
"""给 flutter create 生成的 Windows runner 打补丁：去掉系统标题栏 + 接通自定义标题栏。

背景：Flutter 的 Win32 runner 用 WS_OVERLAPPEDWINDOW 创建窗口，自带系统标题栏。
之前 Dart 侧画了 40px 自绘标题栏，但原生 initWindow() 没实现，结果**两套标题栏叠在一起**
（截图里上面一条系统栏、下面一条自绘栏）。本脚本在 `flutter create` 之后、
`flutter build windows` 之前运行，对生成的 runner 做幂等替换，并新增一个
`salt_window_channel.cpp`，把窗口动作接到 `halite/native` MethodChannel。

做法（对齐 Salt Player for Windows / bitsdojo_window 的常见方案）：
  1. 窗口样式改为 WS_POPUP | WS_THICKFRAME | WS_SYSMENU | ... —— 不再有 WS_CAPTION；
  2. WM_NCCALCSIZE 在 wparam==TRUE 时直接返回 0，让客户区铺满整个窗口；
  3. DwmExtendFrameIntoClientArea(-1) 把 DWM 帧扩到客户区，保住系统阴影/圆角/贴边吸附；
  4. 自绘标题栏的拖动用 WM_SYSCOMMAND + SC_MOVE|HTCAPTION，最大化/最小化/关闭用
     Win32 API，全部经 MethodChannel 暴露给 Dart。

用法：python tools/patch_windows_runner.py
"""
import pathlib
import sys

# GitHub windows-latest runs Python with cp1252 stdout. All messages below are
# ASCII, but keep a guard so a localized checkout path cannot crash the build.
try:
    sys.stdout.reconfigure(errors="backslashreplace")
except (AttributeError, OSError):
    pass

ROOT = pathlib.Path(__file__).resolve().parent.parent
RUNNER = ROOT / "windows" / "runner"
MARKER = "// --- SaltPlayerNext custom title bar ---"

CHANNEL_CPP = r'''#include "salt_window_channel.h"

#include <windows.h>

#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include "win32_window.h"

namespace {

using Channel = flutter::MethodChannel<flutter::EncodableValue>;
using Result = flutter::MethodResult<flutter::EncodableValue>;

// SC_MOVE | HTCAPTION is the standard Win32 way to start a window drag loop;
// the system handles subsequent mouse messages.
void StartDrag(HWND hwnd) {
  ReleaseCapture();
  SendMessage(hwnd, WM_SYSCOMMAND, SC_MOVE | HTCAPTION, 0);
}

}  // namespace

void RegisterWindowChannel(Win32Window* window,
                           flutter::FlutterEngine* engine) {
  auto channel = std::make_unique<Channel>(
      engine->messenger(), "halite/native",
      &flutter::StandardMethodCodec::GetInstance());
  Channel* keep = channel.get();
  // The channel must outlive the handler; Win32Window owns it.
  window->SetMethodChannel(std::move(channel));

  keep->SetMethodCallHandler(
      [window](const flutter::MethodCall<flutter::EncodableValue>& call,
               std::unique_ptr<Result> result) {
        HWND hwnd = window->GetHandle();
        const std::string& name = call.method_name();
        if (name == "initWindow" || name == "applyAcrylic") {
          // Borderless frame is set up statically in Win32Window::Create.
          // Return true for "host handled", but do NOT enable translucent backdrop:
          // a pure white surface must not show grey gradients.
          result->Success(flutter::EncodableValue(true));
        } else if (name == "minimize") {
          ShowWindow(hwnd, SW_MINIMIZE);
          result->Success();
        } else if (name == "maximizeOrRestore") {
          ShowWindow(hwnd, IsZoomed(hwnd) ? SW_RESTORE : SW_MAXIMIZE);
          result->Success();
        } else if (name == "close") {
          PostMessage(hwnd, WM_CLOSE, 0, 0);
          result->Success();
        } else if (name == "startDrag") {
          if (hwnd) StartDrag(hwnd);
          result->Success();
        } else {
          // scanLibrary / setQueue / play / ... belong to other native plugins.
          // NotImplemented degrades gracefully on the Dart side.
          result->NotImplemented();
        }
      });
}
'''

CHANNEL_H = r'''#ifndef RUNNER_SALT_WINDOW_CHANNEL_H_
#define RUNNER_SALT_WINDOW_CHANNEL_H_

#include <flutter/flutter_engine.h>
#include <flutter/method_channel.h>
#include <flutter/encodable_value.h>

#include <memory>

class Win32Window;

// Registers the halite/native window-action handler; Win32Window owns the channel.
void RegisterWindowChannel(Win32Window* window, flutter::FlutterEngine* engine);

#endif  // RUNNER_SALT_WINDOW_CHANNEL_H_
'''

# Win32Window needs to own a MethodChannel; GetHandle() is already public.
WIN32_H_INCLUDES = r'''#include <flutter/method_channel.h>
#include <flutter/encodable_value.h>'''

WIN32_H_SETTER = r'''
  // Registered by salt_window_channel.cpp; lifetime follows the window.
  void SetMethodChannel(
      std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel) {
    method_channel_ = std::move(channel);
  }
'''

WIN32_H_FIELD = r'''
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> method_channel_;
'''


def replace_once(text: str, old: str, new: str, label: str) -> str:
    if new in text:
        print(f"  already: {label}")
        return text
    if old not in text:
        raise SystemExit(f"FAIL: anchor not found [{label}]; runner template may have changed:\n{old[:160]}")
    print(f"  patched: {label}")
    return text.replace(old, new, 1)


def main() -> int:
    if not (RUNNER / "win32_window.cpp").is_file():
        print(f"FAIL: {RUNNER} not found; run flutter create . --platforms=windows first")
        return 1
    print(f"patching {RUNNER}")

    # ---- 1) win32_window.cpp: style / DWM frame / WM_NCCALCSIZE ----
    p = RUNNER / "win32_window.cpp"
    s = p.read_text(encoding="utf-8")
    if MARKER not in s:
        s = s.replace('#include "win32_window.h"', '#include "win32_window.h"\n' + MARKER, 1)
        s = replace_once(
            s,
            "      window_class, title.c_str(), WS_OVERLAPPEDWINDOW,",
            "      window_class, title.c_str(),\n"
            "      WS_POPUP | WS_THICKFRAME | WS_SYSMENU | WS_MINIMIZEBOX | WS_MAXIMIZEBOX,",
            "CreateWindow style -> borderless",
        )
        s = replace_once(
            s,
            "  UpdateTheme(window);",
            "  // Extend the DWM frame into the client area to keep system shadow,\n"
            "  // rounded corners and snap; WM_NCCALCSIZE then fills the window.\n"
            "  MARGINS margins = {-1, -1, -1, -1};\n"
            "  DwmExtendFrameIntoClientArea(window, &margins);\n\n"
            "  UpdateTheme(window);",
            "DwmExtendFrameIntoClientArea",
        )
        s = replace_once(
            s,
            "  switch (message) {\n    case WM_DESTROY:",
            "  switch (message) {\n"
            "    case WM_NCCALCSIZE:\n"
            "      // Let the client area fill the whole window; no system caption.\n"
            "      if (wparam == TRUE) return 0;\n"
            "      break;\n\n"
            "    case WM_DESTROY:",
            "WM_NCCALCSIZE handler",
        )
        p.write_text(s, encoding="utf-8")
    else:
        print("  already: win32_window.cpp")

    # ---- 2) win32_window.h: own the MethodChannel ----
    p = RUNNER / "win32_window.h"
    s = p.read_text(encoding="utf-8")
    if MARKER not in s:
        s = replace_once(s, "#include <string>",
                         "#include <string>\n" + MARKER + "\n" + WIN32_H_INCLUDES,
                         "win32_window.h includes")
        s = replace_once(s, "  HWND GetHandle();", "  HWND GetHandle();" + WIN32_H_SETTER,
                         "win32_window.h SetMethodChannel")
        s = replace_once(s, "  HWND child_content_ = nullptr;",
                         "  HWND child_content_ = nullptr;\n" + WIN32_H_FIELD,
                         "win32_window.h field")
        p.write_text(s, encoding="utf-8")
    else:
        print("  already: win32_window.h")

    # ---- 3) new channel implementation ----
    for name, content in [("salt_window_channel.h", CHANNEL_H), ("salt_window_channel.cpp", CHANNEL_CPP)]:
        f = RUNNER / name
        if not f.exists():
            f.write_text(content, encoding="utf-8")
            print(f"  created: {name}")
        else:
            print(f"  already: {name}")

    # ---- 4) flutter_window.cpp: register handler ----
    p = RUNNER / "flutter_window.cpp"
    s = p.read_text(encoding="utf-8")
    if "RegisterWindowChannel" not in s:
        s = replace_once(s, '#include "flutter/generated_plugin_registrant.h"',
                         '#include "flutter/generated_plugin_registrant.h"\n#include "salt_window_channel.h"',
                         "flutter_window.cpp include")
        s = replace_once(s, "  RegisterPlugins(flutter_controller_->engine());",
                         "  RegisterPlugins(flutter_controller_->engine());\n"
                         "  RegisterWindowChannel(this, flutter_controller_->engine());",
                         "flutter_window.cpp register")
        p.write_text(s, encoding="utf-8")
    else:
        print("  already: flutter_window.cpp")

    # ---- 5) runner/CMakeLists.txt: add new source ----
    p = RUNNER / "CMakeLists.txt"
    s = p.read_text(encoding="utf-8")
    if "salt_window_channel.cpp" not in s:
        s = replace_once(s, '  "win32_window.cpp"', '  "win32_window.cpp"\n  "salt_window_channel.cpp"', "runner CMakeLists sources")
        p.write_text(s, encoding="utf-8")
    else:
        print("  already: runner/CMakeLists.txt")

    print("OK: system title bar removed; custom title bar window actions wired")
    return 0


if __name__ == "__main__":
    sys.exit(main())
