#include "player.h"
#include "library.h"
#include <cstdlib>
#include <QtGlobal>

Player::Player(Library *lib, QObject *parent) : QObject(parent), m_lib(lib) {
    connect(lib, &Library::changed, this, [this] { m_queue = m_lib->queue(); });
    m_queue = m_lib->queue();
}

QString Player::loopLabel() const {
    switch (m_loop) {
    case 1: return QStringLiteral("顺序播放");
    case 2: return QStringLiteral("随机播放");
    default: return QStringLiteral("列表循环");
    }
}

void Player::play(const QString &id) {
    const int i = m_queue.indexOf(id);
    if (i < 0) return;
    playIndex(i);
}

void Player::playIndex(int i) {
    if (m_queue.isEmpty()) return;
    m_index = ((i % m_queue.size()) + m_queue.size()) % m_queue.size();
    m_currentId = m_queue.at(m_index);
    const QVariantMap t = m_lib->find(m_currentId);
    m_title = t.value(QStringLiteral("title")).toString();
    m_artist = t.value(QStringLiteral("artist")).toString();
    m_durationMs = t.value(QStringLiteral("durationMs")).toInt();
    m_positionMs = 0;
    m_playing = true;
    emit changed();
    emit requestPlay(m_currentId, m_queue, m_index);
    emit requestLoop(QString::number(m_loop));
}

void Player::toggle() {
    if (m_currentId.isEmpty()) { if (!m_queue.isEmpty()) playIndex(0); return; }
    m_playing = !m_playing;
    emit changed();
    if (m_playing) emit requestResume(); else emit requestPause();
}

void Player::next() {
    if (m_queue.isEmpty()) return;
    playIndex(m_loop == 2 ? (m_index + 1 + std::rand() % qMax(1, int(m_queue.size() - 1))) % m_queue.size()
                          : m_index + 1);
}

void Player::previous() { if (!m_queue.isEmpty()) playIndex(m_index - 1); }

void Player::seek(int ms) { m_positionMs = ms; emit changed(); emit requestSeek(ms); }

void Player::cycleLoop() { m_loop = (m_loop + 1) % 3; emit changed(); }

void Player::shuffle() { m_loop = 2; emit changed(); }

void Player::setVolume(double v) {
    m_volume = qBound(0.0, v, 1.0);
    emit changed();
    emit requestVolume(m_volume);
}

void Player::pushPosition(int ms) { m_positionMs = ms; emit changed(); }
void Player::setMeta(int, int durationMs) { m_durationMs = durationMs; emit changed(); }
void Player::setPlaying(bool v) { m_playing = v; emit changed(); }
