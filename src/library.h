#pragma once
#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QString>
#include <QVector>

struct Track {
    QString id, title, artist, album, path, sectionKey, coverKey, sourceId;
    int durationMs = 0;
    bool hq = false;
    QVariantMap extra;
};

/// QML 上下文属性 "Lib"：真实本地扫描，零示例数据。
/// 库为空时 QML 显示空态；分组与统计全部由扫描结果现算。
class Library : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList songs READ songs NOTIFY changed)
    Q_PROPERTY(QVariantList sections READ sections NOTIFY changed)
    Q_PROPERTY(QVariantMap stats READ stats NOTIFY changed)
    Q_PROPERTY(int total READ total NOTIFY changed)
public:
    explicit Library(QObject *parent = nullptr);

    QVariantList songs() const { return m_songs; }
    QVariantList sections() const { return m_sections; }
    QVariantMap stats() const { return m_stats; }
    int total() const { return m_tracks.size(); }

    Q_INVOKABLE void rescan();
    Q_INVOKABLE QVariantList groups(const QString &kind) const;
    Q_INVOKABLE QVariantMap find(const QString &id) const;
    /// 播放队列 = 扁平曲目顺序，由 Player 侧直接使用。
    Q_INVOKABLE QStringList queue() const;

    QVariantMap toMap(const Track &t) const;
    const QVector<Track> &tracks() const { return m_tracks; }

signals:
    void changed();

private:
    void rebuild();
    QVector<Track> m_tracks;
    QVariantList m_songs, m_sections;
    QVariantMap m_stats;
};
