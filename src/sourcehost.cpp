#include "sourcehost.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QEventLoop>
#include <QTimer>
#include <QUrl>
#include <QCryptographicHash>
#include <cstdlib>
#include <cstring>

namespace {
SourceHost *g_instance = nullptr;

char *httpTrampoline(const char *url, const char *optionsJson) {
    if (!g_instance) {
        const char *s = "{\"error\":\"http bridge not ready\"}";
        char *p = static_cast<char *>(std::malloc(std::strlen(s) + 1));
        std::strcpy(p, s);
        return p;
    }
    return g_instance->httpSync(url, optionsJson);
}

char *dupJson(const QByteArray &ba) {
    char *p = static_cast<char *>(std::malloc(ba.size() + 1));
    std::memcpy(p, ba.constData(), ba.size());
    p[ba.size()] = 0;
    return p;
}
} // namespace

SourceHost::SourceHost(QObject *parent) : QObject(parent) {
    g_instance = this;
    m_host = hs_create();
    hs_set_http(m_host, &httpTrampoline);
    refresh();
}

SourceHost::~SourceHost() {
    if (m_host) hs_destroy(m_host);
    if (g_instance == this) g_instance = nullptr;
}

void SourceHost::setError(const QString &s) { m_error = s; emit changed(); }

char *SourceHost::httpSync(const char *url, const char *optionsJson) {
    const QJsonDocument opt = QJsonDocument::fromJson(QByteArray(optionsJson ? optionsJson : "{}"));
    const QJsonObject o = opt.object();
    QUrl u(QString::fromUtf8(url ? url : ""));
    // 强制 TLS（本地自检回环可放行），10 s 超时、4 MB 响应上限。
    if (!u.isValid() || (u.scheme() != QStringLiteral("https") && !u.host().contains(QStringLiteral("127.0.0.1"))))
        return dupJson(QByteArray("{\"error\":\"only https is allowed\"}"));

    QNetworkRequest req(u);
    const QJsonObject headers = o.value(QStringLiteral("headers")).toObject();
    for (auto it = headers.constBegin(); it != headers.constEnd(); ++it)
        req.setRawHeader(it.key().toUtf8(), it.value().toString().toUtf8());

    const QString method = o.value(QStringLiteral("method")).toString(QStringLiteral("GET")).toUpper();
    const QByteArray body = o.value(QStringLiteral("body")).toString().toUtf8();
    QEventLoop loop;
    QTimer timeout;
    timeout.setSingleShot(true);
    QNetworkReply *reply = nullptr;
    if (method == QStringLiteral("POST"))
        reply = m_nam.post(req, body);
    else if (method == QStringLiteral("PUT"))
        reply = m_nam.put(req, body);
    else if (method == QStringLiteral("DELETE"))
        reply = m_nam.deleteResource(req);
    else
        reply = m_nam.get(req);

    QObject::connect(reply, &QNetworkReply::finished, &loop, &QEventLoop::quit);
    QObject::connect(&timeout, &QTimer::timeout, reply, &QNetworkReply::abort);
    QObject::connect(&timeout, &QTimer::timeout, &loop, &QEventLoop::quit);
    timeout.start(10000);
    loop.exec();
    timeout.stop();

    if (reply->error() != QNetworkReply::NoError) {
        const QJsonObject e{{QStringLiteral("error"), reply->errorString()}};
        reply->deleteLater();
        return dupJson(QJsonDocument(e).toJson(QJsonDocument::Compact));
    }
    QByteArray data = reply->readAll();
    if (data.size() > 4 * 1024 * 1024) data.truncate(4 * 1024 * 1024);
    const int code = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    reply->deleteLater();
    const QJsonObject r{
        {QStringLiteral("statusCode"), code},
        {QStringLiteral("body"), QString::fromUtf8(data)}
    };
    return dupJson(QJsonDocument(r).toJson(QJsonDocument::Compact));
}

QVariantMap SourceHost::call(const QString &id, const QString &method, const QVariantMap &args) {
    if (!m_host) return {{QStringLiteral("error"), QStringLiteral("host unavailable")}};
    const QByteArray a = QJsonDocument(QJsonObject::fromVariantMap(args)).toJson(QJsonDocument::Compact);
    char out[1 << 20] = {0};
    hs_call(m_host, id.toUtf8().constData(), method.toUtf8().constData(), a.constData(), out, sizeof(out));
    const QJsonDocument d = QJsonDocument::fromJson(QByteArray(out));
    return d.object().toVariantMap();
}

void SourceHost::refresh() {
    m_descriptors.clear();
    // descriptor 由 hs_load 返回后缓存在 C 宿主内；这里用一次空调用取列表是不可靠的，
    // 因此由 install() 成功时把 descriptor 追加到本列表，remove() 时按 id 删除。
    emit changed();
}

bool SourceHost::install(int kind, const QString &script) {
    if (!m_host || script.trimmed().isEmpty()) { setError(QStringLiteral("脚本内容为空")); return false; }
    m_busy = true; emit changed();
    const QString id = QStringLiteral("src_") +
        QString::fromLatin1(QCryptographicHash::hash(script.toUtf8(), QCryptographicHash::Sha256)
                            .toHex().left(12));
    char out[1 << 16] = {0};
    const int rc = hs_load(m_host, kind == 1 ? HS_KIND_LXMUSIC : HS_KIND_MUSICFREE,
                           script.toUtf8().constData(), id.toUtf8().constData(), out, sizeof(out));
    const QJsonObject d = QJsonDocument::fromJson(QByteArray(out)).object();
    m_busy = false;
    if (rc != 0 || d.contains(QStringLiteral("error"))) {
        setError(d.value(QStringLiteral("error")).toString(QStringLiteral("音源加载失败")));
        return false;
    }
    m_error.clear();
    m_descriptors.append(d.toVariantMap());
    emit changed();
    return true;
}

void SourceHost::remove(const QString &id) {
    if (m_host) hs_unload(m_host, id.toUtf8().constData());
    for (int i = m_descriptors.size() - 1; i >= 0; --i)
        if (m_descriptors.at(i).toMap().value(QStringLiteral("id")).toString() == id)
            m_descriptors.removeAt(i);
    emit changed();
}

QVariantList SourceHost::search(const QString &keyword) {
    QVariantList out;
    const QStringList qualityKeys = {QStringLiteral("low"), QStringLiteral("standard"),
                                    QStringLiteral("high"), QStringLiteral("super"), QStringLiteral("super")};
    for (const QVariant &v : m_descriptors) {
        const QVariantMap d = v.toMap();
        const QStringList caps = d.value(QStringLiteral("capabilities")).toStringList();
        if (!caps.contains(QStringLiteral("search"))) continue;
        QVariantMap args;
        args[QStringLiteral("keyword")] = keyword;
        args[QStringLiteral("page")] = 1;
        args[QStringLiteral("type")] = QStringLiteral("music");
        const QVariantMap r = call(d.value(QStringLiteral("id")).toString(), QStringLiteral("search"), args);
        if (r.contains(QStringLiteral("error"))) { setError(r.value(QStringLiteral("error")).toString()); continue; }
        const QVariantList data = r.value(QStringLiteral("data")).toList();
        for (const QVariant &item : data) {
            QVariantMap t = item.toMap();
            t[QStringLiteral("sourceId")] = d.value(QStringLiteral("id"));
            out.append(t);
        }
    }
    if (out.isEmpty()) setError(QStringLiteral("没有结果（或没有带 search 能力的音源）"));
    return out;
}

QVariantMap SourceHost::resolve(const QVariantMap &musicItem) {
    const QStringList lx = {QStringLiteral("128k"), QStringLiteral("192k"),
                            QStringLiteral("320k"), QStringLiteral("flac"), QStringLiteral("flac24bit")};
    const QStringList mf = {QStringLiteral("low"), QStringLiteral("standard"),
                            QStringLiteral("high"), QStringLiteral("super"), QStringLiteral("super")};
    for (const QVariant &v : m_descriptors) {
        const QVariantMap d = v.toMap();
        const QStringList caps = d.value(QStringLiteral("capabilities")).toStringList();
        if (!(caps.contains(QStringLiteral("getMediaSource")) || caps.contains(QStringLiteral("musicUrl"))))
            continue;
        QVariantMap args;
        args[QStringLiteral("musicItem")] = musicItem;
        args[QStringLiteral("source")] = musicItem.value(QStringLiteral("source"), QStringLiteral("kw"));
        args[QStringLiteral("quality")] = lx.value(m_quality);
        args[QStringLiteral("qualityKey")] = mf.value(m_quality);
        const QVariantMap r = call(d.value(QStringLiteral("id")).toString(), QStringLiteral("resolve"), args);
        if (!r.contains(QStringLiteral("error"))) return r;
    }
    setError(QStringLiteral("没有可用的取链音源"));
    return {{QStringLiteral("error"), QStringLiteral("没有可用的取链音源")}};
}

QVariantMap SourceHost::lyric(const QVariantMap &musicItem) {
    for (const QVariant &v : m_descriptors) {
        const QVariantMap d = v.toMap();
        const QStringList caps = d.value(QStringLiteral("capabilities")).toStringList();
        if (!caps.contains(QStringLiteral("getLyric")) && !caps.contains(QStringLiteral("lyric"))) continue;
        const QVariantMap r = call(d.value(QStringLiteral("id")).toString(),
                                   QStringLiteral("lyric"), {{QStringLiteral("musicItem"), musicItem}});
        if (!r.contains(QStringLiteral("error"))) return r;
    }
    return {};
}

void SourceHost::setQuality(int q) { m_quality = qBound(0, q, 4); emit changed(); }
