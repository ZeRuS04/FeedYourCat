import QtQuick
import QtQuick.Controls

import Singletons 1.0

Item {
    id: root

    property string pageName: "unknown"

    property int foodCount: 24
    property int __screenZoneCount: 8

    // The page lies in the window's content item, which since Qt 6.9 leaves
    // out the safe areas (status bar / notch, home indicator) and the header.
    // The background and the falling food cover the whole window instead.
    readonly property Item __windowContent: ApplicationWindow.window ? ApplicationWindow.window.contentItem : null
    readonly property real __topOverflow: __windowContent ? __windowContent.y : 0
    readonly property real __bottomOverflow: __windowContent ? ApplicationWindow.window.height - __windowContent.y - __windowContent.height
                                                             : 0
    readonly property real __fallHeight: height + __topOverflow + __bottomOverflow

    signal destroyFood()

    function intitFoodAnimation () {
        for (var i = 0; i < __screenZoneCount; ++i) {
            for (var j = 0; j < foodCount / __screenZoneCount; ++j) {
                var randYCof = Math.random();
                var randY = randYCof * __fallHeight - __topOverflow,
                    randX = Math.random() * width / __screenZoneCount + width / __screenZoneCount * i;
                sausageComponent.createObject(root, {"x": randX, "y": randY, "screenZone": i, "position": 1 - randYCof })
            }
        }
    }

    onVisibleChanged: {
        if (visible) {
            intitFoodAnimation();
        } else {
            destroyFood();
        }
    }
    Component.onCompleted: {
        initTimer.restart()
    }

    Rectangle {
        anchors {
            fill: parent
            topMargin: -root.__topOverflow
            bottomMargin: -root.__bottomOverflow
        }
        gradient: Gradient {
            GradientStop { position: 0.0; color: ThemeManager.currentTheme["backgroundGradColor1"] }
            GradientStop { position: 1.0; color: ThemeManager.currentTheme["backgroundGradColor2"] }
        }
        z: -100
    }
    Timer {
        id: initTimer

        interval: 100
        onTriggered: intitFoodAnimation();
    }
    Component {
        id: sausageComponent

        Image {
            id: foodImage

            property int type: Math.random() * 6
            property int screenZone: -1
            property real position: 1

            // Reuse the item for the next piece of food in the same zone
            // instead of destroying it and creating a new one.
            function recycle() {
                type = Math.random() * 6;
                rotation = Math.random() * 360;
                x = Math.random() * root.width / root.__screenZoneCount + root.width / root.__screenZoneCount * screenZone;
                y = -root.__topOverflow - 170;
                position = 1;
                downAnimatiom.restart();
            }

            z: Math.random() * -6 - 1

            source: {
                switch (type) {
                case 0:
                    return "qrc:/resources/images/background/Can.svg";
                case 1:
                    return "qrc:/resources/images/background/Fish.svg";
                case 2:
                    return "qrc:/resources/images/background/Korm1.svg";
                case 3:
                    return "qrc:/resources/images/background/Korm2.svg";
                case 4:
                    return "qrc:/resources/images/background/Korm3.svg";
                case 5:
                    return "qrc:/resources/images/background/Sausage.svg";
                default:
                    return "";
                }
            }
            rotation: Math.random() * 360

            Component.onCompleted:  {
                downAnimatiom.start()
                Logic.foodCount++
            }
            Component.onDestruction: {
                Logic.foodCount--;
            }

            Connections {
                target: root
                function onDestroyFood() { foodImage.destroy(); }
            }
            YAnimator {
                id: downAnimatiom

                target: foodImage
                duration: (Math.random() * 5000 + 8000) * foodImage.position
                to: root.height + root.__bottomOverflow + height
                easing.type: Easing.Linear
                onFinished: foodImage.recycle()
            }
        }
    }
    Rectangle {
        anchors {
            fill: parent
            topMargin: -root.__topOverflow
            bottomMargin: -root.__bottomOverflow
        }
        opacity: 0.5
        gradient: Gradient {
            GradientStop { position: 0.0; color: ThemeManager.currentTheme["backgroundGradColor1"] }
            GradientStop { position: 1.0; color: ThemeManager.currentTheme["backgroundGradColor2"] }
        }
    }
}

