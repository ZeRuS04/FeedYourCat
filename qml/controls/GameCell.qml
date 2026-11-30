import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects

import "../helpers/Constants.js" as Constants
import Singletons 1.0

MouseArea {
    id: root

    property int cellIndex: -1
    // the session this cell plays in; GameArea keeps it null while the page is
    // prepared in advance, so the cell doesn't act on the previous game
    property QtObject session: Logic.session
    property int backgroundIndex: 0
    property string backgroundColor: Constants.catBackgrounds[backgroundIndex] || ThemeManager.currentTheme["cellBackgroundColor"]
    property real backgroundOpacity: 1
    property string borderColor: Constants.catBorders[backgroundIndex] || ThemeManager.currentTheme["cellBorderColor"]
    property bool isFed: false

    signal feed(type: string);

    onFeed: function (type) {
        if (waitTimer.running) {
            waitTimer.stop();
        }
        if (type === "cat") {
            SoundManager.feedCatPlay();
        } else if (type === "tiger"){
            SoundManager.feedTigerPlay();
        } else {
            return;
        }

        if (type === "tiger")
            Vibrator.tiger();
        else
            Vibrator.feed();
        isFed = true;
        catImage.hide(isFed);
    }
    height: width

    state: !root.session || root.session.area[cellIndex] === 0 ? "nothing"
                                                                 : root.session.area[cellIndex] > 0 ? "cat"
                                                                                                     : "tiger"
    states: [
        State {
            name: "nothing"

            PropertyChanges {
                target: root
                backgroundColor: ThemeManager.currentTheme["cellBackgroundColor"]
                backgroundOpacity: ThemeManager.currentTheme["cellBackgroundOpacity"]
                borderColor: ThemeManager.currentTheme["cellBorderColor"]
            }
        },
        State {
            name: "cat"

            PropertyChanges { target: root; backgroundIndex: Math.floor(Math.random() * 6) }
        },
        State {
            name: "tiger"

            PropertyChanges { target: root; backgroundIndex: Math.floor(Math.random() * 6) }
        }
    ]
    onStateChanged: {
        isFed = false;
        // a new cat (or an empty cell) never inherits the previous cat's countdown
        waitTimer.stop();
        if (state !== "nothing") {
            catImage.timeIsOver = false;
            if (!root.session.isTestMode) {
                waitTimer.interval = Math.floor(Math.random() * (root.session.maximumCatDelay - root.session.minimumCatDelay)) + root.session.minimumCatDelay;
                if (state === "tiger") {
                    waitTimer.interval *= root.session.tigerTimeFactor;
                }
                // the countdown starts once the cat is fully shown (onShowAnimationFinished)
            }
        }
    }
    onPressed: {
        if (Logic.sessionPaused || isFed) {
            return;
        }

        if (!root.session.isTestMode) {
            if (state == "nothing" || catImage.timeIsOver || catImage.hiding) {
                return;
            }
            root.feed(state);
        } else {
            if (state !== "nothing") {
                catImage.hide(isFed);
            } else if (root.session.isTestMode) {
                root.session.area[root.cellIndex] = root.cellIndex - 2;
                root.session.areaChanged();
            }
        }
    }

    AdvancedTimer {
        id: waitTimer

        onTriggered: {
            if (root.state !== "nothing")
                catImage.hide(isFed);
        }
    }
    Connections {
        target: root.session

        function onPause() {
            if (waitTimer.running) {
                waitTimer.pause();
            }
        }
        function onResume() {
            if (root.state !== "nothing") {
                waitTimer.resume();
            }
        }
    }
    Rectangle {
        id: backgroundRect

        anchors.fill: parent
        radius: height / 8
        color: root.backgroundColor
        opacity: root.backgroundOpacity

        Behavior on color {
            ColorAnimation {
                duration: 300
            }
        }
    }
    // Rounded-corner mask for the cat. Only its shape matters, so a static
    // hidden item is enough (it was a live snapshot of backgroundRect).
    Rectangle {
        id: mask

        anchors.fill: parent
        radius: backgroundRect.radius
        antialiasing: true
        visible: false
        layer.enabled: true
    }
    Item {
        id: catContainer

        anchors.fill: parent
        layer {
            // no offscreen pass for empty cells
            enabled: root.state !== "nothing" || catContainer.opacity > 0
            effect: MultiEffect {
                maskEnabled: true
                maskSource: mask
            }
        }
        opacity:  root.state !== "nothing" ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }

        CatImage {
            id: catImage

            anchors.fill: parent
            catObject: root.state === "cat" ? Constants.catsCatalog[root.session.area[cellIndex] - 1]
                                            : root.state === "tiger" ? Constants.tigersCatalog[Math.abs(root.session.area[cellIndex]) - 1]
                                                                     : null
            onHideAnimationFinished: {
                if (root.state !== "nothing")
                    root.session.hideCat(root.cellIndex, root.isFed);
            }
            onShowAnimationFinished: {
                if (!root.session.isTestMode && root.state !== "nothing"
                        && !root.isFed && !catImage.hiding) {
                    waitTimer.restart();
                    if (Logic.sessionPaused)
                        waitTimer.pause();
                }
            }
        }
        Item {
            id: clickReactionImage

            property bool needShow: root.pressed
            property string state: "nothing"

            function reset() {
                resetOpacityAnimation.start();
            }

            anchors.fill: parent
            opacity: 0
            // its shadow layer costs an offscreen pass even when transparent
            visible: opacity > 0
            onNeedShowChanged: if (needShow && opacity === 0 && !catImage.timeIsOver) opacityAnimation.start()

            Connections {
                target: root

                function onStateChanged() {
                    if (clickReactionImage.opacity > 0) {
                        clickReactionImage.reset();
                    }
                }
            }
            SequentialAnimation {
                id: opacityAnimation

                ScriptAction {
                    script: clickReactionImage.state = root.state;
                }
                PropertyAnimation {
                    target: clickReactionImage
                    property: "opacity"
                    from: 0
                    to: 1
                    alwaysRunToEnd: true
                    duration: 100
                }
            }
            SequentialAnimation {
                id: resetOpacityAnimation

                PropertyAnimation {
                    target: clickReactionImage
                    property: "opacity"
                    from:1
                    to: 0
                    alwaysRunToEnd: true
                    duration: 100
                }
                ScriptAction {
                    script: clickReactionImage.state = "nothing";
                }
            }
            Rectangle {
                anchors.fill: parent
                color: "#ccffffff"
                layer {
                    enabled: true
                    effect: MultiEffect {
                        shadowEnabled: true
                        shadowScale: 1
                        shadowColor: "black"
                    }
                }
            }
            RadialGradient {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: clickReactionImage.state === "tiger" ? "#dd000000"
                                                                                              : "#ccffffff" }
                    GradientStop { position: 0.5; color: "#dd000000" }
                }
            }
            Image {
                anchors.fill: parent
                anchors.margins: 10
                sourceSize.width: width
                sourceSize.height: height
                asynchronous: true
                source: "../../resources/icons/%1.svg".arg(clickReactionImage.state === "cat" ? "paw"
                                                                                              : "jaws")
            }
        }
    }
    Rectangle {
        anchors {
            fill: parent
            margins: -1
        }
        radius: height / 8
        color: "transparent"
        border.color: root.state !== "nothing" &&
                      clickReactionImage.opacity > 0 &&
                      !resetOpacityAnimation.running ? (root.state == "tiger" ? "#ff0000"
                                                                              : root.backgroundColor)
                                                     : root.borderColor
        border.width: root.state !== "nothing" &&
                      clickReactionImage.opacity > 0 &&
                      !resetOpacityAnimation.running ? 5 : 2
    }

}
