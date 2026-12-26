#include "theme.h"
#include <QFontDatabase>

Theme::Theme(QObject *parent) : QObject(parent) {
    // 不写死某个字体名：按平台挑第一个真实存在的中文字体，失败则回落到 Qt 默认。
    const QStringList candidates = {
        "Microsoft YaHei UI", "Microsoft YaHei",
        "PingFang SC", "Noto Sans CJK SC", "WenQuanYi Micro Hei",
        "Source Han Sans SC", "SimHei"
    };
    const QStringList available = QFontDatabase::families();
    for (const QString &c : candidates) {
        if (available.contains(c, Qt::CaseInsensitive)) {
            m_fontFamily = c;
            return;
        }
    }
    m_fontFamily = QFontDatabase::systemFont(QFontDatabase::GeneralFont).family();
}
