#include <QCoreApplication>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQmlContext>
#include <QTimer>
#include "vibrator.h"
#include "qmltranslator.h"
#include "sfxpool.h"
#include "gameservices.h"

int main(int argc, char *argv[])
{
    // By default the threaded render loop advances animations by a fixed vsync
    // step per frame, so dropped frames slow animations down and they then jump
    // to catch up. Drive animations by wall-clock time instead.
    if (!qEnvironmentVariableIsSet("QSG_USE_SIMPLE_ANIMATION_DRIVER"))
        qputenv("QSG_USE_SIMPLE_ANIMATION_DRIVER", "1");

    QGuiApplication app(argc, argv);
    Vibrator vibrator;
    SfxPool sfxPool;
    // on Android this initializes Play Games and tries the automatic sign-in
    GameServices gameServices;
    app.setOrganizationName("Eugene Sinel");
    app.setOrganizationDomain("eugene.sinel.com");
    app.setApplicationName("Feed Your Cat");

    QQuickStyle::setStyle("Basic");
    qmlRegisterSingletonType(QUrl("qrc:/qml/singletons/Common.qml"), "Singletons", 1, 0, "Common");
    qmlRegisterSingletonType(QUrl("qrc:/qml/singletons/GameLogic.qml"), "Singletons", 1, 0, "Logic");
    qmlRegisterSingletonType(QUrl("qrc:/qml/singletons/ThemeManager.qml"), "Singletons", 1, 0, "ThemeManager");
    qmlRegisterSingletonType(QUrl("qrc:/qml/singletons/SoundsManager.qml"), "Singletons", 1, 0, "SoundManager");
    qmlRegisterSingletonType(QUrl("qrc:/qml/singletons/Achievements.qml"), "Singletons", 1, 0, "Achievements");

    QQmlApplicationEngine engine;
    QmlTranslator qmlTranslator(&engine);
    engine.rootContext()->setContextProperty("Translator", &qmlTranslator);
    engine.rootContext()->setContextProperty("Vibrator", &vibrator);
    engine.rootContext()->setContextProperty("Sfx", &sfxPool);
    engine.rootContext()->setContextProperty("GameServices", &gameServices);
    const QUrl url(QStringLiteral("qrc:/qml/main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);
    engine.load(url);
#ifdef Q_OS_ANDROID
    QNativeInterface::QAndroidApplication::hideSplashScreen(1000);
#endif
    return app.exec();
}
