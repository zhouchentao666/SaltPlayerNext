#pragma once
#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QString>
#include <QNetworkAccessManager>

extern "C" {
#include "halite_script.h"
}

/// QML 上下文属性 "Sources"：QuickJS 音源宿主 + QNetworkAccessManager 代理。
/// 兼容 MusicFree 插件与 LX Music 音源；应用不内置任何可播放音源。
class SourceHost : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList descriptors READ descriptors NOTIFY changed)
    Q_PROPERTY(QString lastError READ lastError NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(int quality READ quality NOTIFY changed)
public:
    explicit SourceHost(QObject *parent = nullptr);
    ~SourceHost() override;

    QVariantList descriptors() const { return m_descriptors; }
    QString lastError() const { return m_error; }
    bool busy() const { return m_busy; }
    int quality() const { return m_quality; }

    Q_INVOKABLE bool install(int kind, const QString &script);
    Q_INVOKABLE void remove(const QString &id);
    Q_INVOKABLE QVariantList search(const QString &keyword);
    Q_INVOKABLE QVariantMap resolve(const QVariantMap &musicItem);
    Q_INVOKABLE QVariantMap lyric(const QVariantMap &musicItem);
    Q_INVOKABLE void setQuality(int q);

    /// hs_set_http 的回调入口；返回 malloc 的 JSON 字符串，由 C 宿主 free。
    char *httpSync(const char *url, const char *optionsJson);

signals:
    void changed();

private:
    QVariantMap call(const QString &id, const QString &method, const QVariantMap &args);
    void refresh();
    void setError(const QString &s);

    HS_Host *m_host = nullptr;
    QNetworkAccessManager m_nam;
    QVariantList m_descriptors;
    QString m_error;
    bool m_busy = false;
    int m_quality = 2; // 0 流畅 1 标准 2 高品 3 无损 4 Hi-Res
};
