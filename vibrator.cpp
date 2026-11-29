#include "vibrator.h"
#include <QDebug>

#if defined(Q_OS_ANDROID)
#include <QCoreApplication>
#include <QJniEnvironment>
#include <vector>
#endif

void Vibrator::setEnabled(bool value)
{
    m_enabled = value;
}

#if defined(Q_OS_ANDROID)

namespace {
// android.os.VibrationEffect constants
constexpr jint EFFECT_CLICK = 0;
constexpr jint EFFECT_DOUBLE_CLICK = 1;
constexpr jint EFFECT_TICK = 2;
constexpr jint EFFECT_HEAVY_CLICK = 5;

QJniObject waveform(const std::vector<jlong> &timings)
{
    QJniEnvironment env;
    jlongArray array = env->NewLongArray(jsize(timings.size()));
    env->SetLongArrayRegion(array, 0, jsize(timings.size()), timings.data());
    // timings alternate off/on, starting with off; -1 = do not repeat
    QJniObject effect = QJniObject::callStaticObjectMethod(
        "android/os/VibrationEffect", "createWaveform", "([JI)Landroid/os/VibrationEffect;",
        array, jint(-1));
    env->DeleteLocalRef(array);
    return effect;
}

QJniObject predefined(jint effectId)
{
    return QJniObject::callStaticObjectMethod(
        "android/os/VibrationEffect", "createPredefined", "(I)Landroid/os/VibrationEffect;",
        effectId);
}

QJniObject oneShot(jlong milliseconds)
{
    // -1 == VibrationEffect.DEFAULT_AMPLITUDE
    return QJniObject::callStaticObjectMethod(
        "android/os/VibrationEffect", "createOneShot", "(JI)Landroid/os/VibrationEffect;",
        milliseconds, jint(-1));
}
} // namespace

Vibrator::Vibrator(QObject *parent) : QObject(parent)
{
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
}

Vibrator::~Vibrator() = default;

void Vibrator::haptic(Feedback feedback)
{
    if (!m_enabled || !m_hasVibrator)
        return;

    // Predefined effects (API 29+) are the short, crisp "clicks" the system
    // itself uses; older devices get short one-shot pulses instead.
    const bool hasPredefined = QNativeInterface::QAndroidApplication::sdkVersion() >= 29;
    QJniObject effect;
    switch (feedback) {
    case Tap:
        effect = hasPredefined ? predefined(EFFECT_TICK) : oneShot(15);
        break;
    case Feed:
        effect = hasPredefined ? predefined(EFFECT_CLICK) : oneShot(30);
        break;
    case Tiger:
        effect = hasPredefined ? predefined(EFFECT_HEAVY_CLICK) : oneShot(60);
        break;
    case Penalty:
        effect = hasPredefined ? predefined(EFFECT_DOUBLE_CLICK) : waveform({0, 50, 70, 50});
        break;
    case GameOver:
        effect = waveform({0, 70, 60, 70, 60, 220});
        break;
    }
    if (effect.isValid())
        m_vibratorService.callMethod<void>("vibrate", "(Landroid/os/VibrationEffect;)V", effect.object());

    QJniEnvironment env;
    if (env.checkAndClearExceptions())
        qDebug() << "Vibration failed";
}

#elif !defined(Q_OS_IOS)

Vibrator::Vibrator(QObject *parent) : QObject(parent) {}
Vibrator::~Vibrator() = default;

void Vibrator::haptic(Feedback feedback)
{
    Q_UNUSED(feedback);
}

#endif
