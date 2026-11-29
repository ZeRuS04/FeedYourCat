#include "vibrator.h"
#include <QDebug>

#if defined(Q_OS_ANDROID)
#include <QCoreApplication>
#include <QJniEnvironment>
#endif

Vibrator::Vibrator(QObject *parent) : QObject(parent), m_enabled(true)
{
#if defined(Q_OS_ANDROID)
    QJniObject activity = QJniObject::callStaticObjectMethod(
        "org/qtproject/qt/android/QtNative", "activity", "()Landroid/app/Activity;");
    if (!activity.isValid())
        return;
    QJniObject appCtx = activity.callObjectMethod("getApplicationContext", "()Landroid/content/Context;");
    QJniObject serviceName = QJniObject::fromString("vibrator");
    m_vibratorService = appCtx.callObjectMethod("getSystemService",
                                                "(Ljava/lang/String;)Ljava/lang/Object;",
                                                serviceName.object<jstring>());
    // hasVibrator() is a binder call; ask once instead of on every tap
    m_hasVibrator = m_vibratorService.isValid()
                    && m_vibratorService.callMethod<jboolean>("hasVibrator", "()Z");
#endif
}

void Vibrator::setEnabled(bool value)
{
    m_enabled = value;
}

#if defined(Q_OS_ANDROID)

void Vibrator::vibrate(int milliseconds)
{
    if (!m_enabled)
        return;
    if (!m_hasVibrator)
        return;

    if (QNativeInterface::QAndroidApplication::sdkVersion() >= 26) {
        // -1 == VibrationEffect.DEFAULT_AMPLITUDE
        QJniObject effect = QJniObject::callStaticObjectMethod(
            "android/os/VibrationEffect", "createOneShot", "(JI)Landroid/os/VibrationEffect;",
            jlong(milliseconds), jint(-1));
        if (effect.isValid())
            m_vibratorService.callMethod<void>("vibrate", "(Landroid/os/VibrationEffect;)V", effect.object());
    } else {
        // Deprecated since API 26, only used on older devices
        m_vibratorService.callMethod<void>("vibrate", "(J)V", jlong(milliseconds));
    }

    QJniEnvironment env;
    if (env.checkAndClearExceptions())
        qDebug() << "Vibration failed";
}

#elif !defined(Q_OS_IOS)

void Vibrator::vibrate(int milliseconds)
{
    Q_UNUSED(milliseconds);
}

#endif
