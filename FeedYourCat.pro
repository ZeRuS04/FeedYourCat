QT += quick quickcontrols2 svg core multimedia

CONFIG += c++17 qtquickcompiler

# The following define makes your compiler emit warnings if you use
# any Qt feature that has been marked deprecated (the exact warnings
# depend on your compiler). Refer to the documentation for the
# deprecated API to know how to port your code away from it.
DEFINES += QT_DEPRECATED_WARNINGS

# You can also make your code fail to compile if it uses deprecated APIs.
# In order to do so, uncomment the following line.
# You can also select to disable deprecated APIs only up to a certain version of Qt.
DEFINES += QT_DISABLE_DEPRECATED_BEFORE=0x060000    # disables all the APIs deprecated before Qt 6.0.0

SOURCES += \
        gameservices.cpp \
        main.cpp \
        qmltranslator.cpp \
        sfxpool.cpp \
        vibrator.cpp

lupdate_only {
    SOURCES += qml/main.qml \
                qml/pages/GameArea.qml \
                qml/pages/MainMenu.qml \
                qml/pages/Pause.qml \
                qml/pages/Rules.qml \
                qml/pages/Score.qml \
                qml/pages/Settings.qml \
                qml/controls/GameServicesButtons.qml \
                qml/singletons/ThemeManager.qml

}

RESOURCES += fonts.qrc \
              qml.qrc

# Additional import path used to resolve QML modules in Qt Creator's code model
QML_IMPORT_PATH =

# Additional import path used to resolve QML modules just for Qt Quick Designer
QML_DESIGNER_IMPORT_PATH =

# Default rules for deployment.
qnx: target.path = /tmp/$${TARGET}/bin
else: unix:!android: target.path = /opt/$${TARGET}/bin
!isEmpty(target.path): INSTALLS += target

DISTFILES += \
    QmlLanguage_ru.qm \
    android/AndroidManifest.xml \
    android/build.gradle \
    android/gradle/wrapper/gradle-wrapper.jar \
    android/gradle/wrapper/gradle-wrapper.properties \
    android/gradlew \
    android/gradlew.bat \
    android/res/values/libs.xml \
    android/res/values/game_services.xml \
    android/src/com/sinel/feedyourcat/GameServices.java

APP_VERSION = 1.1.0
# Version digits plus one digit for internal rebuilds of the same version:
# 0.9.8 -> 980, 1.1.0 -> 1100, a fixed 1.1.0 -> 1101
APP_BUILD = 1100

android {
    ANDROID_PACKAGE_SOURCE_DIR = $$PWD/android
    # Play version code keeps the old per-ABI scheme <family><bits><build>:
    # 1 = arm, 2 = x86; 32/64 bits. One bundle per ABI, e.g. arm64-v8a -> 164<build>
    equals(QT_ARCH, armeabi-v7a): ANDROID_VERSION_CODE = 132$$APP_BUILD
    else: equals(QT_ARCH, x86): ANDROID_VERSION_CODE = 232$$APP_BUILD
    else: equals(QT_ARCH, x86_64): ANDROID_VERSION_CODE = 264$$APP_BUILD
    else: ANDROID_VERSION_CODE = 164$$APP_BUILD
    ANDROID_VERSION_NAME = $$APP_VERSION
    # Google Play: new apps and updates must target API 36 (from 2026-08-31)
    ANDROID_TARGET_SDK_VERSION = 36
    # Google Play: native libraries must support 16 KB memory pages
    QMAKE_LFLAGS += -Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384
}

ios {
    QMAKE_TARGET_BUNDLE_PREFIX = com.sinel
    QMAKE_BUNDLE = feedyourcat
    QMAKE_INFO_PLIST = $$PWD/ios/Info.plist
    QMAKE_ASSET_CATALOGS = $$PWD/ios/Assets.xcassets
    QMAKE_ASSET_CATALOGS_APP_ICON = AppIcon
    QMAKE_IOS_LAUNCH_SCREEN = $$PWD/ios/LaunchScreen.storyboard
    QMAKE_APPLE_TARGETED_DEVICE_FAMILY = 1,2
    VERSION = $$APP_VERSION
    QMAKE_FULL_VERSION = $$APP_VERSION
    QMAKE_SHORT_VERSION = $$APP_VERSION
    privacy.files = $$PWD/ios/PrivacyInfo.xcprivacy
    QMAKE_BUNDLE_DATA += privacy
    OBJECTIVE_SOURCES += vibrator_ios.mm
    LIBS += -framework UIKit
    # Link and embed the FFmpeg xcframeworks shipped with Qt (needed by the
    # FFmpeg multimedia backend, which can play the .ogg music)
    CONFIG += add_ios_ffmpeg_libraries
}

TRANSLATIONS += QmlLanguage_ru.ts
HEADERS += \
    gameservices.h \
    qmltranslator.h \
    sfxpool.h \
    vibrator.h
