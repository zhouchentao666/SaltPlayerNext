#include "library.h"
#include <QDir>
#include <QDirIterator>
#include <QFileInfo>
#include <QStandardPaths>
#include <QJsonDocument>
#include <algorithm>
#include <QMap>

namespace {

QString folderOf(const QString &path) {
    QString p = path;
    p.replace(QLatin1Char('\\'), QLatin1Char('/'));
    const int cut = p.lastIndexOf(QLatin1Char('/'));
    if (cut <= 0) return QStringLiteral("未知文件夹");
    return p.left(cut).section(QLatin1Char('/'), -1);
}

QString sectionOf(const QString &title) {
    if (title.isEmpty()) return QStringLiteral("#");
    const QChar c = title.at(0);
    if (c.unicode() < 128) {
        if (c.isLetter()) return QString(c.toUpper());
        if (c.isDigit()) return QStringLiteral("#");
    }
    // 中文按本地化排序键分组需要 ICU/平台排序服务；这里统一归 '#',
    // 与 PLATFORMS.md 里"原生侧可替换为拼音首字母"的约定一致。
    return QStringLiteral("#");
}

QString titleOf(const QString &base, QString *artistOut) {
    QString t = base.trimmed();
    const int sep = t.indexOf(QStringLiteral(" - "));
    if (sep > 0) {
        *artistOut = t.left(sep).trimmed();
        t = t.mid(sep + 3).trimmed();
    }
    return t.isEmpty() ? base : t;
}

} // namespace

Library::Library(QObject *parent) : QObject(parent) { rescan(); }

QVariantMap Library::toMap(const Track &t) const {
    QVariantMap m;
    m[QStringLiteral("id")] = t.id;
    m[QStringLiteral("title")] = t.title;
    m[QStringLiteral("artist")] = t.artist;
    m[QStringLiteral("album")] = t.album;
    m[QStringLiteral("path")] = t.path;
    m[QStringLiteral("folder")] = folderOf(t.path);
    m[QStringLiteral("durationMs")] = t.durationMs;
    m[QStringLiteral("sectionKey")] = t.sectionKey;
    m[QStringLiteral("hq")] = t.hq;
    m[QStringLiteral("coverKey")] = t.coverKey;
    m[QStringLiteral("sourceId")] = t.sourceId;
    m[QStringLiteral("extra")] = t.extra;
    return m;
}

void Library::rescan() {
    m_tracks.clear();
    const QStringList exts = {
        QStringLiteral("*.mp3"),  QStringLiteral("*.flac"), QStringLiteral("*.wav"),
        QStringLiteral("*.m4a"),  QStringLiteral("*.aac"),  QStringLiteral("*.ogg"),
        QStringLiteral("*.opus"), QStringLiteral("*.ape"),  QStringLiteral("*.dsf"),
        QStringLiteral("*.dff")
    };
    const QStringList roots = QStandardPaths::standardLocations(QStandardPaths::MusicLocation);
    constexpr int kMaxFiles = 20000; // 防止误扫整个盘
    for (const QString &root : roots) {
        if (!QFileInfo::exists(root)) continue;
        QDirIterator it(root, exts, QDir::Files, QDirIterator::Subdirectories);
        while (it.hasNext() && m_tracks.size() < kMaxFiles) {
            const QString path = it.next();
            const QFileInfo fi(path);
            Track t;
            t.path = path;
            t.id = path;
            QString fromName;
            t.title = titleOf(fi.completeBaseName(), &fromName);
            t.artist = fromName.isEmpty() ? QStringLiteral("未知艺术家") : fromName;
            t.album = fi.absoluteDir().dirName();
            t.sectionKey = sectionOf(t.title);
            const QString suffix = fi.suffix().toLower();
            t.hq = (suffix == QLatin1String("flac") || suffix == QLatin1String("wav") ||
                    suffix == QLatin1String("ape")  || suffix == QLatin1String("dsf") ||
                    suffix == QLatin1String("dff"));
            // durationMs 需要平台解码后端读取元数据后经 Player::setMeta() 回填，
            // 这里不编造时长；QML 侧 0 时显示 "--:--"。
            t.coverKey = path;
            m_tracks.append(t);
        }
    }
    std::stable_sort(m_tracks.begin(), m_tracks.end(), [](const Track &a, const Track &b) {
        return QString::localeAwareCompare(a.title, b.title) < 0;
    });
    rebuild();
}

void Library::rebuild() {
    m_songs.clear();
    m_sections.clear();
    QMap<QString, QVariantList> byKey;
    for (const Track &t : m_tracks) {
        const QVariantMap m = toMap(t);
        m_songs.append(m);
        byKey[t.sectionKey].append(m);
    }
    QStringList keys = byKey.keys();
    std::sort(keys.begin(), keys.end(), [](const QString &a, const QString &b) {
        if (a == QLatin1String("#")) return false;
        if (b == QLatin1String("#")) return true;
        return a < b;
    });
    for (const QString &k : keys) {
        QVariantMap sec;
        sec[QStringLiteral("key")] = k;
        sec[QStringLiteral("tracks")] = byKey.value(k);
        m_sections.append(sec);
    }
    m_stats[QStringLiteral("songs")] = m_tracks.size();
    m_stats[QStringLiteral("albums")] = groups(QStringLiteral("album")).size();
    m_stats[QStringLiteral("artists")] = groups(QStringLiteral("artist")).size();
    m_stats[QStringLiteral("folders")] = groups(QStringLiteral("folder")).size();
    emit changed();
}

QVariantList Library::groups(const QString &kind) const {
    QMap<QString, QVariantList> map;
    for (const Track &t : m_tracks) {
        QString key;
        if (kind == QLatin1String("artist")) key = t.artist;
        else if (kind == QLatin1String("folder")) key = folderOf(t.path);
        else key = t.album;
        if (key.trimmed().isEmpty()) key = QStringLiteral("未知");
        map[key].append(toMap(t));
    }
    QVariantList out;
    for (auto it = map.constBegin(); it != map.constEnd(); ++it) {
        QVariantMap g;
        g[QStringLiteral("name")] = it.key();
        g[QStringLiteral("count")] = it.value().size();
        g[QStringLiteral("tracks")] = it.value();
        g[QStringLiteral("first")] = it.value().isEmpty() ? QVariantMap() : it.value().first().toMap();
        out.append(g);
    }
    return out;
}

QVariantMap Library::find(const QString &id) const {
    for (const Track &t : m_tracks)
        if (t.id == id) return toMap(t);
    return {};
}

QStringList Library::queue() const {
    QStringList q;
    q.reserve(m_tracks.size());
    for (const Track &t : m_tracks) q << t.id;
    return q;
}
