#include "gameservices.h"

#include <QDebug>
#include <QLoggingCategory>

#if defined(Q_OS_ANDROID)
#include <QGuiApplication>
#include <QJniEnvironment>
#include <QJniObject>
#include <QPointer>
#endif

Q_LOGGING_CATEGORY(lcGameServices, "feedyourcat.gameservices")

void GameServices::setAvailable(bool value)
{
    if (m_available == value)
        return;
    m_available = value;
    emit availableChanged();
}

void GameServices::setSignedIn(bool value, const QString &playerName, const QString &playerId)
{
    if (m_signedIn == value && m_playerName == playerName && m_playerId == playerId)
        return;
    m_signedIn = value;
    m_playerName = playerName;
    m_playerId = playerId;
    emit signedInChanged();
}

#if defined(Q_OS_ANDROID)

namespace {
constexpr char javaClass[] = "com/sinel/feedyourcat/GameServices";
QPointer<GameServices> instance;

QJniObject context()
{
    return QNativeInterface::QAndroidApplication::context();
}
} // namespace

// Java calls these on the Android UI thread
struct GameServicesCallbacks
{
    static void onAvailable(JNIEnv *, jclass, jboolean available)
    {
        QMetaObject::invokeMethod(instance, [available] {
            if (instance)
                instance->setAvailable(available);
        }, Qt::QueuedConnection);
    }
    static void onSignInResult(JNIEnv *, jclass, jboolean signedIn, jstring name, jstring id)
    {
        const QString playerName = QJniObject(name).toString();
        const QString playerId = QJniObject(id).toString();
        QMetaObject::invokeMethod(instance, [signedIn, playerName, playerId] {
            if (instance)
                instance->setSignedIn(signedIn, playerName, playerId);
        }, Qt::QueuedConnection);
    }
};

GameServices::GameServices(QObject *parent) : QObject(parent)
{
    instance = this;
    QJniEnvironment env;
    const JNINativeMethod methods[] = {
        {"onAvailable", "(Z)V", reinterpret_cast<void *>(&GameServicesCallbacks::onAvailable)},
        {"onSignInResult", "(ZLjava/lang/String;Ljava/lang/String;)V",
         reinterpret_cast<void *>(&GameServicesCallbacks::onSignInResult)},
    };
    if (!env.registerNativeMethods(javaClass, methods, 2)) {
        qCWarning(lcGameServices) << "cannot register the native methods";
        return;
    }
    QJniObject::callStaticMethod<void>(javaClass, "init", "(Landroid/content/Context;)V",
                                       context().object());
    // the player may have changed the account in Play Games meanwhile
    connect(qApp, &QGuiApplication::applicationStateChanged, this, [this](Qt::ApplicationState state) {
        if (state == Qt::ApplicationActive)
            refresh();
    });
}

void GameServices::refresh()
{
    QJniObject::callStaticMethod<void>(javaClass, "refresh", "(Landroid/content/Context;)V",
                                       context().object());
}


GameServices::~GameServices() = default;

void GameServices::signIn()
{
    QJniObject::callStaticMethod<void>(javaClass, "signIn", "(Landroid/content/Context;)V",
                                       context().object());
}

void GameServices::submitScore(const QString &leaderboard, qint64 score)
{
    if (!m_signedIn)
        return;
    QJniObject::callStaticMethod<void>(javaClass, "submitScore",
                                       "(Landroid/content/Context;Ljava/lang/String;J)V",
                                       context().object(),
                                       QJniObject::fromString(leaderboard).object<jstring>(),
                                       jlong(score));
}

void GameServices::unlock(const QString &achievement)
{
    if (!m_signedIn)
        return;
    QJniObject::callStaticMethod<void>(javaClass, "unlock",
                                       "(Landroid/content/Context;Ljava/lang/String;)V",
                                       context().object(),
                                       QJniObject::fromString(achievement).object<jstring>());
}

void GameServices::setProgress(const QString &achievement, int current, int total)
{
    if (!m_signedIn)
        return;
    QJniObject::callStaticMethod<void>(javaClass, "setProgress",
                                       "(Landroid/content/Context;Ljava/lang/String;II)V",
                                       context().object(),
                                       QJniObject::fromString(achievement).object<jstring>(),
                                       jint(current), jint(total));
}

void GameServices::showLeaderboard(const QString &leaderboard)
{
    QJniObject::callStaticMethod<void>(javaClass, "showLeaderboard",
                                       "(Landroid/content/Context;Ljava/lang/String;)V",
                                       context().object(),
                                       QJniObject::fromString(leaderboard).object<jstring>());
}

void GameServices::showAchievements()
{
    QJniObject::callStaticMethod<void>(javaClass, "showAchievements",
                                       "(Landroid/content/Context;)V", context().object());
}

#else

// No game service on this platform yet: calls only go to the debug log, so
// the logic can be checked on the desktop
// (QT_LOGGING_RULES="feedyourcat.gameservices.debug=true").

GameServices::GameServices(QObject *parent) : QObject(parent) {}
GameServices::~GameServices() = default;

void GameServices::signIn() { qCDebug(lcGameServices) << "signIn"; }

void GameServices::submitScore(const QString &leaderboard, qint64 score)
{
    qCDebug(lcGameServices) << "submitScore" << leaderboard << score;
}

void GameServices::unlock(const QString &achievement)
{
    qCDebug(lcGameServices) << "unlock" << achievement;
}

void GameServices::setProgress(const QString &achievement, int current, int total)
{
    qCDebug(lcGameServices) << "setProgress" << achievement << current << "/" << total;
}

void GameServices::showLeaderboard(const QString &leaderboard)
{
    qCDebug(lcGameServices) << "showLeaderboard" << leaderboard;
}

void GameServices::showAchievements() { qCDebug(lcGameServices) << "showAchievements"; }

void GameServices::refresh() {}

#endif
