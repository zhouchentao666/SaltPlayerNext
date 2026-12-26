#pragma once
#include <QObject>
#include <QColor>
#include <QString>

/// 设计令牌（QML 上下文属性 "T"）。
/// 字重只允许 Normal(400) / Medium(500) 两档：中文字体普遍没有 600/700 字面，
/// 混用会触发"合成加粗"，与真实字重并排出现粗细参差。
class Theme : public QObject {
    Q_OBJECT
public:
    explicit Theme(QObject *parent = nullptr);

    Q_PROPERTY(QColor accent READ accent CONSTANT)
    QColor accent() const { return QColor(QStringLiteral("#2F7BF6")); }
    Q_PROPERTY(QColor accentSoft READ accentSoft CONSTANT)
    QColor accentSoft() const { return QColor(QStringLiteral("#E8F1FF")); }
    Q_PROPERTY(QColor ink READ ink CONSTANT)
    QColor ink() const { return QColor(QStringLiteral("#1B1D21")); }
    Q_PROPERTY(QColor inkSub READ inkSub CONSTANT)
    QColor inkSub() const { return QColor(QStringLiteral("#6E737C")); }
    Q_PROPERTY(QColor inkFaint READ inkFaint CONSTANT)
    QColor inkFaint() const { return QColor(QStringLiteral("#9AA0A8")); }
    Q_PROPERTY(QColor hq READ hq CONSTANT)
    QColor hq() const { return QColor(QStringLiteral("#E8862E")); }
    Q_PROPERTY(QColor surface READ surface CONSTANT)
    QColor surface() const { return QColor(QStringLiteral("#FFFFFF")); }
    Q_PROPERTY(QColor sidebar READ sidebar CONSTANT)
    QColor sidebar() const { return QColor(QStringLiteral("#F7F8FA")); }
    Q_PROPERTY(QColor hover READ hover CONSTANT)
    QColor hover() const { return QColor(QStringLiteral("#F2F4F7")); }
    Q_PROPERTY(QColor border READ border CONSTANT)
    QColor border() const { return QColor(QStringLiteral("#E6E8EC")); }
    Q_PROPERTY(QColor hairline READ hairline CONSTANT)
    QColor hairline() const { return QColor(QStringLiteral("#EDEFF2")); }
    Q_PROPERTY(QColor ambientBlue READ ambientBlue CONSTANT)
    QColor ambientBlue() const { return QColor(QStringLiteral("#93C4FF")); }
    Q_PROPERTY(QColor ambientWarm READ ambientWarm CONSTANT)
    QColor ambientWarm() const { return QColor(QStringLiteral("#FFB98A")); }

    Q_PROPERTY(qreal fsXs READ fsXs CONSTANT)
    qreal fsXs() const { return 11; }
    Q_PROPERTY(qreal fsSm READ fsSm CONSTANT)
    qreal fsSm() const { return 12.5; }
    Q_PROPERTY(qreal fsMd READ fsMd CONSTANT)
    qreal fsMd() const { return 14; }
    Q_PROPERTY(qreal fsLg READ fsLg CONSTANT)
    qreal fsLg() const { return 16; }
    Q_PROPERTY(qreal fsXl READ fsXl CONSTANT)
    qreal fsXl() const { return 24; }
    Q_PROPERTY(qreal sidebarWidth READ sidebarWidth CONSTANT)
    qreal sidebarWidth() const { return 226; }
    Q_PROPERTY(qreal titleBarHeight READ titleBarHeight CONSTANT)
    qreal titleBarHeight() const { return 40; }
    Q_PROPERTY(qreal playerBarHeight READ playerBarHeight CONSTANT)
    qreal playerBarHeight() const { return 76; }
    Q_PROPERTY(qreal rowHeight READ rowHeight CONSTANT)
    qreal rowHeight() const { return 66; }
    Q_PROPERTY(qreal coverSize READ coverSize CONSTANT)
    qreal coverSize() const { return 46; }
    Q_PROPERTY(qreal radiusSm READ radiusSm CONSTANT)
    qreal radiusSm() const { return 6; }
    Q_PROPERTY(qreal radiusMd READ radiusMd CONSTANT)
    qreal radiusMd() const { return 10; }
    Q_PROPERTY(qreal radiusLg READ radiusLg CONSTANT)
    qreal radiusLg() const { return 14; }

    Q_PROPERTY(int fwNormal READ fwNormal CONSTANT)
    Q_PROPERTY(int fwMedium READ fwMedium CONSTANT)
    int fwNormal() const { return 400; }
    int fwMedium() const { return 500; }

    /// 平台默认中文字体：QML 里所有 Text 显式指定，避免中英文落到不同回退字体。
    Q_PROPERTY(QString fontFamily READ fontFamily CONSTANT)
    QString fontFamily() const { return m_fontFamily; }

private:
    QString m_fontFamily;
};
