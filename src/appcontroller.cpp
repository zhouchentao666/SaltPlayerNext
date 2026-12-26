#include "appcontroller.h"
#include <QQuickWindow>
#include <QGuiApplication>
#include <QtGlobal>

AppController::AppController(QObject *parent) : QObject(parent) {}

bool AppController::isDesktop() const {
#if defined(Q_OS_WIN) || defined(Q_OS_MACOS) || (defined(Q_OS_LINUX) && !defined(Q_OS_ANDROID))
    return true;
#else
    return false;
#endif
}

void AppController::minimize() { if (m_window) m_window->showMinimized(); }

void AppController::maximizeOrRestore() {
    if (!m_window) return;
    if (m_window->visibility() == QQuickWindow::Maximized ||
        m_window->visibility() == QQuickWindow::FullScreen)
        m_window->showNormal();
    else
        m_window->showMaximized();
}

void AppController::close() { if (m_window) m_window->close(); }

// QQuickWindow::startSystemMove() 由各平台 Qt 插件实现：Windows 走 SC_MOVE、
// macOS 走 performWindowDragWithEvent、Wayland/X11 走对应的拖动手势。
// 比自己 SendMessage / gtk_window_begin_move_drag 都稳，且是同一份代码。
void AppController::startDrag() { if (m_window) m_window->startSystemMove(); }

void AppController::toggleSidebar() {
    m_sidebar = !m_sidebar;
    emit sidebarVisibleChanged();
}

void AppController::setStatus(const QString &s) {
    m_status = s;
    emit statusTextChanged();
}
