#include "windowstyle.h"
#include <QQuickWindow>

#if defined(Q_OS_WIN)
#include <windows.h>
#include <dwmapi.h>
#include <QNativeInterface>
#include <QGuiApplication>
// macOS 的 NSVisualEffectView / titlebarAppearsTransparent 需要 ObjC++(.mm)。
// 默认口径是纯白实底，本文件保持纯 C++ 以便五平台用同一套编译规则；
// 需要透明标题栏时新增 windowstyle_mac.mm 并在 CMake 里按 APPLE 条件加入。
#endif

void WindowStyle::apply(QQuickWindow *window, bool enableBackdrop) {
    if (!window) return;
#if defined(Q_OS_WIN)
    auto *native = window->nativeInterface<QNativeInterface::Private::QWindowsWindow>();
    if (!native) return;
    HWND hwnd = reinterpret_cast<HWND>(native->handle());
    // 帧扩展到客户区：保住系统阴影、圆角与贴边吸附（WinUI 应用的常见做法）。
    MARGINS m = {-1, -1, -1, -1};
    DwmExtendFrameIntoClientArea(hwnd, &m);
    if (enableBackdrop) {
        // DWMWA_SYSTEMBACKDROP_TYPE = 38, DWMSBT_TRANSIENTWINDOW = 3 (Acrylic)
        int value = 3;
        DwmSetWindowAttribute(hwnd, 38, &value, sizeof(value));
    }
#else
    (void)enableBackdrop;
#endif
}
