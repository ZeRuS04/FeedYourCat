import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Singletons 1.0

import "../controls" as Controls

Controls.BasePage {
    id: root

    property string title: qsTr("SETTINGS")
    property bool __completed: false

    Component.onCompleted: __completed = true
    pageName: "settings"
/*
    Column {
        padding: 30

        width: parent.width
        spacing: 15

        RowLayout {
            height: 30

            Controls.Label {
                font.pointSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "start time (sec)"
            }

            TextField {
                id: timeField
                width: 120
                height: parent.height
                validator: IntValidator{bottom: 1; top: 1000;}
                text: Logic.time
            }
        }

        RowLayout {
            height: 30

            Controls.Label {
                font.pointSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "start cats count"
            }

            TextField {
                id: startCatField
                width: 120
                height: parent.height
                validator: IntValidator{bottom: 1; top: 1000;}
                text: Logic.startCats
            }
        }

        RowLayout {
            height: 30

            Controls.Label {
                font.pointSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "new Cat Interval (sec)"
            }

            TextField {
                id: newCatIntervalField
                width: 120
                height: parent.height
                validator: IntValidator{bottom: 1; top: 1000;}
                text: Logic.newCatInterval
            }
        }


        RowLayout {
            height: 30

            Controls.Label {
                font.pointSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "reward For Feed Cat (sec)"
            }

            TextField {
                id: rewardForFeedCatField
                width: 120
                height: parent.height
                validator: IntValidator{bottom: -1000; top: 1000;}
                text: Logic.rewardForFeedCat
            }
        }

        RowLayout {
            height: 30

            Controls.Label {
                font.pointSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "reward For skip Cat (sec)"
            }

            TextField {
                id: rewardForskipCatField
                width: 120
                height: parent.height
                validator: IntValidator{bottom: -1000; top: 1000;}
                text: Logic.rewardForSkipCat
            }
        }

        RowLayout {
            height: 30

            Controls.Label {
                font.pointSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "reward For feed tiger (sec)"
            }

            TextField {
                id: rewardForFeedTigerField
                width: 120
                height: parent.height
                validator: IntValidator{bottom: -1000; top: 1000;}
                text: Logic.rewardForTiger
            }
        }
        RowLayout {
            height: 30

            Controls.Label {
                font.pointSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "new stages intervals (sec,sec,...,sec)"
            }

            TextField {
                id: stagesIntervalField
                width: 120
                height: parent.height
                text: Logic.stagesInterval.join(",")
            }
        }
        RowLayout {
            height: 30

            Controls.Label {
                font.pointSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "cat count on stage (count,count,...,count)"
            }

            TextField {
                id: newStageCatCountField
                width: 120
                height: parent.height
                text: Logic.newStageCatCount.join(",")
            }
        }
        RowLayout {
            height: 30

            Controls.Label {
                font.pointSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "tiger chance on stage (%,%,...,%)"
            }

            TextField {
                id: newTigerChanceField
                width: 120
                height: parent.height
                text: Logic.newStageTigerChance.join(",")
            }
        }

        RowLayout {
            height: 30

            Controls.Label {
                font.pointSize: 12
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "cat delay (msec-msec)"
            }

            TextField {
                id: catDelayField
                width: 120
                height: parent.height
                text: Logic.minimumCatDelay + "-" + Logic.maximumCatDelay
            }
        }

        Button {
            anchors.horizontalCenter: parent.horizontalCenter

            width: 200
            height: 30

            text: "SUBMIT"

            onClicked: {
                Logic.time = timeField.text;
                Logic.startCats = startCatField.text;
                Logic.newCatInterval = newCatIntervalField.text;
                Logic.rewardForFeedCat = rewardForFeedCatField.text;
                Logic.rewardForSkipCat = rewardForskipCatField.text;
                Logic.rewardForTiger = rewardForFeedTigerField.text;
                Logic.stagesInterval = stagesIntervalField.text.split(",");
                Logic.newStageCatCount = newStageCatCountField.text.split(",");
                Logic.newStageTigerChance = newTigerChanceField.text.split(",");
                Logic.minimumCatDelay = catDelayField.text.split("-")[0];
                Logic.maximumCatDelay = catDelayField.text.split("-")[1] || catDelayField.text.split("-")[0];
            }
        }
    }
*/

    Item {
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            bottomMargin: !header.visible ? -header.height : 0
        }
        height: root.height

        // scrolls only when the settings do not fit above the footer (small
        // screens, or with the Play Games row)
        Flickable {
            anchors {
                top: parent.top
                bottom: footer.top
                left: parent.left
                right: parent.right
            }
            clip: true
            contentHeight: mainColumn.height + mainColumn.anchors.topMargin
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            Column {
                id: mainColumn

                anchors {
                    top: parent.top
                    topMargin: 30
                }
                width: parent.width

                Column {
                    id: languageColumn

                    width: parent.width
                    spacing: 12

                    Controls.Switch {
                        id: langSwitch

                        height: 80
                        width: parent.width
                        text: qsTr("Language")
                        checked: Logic.lang === "ru"
                        uncheckedIcon: "qrc:/resources/icons/ru.svg"
                        checkedIcon: "qrc:/resources/icons/eng.svg"
                        onClicked: {
                            if (checked) {
                                Logic.lang = "ru";
                            } else {
                                Logic.lang = "en";
                            }
                            SoundManager.feedCatPlay();
                        }
                    }
                    Controls.Switch {
                        id: systemThemeSwitch

                        height: 80
                        width: parent.width
                        text: qsTr("System theme")
                        checked: ThemeManager.followsSystem
                        uncheckedIcon: "qrc:/resources/icons/on.svg"
                        checkedIcon: "qrc:/resources/icons/off.svg"
                        onClicked: {
                            // turning it off keeps the theme that is shown right now
                            ThemeManager.themeMode = checked ? 0
                                                             : ThemeManager.currentThemeIndex + 1;
                            // clicking replaced the binding with a fixed value
                            checked = Qt.binding(function() { return ThemeManager.followsSystem; });
                            SoundManager.feedCatPlay();
                        }
                    }
                    Controls.Switch {
                        id: themeSwitch

                        height: 80
                        width: parent.width
                        text: qsTr("Theme")
                        // shows the theme in use; choosing one stops following the system
                        checked: ThemeManager.currentThemeIndex === 0
                        uncheckedIcon: "qrc:/resources/icons/sun.svg"
                        checkedIcon: "qrc:/resources/icons/moon.svg"
                        onClicked: {
                            ThemeManager.themeMode = checked ? 1 : 2;
                            checked = Qt.binding(function() { return ThemeManager.currentThemeIndex === 0; });
                            SoundManager.feedCatPlay();
                        }
                    }
                    Controls.Switch {
                        id: vibrationSwitch

                        height: 80
                        width: parent.width
                        text: qsTr("Vibration")
                        checked: Logic.vibrationEnabled
                        uncheckedIcon: "qrc:/resources/icons/on.svg"
                        checkedIcon: "qrc:/resources/icons/off.svg"
                        onCheckedChanged: {
                            Logic.vibrationEnabled = checked;
                            Vibrator.setEnabled(checked);
                            if (checked) {
                                Vibrator.feed();
                            }
                            if (root.__completed) {
                                SoundManager.feedCatPlay();
                            }
                        }
                    }
                    // Play Games account: the player's name, or a sign-in button
                    Item {
                        visible: GameServices.available
                        height: 80
                        width: parent.width

                        Rectangle {
                            anchors.fill: parent
                            color: ThemeManager.currentTheme["themeSwitcherHandleColor"]
                            opacity: ThemeManager.currentTheme["themeSwitcherOpacity"]
                        }

                        Column {
                            anchors {
                                left: parent.left
                                leftMargin: 40
                                right: accountButton.visible ? accountButton.left : parent.right
                                rightMargin: accountButton.visible ? 12 : 40
                                verticalCenter: parent.verticalCenter
                            }

                            Controls.Label {
                                text: "Play Games"
                            }
                            // the signed-in player, under the title
                            Controls.Label {
                                width: parent.width
                                visible: GameServices.signedIn
                                text: GameServices.playerName || qsTr("Signed in")
                                font.pointSize: 12
                                opacity: 0.7
                                elide: Text.ElideRight
                            }
                        }
                        // only for signing in: Play Games v2 has no sign-out or account switch in
                        // the game; the account of the game is changed in the Play Games settings,
                        // and the game picks up the new player when it comes back to the foreground
                        Controls.MenuButton {
                            id: accountButton

                            anchors {
                                right: parent.right
                                rightMargin: 40
                                verticalCenter: parent.verticalCenter
                            }
                            width: 160
                            height: 50
                            visible: !GameServices.signedIn
                            text: qsTr("SIGN IN")
                            font.pointSize: 14
                            onClicked: GameServices.signIn()
                        }
                    }
                    Item {
                        height: 152
                        width: parent.width

                        Rectangle {
                            anchors.fill: parent
                            color: ThemeManager.currentTheme["themeSwitcherHandleColor"]
                            opacity: ThemeManager.currentTheme["themeSwitcherOpacity"]
                        }
                        Column {
                            id: volumeColumn

                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            spacing: 10

                            Controls.Label {
                                anchors {
                                    left: parent.left
                                    leftMargin: 40
                                }
                                text: qsTr("Volume")
                            }
                            Controls.VolumeSlider {
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    margins: 32
                                }
                                value: Logic.soundVolume
                                onMoved: {
                                    Qt.callLater(function (position) {
                                        SoundManager.updateVolume(position);
                                        SoundManager.feedCatPlay();
                                        Logic.soundVolume = position;
                                    }, position);
                                }
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: footer

            anchors.bottom: parent.bottom
            height: footerColumn.implicitHeight + versionLabel.implicitHeight + 40
            width: parent.width

            Rectangle {
                anchors.top: parent.top
                height: parent.height
                width: parent.width

                color: ThemeManager.currentTheme["toolbarBackgroundColor"]
                opacity: ThemeManager.currentTheme["toolbarBackgroundOpacity"]
            }
        }
        Column {
            id: footerColumn

            anchors {
                horizontalCenter: parent.horizontalCenter
                verticalCenter: footer.verticalCenter
                verticalCenterOffset: -10
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 7

                Controls.Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text:  qsTr("designed by ")
                    font.pointSize: 12
                }
                Controls.Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Lii.Design"

                    font.pointSize: 13
                    color: "#FF8C00"

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -5

                        onClicked: Qt.openUrlExternally("https://www.behance.net/liisign")
                    }
                }
                Controls.Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text:  qsTr("and")
                    font.pointSize: 12
                }
                Controls.Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Eugene.Sinel"

                    font.pointSize: 13
                    color: "#47BFD9"

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -5

                        onClicked: Qt.openUrlExternally("mailto:zerus04@gmail.com")
                    }
                }
            }
            Controls.Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("music freesfx.co.uk")
                font.pointSize: 12
            }
        }
        Controls.Label {
            id: versionLabel

            anchors {
                bottom: parent.bottom
                bottomMargin: 10
                horizontalCenter: parent.horizontalCenter
            }
            text: qsTr("v0.9.5")
            font.pointSize: 12
            opacity: 0.6
        }
    }
}
