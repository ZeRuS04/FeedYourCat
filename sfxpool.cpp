#include "sfxpool.h"

#if defined(Q_OS_ANDROID)

#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJniEnvironment>
#include <QStandardPaths>

namespace {
// android.media.AudioAttributes constants
constexpr jint USAGE_GAME = 14;
constexpr jint CONTENT_TYPE_SONIFICATION = 4;
// sounds that may play at the same time
constexpr jint MAX_STREAMS = 8;
} // namespace

SfxPool::SfxPool(QObject *parent) : QObject(parent)
{
    QJniObject attributesBuilder("android/media/AudioAttributes$Builder");
    attributesBuilder.callObjectMethod("setUsage", "(I)Landroid/media/AudioAttributes$Builder;", USAGE_GAME);
    attributesBuilder.callObjectMethod("setContentType", "(I)Landroid/media/AudioAttributes$Builder;",
                                       CONTENT_TYPE_SONIFICATION);
    QJniObject attributes = attributesBuilder.callObjectMethod("build", "()Landroid/media/AudioAttributes;");

    QJniObject poolBuilder("android/media/SoundPool$Builder");
    poolBuilder.callObjectMethod("setMaxStreams", "(I)Landroid/media/SoundPool$Builder;", MAX_STREAMS);
    poolBuilder.callObjectMethod("setAudioAttributes",
                                 "(Landroid/media/AudioAttributes;)Landroid/media/SoundPool$Builder;",
                                 attributes.object());
    m_pool = poolBuilder.callObjectMethod("build", "()Landroid/media/SoundPool;");

    QJniEnvironment env;
    if (env.checkAndClearExceptions() || !m_pool.isValid()) {
        qWarning() << "SoundPool is not available, falling back to SoundEffect";
        m_pool = QJniObject();
    }
}

SfxPool::~SfxPool()
{
    if (m_pool.isValid())
        m_pool.callMethod<void>("release", "()V");
}

bool SfxPool::available() const
{
    return m_pool.isValid();
}

int SfxPool::load(const QString &source)
{
    if (!m_pool.isValid())
        return -1;

    // SoundPool reads files only: copy the resource to the cache once
    QString resource = source;
    if (resource.startsWith(QLatin1String("qrc:")))
        resource = resource.mid(3);
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::CacheLocation) + QLatin1String("/sfx");
    QDir().mkpath(dir);
    const QString path = dir + QLatin1Char('/') + QFileInfo(resource).fileName();
    QFile cached(path);
    if (cached.size() != QFileInfo(resource).size()) {
        QFile::remove(path);
        if (!QFile::copy(resource, path)) {
            qWarning() << "Cannot copy sound" << source;
            return -1;
        }
    }

    // loads asynchronously; play() before it is ready is silently skipped
    const jint id = m_pool.callMethod<jint>("load", "(Ljava/lang/String;I)I",
                                            QJniObject::fromString(path).object<jstring>(), jint(1));
    QJniEnvironment env;
    if (env.checkAndClearExceptions())
        return -1;
    return id;
}

void SfxPool::play(int id, qreal volume)
{
    if (!m_pool.isValid() || id <= 0 || volume <= 0)
        return;
    const jfloat v = jfloat(qBound(0.0, volume, 1.0));
    m_pool.callMethod<jint>("play", "(IFFIIF)I", jint(id), v, v, jint(1), jint(0), jfloat(1));
    QJniEnvironment env;
    env.checkAndClearExceptions();
}

#else

SfxPool::SfxPool(QObject *parent) : QObject(parent) {}
SfxPool::~SfxPool() = default;

bool SfxPool::available() const
{
    return false;
}

int SfxPool::load(const QString &)
{
    return -1;
}

void SfxPool::play(int, qreal) {}

#endif
