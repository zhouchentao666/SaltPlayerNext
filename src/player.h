#pragma once
#include <QObject>
#include <QString>
#include <QStringList>

class Library;

/// QML 上下文属性 "Player"：播放状态机。
/// 解码/输出由平台后端实现，这里不持有 PCM、不模拟进度（拒绝假数据）；
/// 后端通过 pushPosition()/setMeta()/setPlaying() 把真实状态推上来。
class Player : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString title READ title NOTIFY changed)
    Q_PROPERTY(QString artist READ artist NOTIFY changed)
    Q_PROPERTY(int positionMs READ positionMs NOTIFY changed)
    Q_PROPERTY(int durationMs READ durationMs NOTIFY changed)
    Q_PROPERTY(bool playing READ playing NOTIFY changed)
    Q_PROPERTY(QString loopLabel READ loopLabel NOTIFY changed)
    Q_PROPERTY(double volume READ volume NOTIFY changed)
public:
    explicit Player(Library *lib, QObject *parent = nullptr);

    QString title() const { return m_title; }
    QString artist() const { return m_artist; }
    int positionMs() const { return m_positionMs; }
    int durationMs() const { return m_durationMs; }
    bool playing() const { return m_playing; }
    QString loopLabel() const;
    double volume() const { return m_volume; }

    Q_INVOKABLE void play(const QString &id);
    Q_INVOKABLE void toggle();
    Q_INVOKABLE void next();
    Q_INVOKABLE void previous();
    Q_INVOKABLE void seek(int ms);
    Q_INVOKABLE void cycleLoop();
    Q_INVOKABLE void shuffle();
    Q_INVOKABLE void setVolume(double v);

    // 平台解码后端接入点（见 native/PLATFORMS.md）
    void pushPosition(int ms);
    void setMeta(int id, int durationMs);
    void setPlaying(bool v);

signals:
    void changed();
    void requestPlay(const QString &id, const QStringList &queue, int index);
    void requestPause();
    void requestResume();
    void requestSeek(int ms);
    void requestVolume(double v);
    void requestLoop(const QString &mode);

private:
    void playIndex(int i);
    Library *m_lib;
    QString m_title = QStringLiteral("未在播放");
    QString m_artist = QStringLiteral("SaltPlayerNext");
    QString m_currentId;
    QStringList m_queue;
    int m_index = -1;
    int m_positionMs = 0, m_durationMs = 0;
    bool m_playing = false;
    double m_volume = 1.0;
    int m_loop = 0; // 0 列表循环 / 1 顺序播放 / 2 随机
};
