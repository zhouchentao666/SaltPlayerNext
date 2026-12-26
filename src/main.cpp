#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>
#include <QDir>
#include <QFile>
#include <QStandardPaths>
#include <QFontDatabase>

#include "theme.h"
#include "appcontroller.h"
#include "library.h"
#include "sourcehost.h"
#include "player.h"
#include "windowstyle.h"

extern "C" {
#include "halite_script.h"
}

namespace {
/// bootstrap 是 QML/JS 宿主环境注入脚本，打进 qrc；C 宿主按文件路径读取，
/// 因此启动时释放到可写目录并注入路径。目录里只放这两个文本文件。
QString unpackBootstrap() {
    QDir dir(QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation) +
             QStringLiteral("/bootstrap"));
    if (!dir.exists()) dir.mkpath(QStringLiteral("."));
    const QStringList names = {QStringLiteral("bootstrap_musicfree.js"),
                               QStringLiteral("bootstrap_lx.js")};
    for (const QString &n : names) {
        const QString dst = dir.filePath(n);
        QFile::remove(dst);
        QFile::copy(QStringLiteral(":/native/") + n, dst);
        QFile::setPermissions(dst, QFile::ReadOwner | QFile::WriteOwner);
    }
    return dir.absolutePath();
}
} // namespace

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("SaltPlayerNext"));
    QGuiApplication::setOrganizationName(QStringLiteral("dev.saltplayernext"));

    hs_set_bootstrap_dir(unpackBootstrap().toUtf8().constData());

    Theme theme;
    AppController appCtl;
    Library library;
    SourceHost sources;
    Player player(&library);

    QQmlApplicationEngine engine;
    QQmlContext *ctx = engine.rootContext();
    ctx->setContextProperty(QStringLiteral("T"), &theme);
    ctx->setContextProperty(QStringLiteral("App"), &appCtl);
    ctx->setContextProperty(QStringLiteral("Lib"), &library);
    ctx->setContextProperty(QStringLiteral("Sources"), &sources);
    ctx->setContextProperty(QStringLiteral("Player"), &player);

    engine.load(QUrl(QStringLiteral("qrc:/qml/Main.qml")));
    if (engine.rootObjects().isEmpty()) return -1;

    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (window) {
        // 桌面：去掉系统标题栏，改由 qml/CmpTitleBar.qml 自绘；移动端保留系统栏。
        if (appCtl.isDesktop()) {
            window->setFlag(Qt::FramelessWindowHint, true);
            WindowStyle::apply(window, false); // 纯白底，不启用 Mica/亚克力
        }
        appCtl.setWindow(window);
        window->resize(1280, 800);
        window->setMinimumSize(QSize(760, 520));
    }
    return app.exec();
}
