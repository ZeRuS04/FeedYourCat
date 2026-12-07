import QtQuick.Window
import QtQuick
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Singletons 1.0

import "controls" as Controls

ApplicationWindow {
    id: root

    property int dpi: Screen.pixelDensity * 25.4

    function dp(x){
        if(dpi < 120) {
            return x;
        } else {
            return x*(dpi/160);
        }
    }

    readonly property bool isMobile: Qt.platform.os === "android" || Qt.platform.os === "ios"

    width: isMobile ? Screen.desktopAvailableWidth : 640
    height: isMobile ? Screen.desktopAvailableHeight : 1280
    visibility: Qt.platform.os === "android" ? Window.FullScreen
                                             : Window.Windowed
    title: qsTr("Feed your cat")
    // Same as the top of the page background, so the safe-area strip under the
    // notch / Dynamic Island (outside the content area since Qt 6.9) blends in
    color: ThemeManager.currentTheme["backgroundGradColor1"]
    header: Controls.Toolbar {
        visible: false
        height: 70 + topPadding
        stack: stackViewLoader.item
    }
    Component.onCompleted: {
        console.log(Common.getDefaultFont(),Common.getDefaultFont())
        SoundManager.updateVolume(Logic.soundVolume);
        Vibrator.setEnabled(Logic.vibrationEnabled);
        // singletons are created on first use; this one only listens to the game
        Achievements.isUnlocked("");
        root.showFullScreen();
    }

    Connections {
        target: Qt.application
        function onStateChanged() {
            if (Qt.application.state !== Qt.ApplicationActive) {
                Logic.pause();
            }
        }
    }
    Binding {
        target: SoundManager
        property: "pauseMusic"
        value: Logic.sessionPaused
    }
    Loader {
        id: stackViewLoader

        property Item header: root.header

        anchors.fill: parent
        asynchronous: true
        opacity: 0
        focus: true
        sourceComponent: PageSelector {
            id: stackView

            anchors.fill: parent

            onCurrentItemChanged: {
                if (currentItem) {
                    root.visible = true;
                    stackViewLoader.opacity = 1;
                }
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 500
                easing.type: Easing.OutQuad;
                onFinished: {
                    root.header.height = Qt.binding(function() { return 70 + root.header.topPadding })
                    root.header.visible = true
                }
            }
        }
    }
    // Blur a one-time snapshot taken when the game is paused instead of the
    // live screen (the falling food keeps moving, which re-ran the blur on
    // every frame).
    ShaderEffectSource {
        id: pauseSnapshot

        anchors.fill: stackViewLoader
        sourceItem: pauseOverlay.visible ? stackViewLoader : null
        live: false
        visible: false
    }
    FastBlur {
        anchors.fill: stackViewLoader
        source: pauseSnapshot
        radius: 64
        cached: true
        visible: pauseOverlay.visible
    }
    Item {
        id: pauseOverlay

        anchors.fill: parent
        visible: Logic.sessionPaused && stackViewLoader.item.state === "game"
        onVisibleChanged: if (visible) pauseSnapshot.scheduleUpdate()

        Column {
            anchors.centerIn: parent
            Controls.Label {
                id: pauseLabel

                anchors.horizontalCenter: parent.horizontalCenter
                font.pointSize: 60
                bold: true
                color: ThemeManager.currentTheme["secondaryTextColor"]
                text: qsTr("PAUSE")
            }
            Controls.PauseToolButton {
                anchors.horizontalCenter: parent.horizontalCenter
                checked: true
                width: 100
                height: 100
                onClicked: Logic.resume()
            }
        }
    }
}
