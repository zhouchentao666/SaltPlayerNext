#pragma once
#include <QObject>
#include <QString>

class QQuickWindow;

/// QML 上下文属性 "App"：窗口动作 + 全局 UI 状态。
/// 自绘标题栏不依赖任何生成模板，窗口对象由 main.cpp 在加载首帧后注入。
class AppController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isDesktop READ isDesktop CONSTANT)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusTextChanged)
    Q_PROPERTY(bool sidebarVisible READ sidebarVisible NOTIFY sidebarVisibleChanged)
public:
    explicit AppController(QObject *parent = nullptr);
    bool isDesktop() const;
    QString statusText() const { return m_status; }
    bool sidebarVisible() const { return m_sidebar; }
    void setWindow(QQuickWindow *w) { m_window = w; }

    Q_INVOKABLE void minimize();
    Q_INVOKABLE void maximizeOrRestore();
    Q_INVOKABLE void close();
    Q_INVOKABLE void startDrag();
    Q_INVOKABLE void toggleSidebar();
    Q_INVOKABLE void setStatus(const QString &s);

signals:
    void statusTextChanged();
    void sidebarVisibleChanged();

private:
    QQuickWindow *m_window = nullptr;
    QString m_status = QStringLiteral("已断开");
    bool m_sidebar = true;
};
