#ifndef VIBRATOR_H
#define VIBRATOR_H

#include <QObject>

#if defined(Q_OS_ANDROID)
#include <QJniObject>
#endif

// Haptic feedback by meaning rather than by duration. Each platform maps the
// events to its native feedback (Android predefined vibration effects, iOS
// UIFeedbackGenerator).
class Vibrator : public QObject
{
    Q_OBJECT
public:
    enum Feedback {
        Tap,      // a button press
        Feed,     // a cat was fed
        Tiger,    // a tiger was tapped
        Penalty,  // time was taken away for feeding a tiger
        GameOver
    };

    explicit Vibrator(QObject *parent = nullptr);
    ~Vibrator() override;

public slots:
    void tap() { haptic(Tap); }
    void feed() { haptic(Feed); }
    void tiger() { haptic(Tiger); }
    void penalty() { haptic(Penalty); }
    void gameOver() { haptic(GameOver); }
    void setEnabled(bool value);

private:
    void haptic(Feedback feedback);

    bool m_enabled = true;
#if defined(Q_OS_ANDROID)
    QJniObject m_vibratorService;
    bool m_hasVibrator = false;
#endif
#if defined(Q_OS_IOS)
    void *m_generators = nullptr; // Objective-C generators, see vibrator_ios.mm
#endif
};

#endif // VIBRATOR_H
