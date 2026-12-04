#ifndef SFXPOOL_H
#define SFXPOOL_H

#include <QObject>

#if defined(Q_OS_ANDROID)
#include <QJniObject>
#endif

// Short sound effects through Android's SoundPool.
//
// On Android QSoundEffect::play() can block the UI thread for ~80 ms (it
// restarts the audio stream), which shows as a dropped frame on every impact
// sound. SoundPool is made for short, frequent game sounds: play() only hands
// the sample to the mixer. On other platforms `available` is false and the QML
// side keeps using SoundEffect.
class SfxPool : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool available READ available CONSTANT)
public:
    explicit SfxPool(QObject *parent = nullptr);
    ~SfxPool() override;

    bool available() const;

    // Loads a sound (qrc:/ or :/ path) and returns its id, or -1.
    Q_INVOKABLE int load(const QString &source);
    // volume: 0..1
    Q_INVOKABLE void play(int id, qreal volume);

private:
#if defined(Q_OS_ANDROID)
    QJniObject m_pool;
#endif
};

#endif // SFXPOOL_H
