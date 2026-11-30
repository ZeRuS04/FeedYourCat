import QtQuick
import Singletons 1.0
import "../helpers/Constants.js" as Constants

Item {
    id: root

    property real __cof: width / 100
    property var catObject
    property bool timeIsOver: false
    // true from the moment hide() is called until the next cat is shown
    property bool hiding: false
    // Longest show / hide animation of the current cat; filled in by the part
    // animations when the cat's parts are created
    property int longestFinishDuration: 0
    property int longestStartDuration: 0
    // the parts are shown only once all of them exist and start together
    property bool __showStarted: false
    property string catColor: {
        if (Math.random() > 0.5)
            return "Dark_Theme";
        else
            return "Light_Theme"
    }

    signal hideAnimationFinished()
    signal showAnimationFinished()
    signal reverseAnimation()
    signal changeEmotion(bool isGood)
    signal startShow()

    function hide(isFed) {
        if (hiding)
            return;
        hiding = true;
        startDelayTimer.stop();
        changeEmotion(isFed);
        root.reverseAnimation();
        finishDelayTimer.interval = longestFinishDuration;
        finishDelayTimer.restart();
    }
    function __beginShow() {
        if (!catObject || hiding || partsLoader.status !== Loader.Ready)
            return;
        // the parts have been created by now and reported their durations
        startDelayTimer.interval = longestStartDuration;
        startDelayTimer.restart();
        if (Logic.sessionPaused)
            startDelayTimer.pause();
        __showStarted = true;
        root.startShow();
    }

    onCatObjectChanged: {
        startDelayTimer.stop();
        finishDelayTimer.stop();
        hiding = false;
        __showStarted = false;
        partsLoader.active = false;
        longestStartDuration = 0;
        longestFinishDuration = 0;
        if (!catObject)
            return;
        timeIsOver = false;
        partsLoader.active = true;
    }

    AdvancedTimer {
        id: finishDelayTimer
        interval: 0

        onTriggered: {
            timeIsOver = true;
            root.hideAnimationFinished();
        }
    }
    AdvancedTimer {
        id: startDelayTimer
        interval: 0

        onTriggered: {
            root.showAnimationFinished()
        }
    }
    Connections {
        target: Logic.session

         function onPause() {
            if (startDelayTimer.running)
                startDelayTimer.pause();
            if (finishDelayTimer.running)
                finishDelayTimer.pause();
        }
        function onResume() {
            startDelayTimer.resume()
            finishDelayTimer.resume()
        }
    }
    // A cat is a few dozen objects (parts, clouds, their animations and
    // timers); creating them in one go cost a frame or three on a phone.
    // Build them in the background between frames and start the show once
    // everything is there.
    Loader {
        id: partsLoader

        anchors.fill: parent
        active: false
        asynchronous: true
        visible: root.__showStarted
        onLoaded: Qt.callLater(root.__beginShow)

        sourceComponent: Item {
            Repeater {
                id: partRepeater

                model: !!root.catObject ? Object.keys(root.catObject.parts || {}) : 0

                delegate: Image {
                    id: delegateImage

                    readonly property var spec: Constants.partSpec(catObject.parts[modelData])
                    property int rotation: spec.rotation

                    x: spec.x * root.__cof
                    y: spec.y * root.__cof
                    width: spec.width * root.__cof
                    height: spec.height * root.__cof
                    sourceSize.width: width
                    sourceSize.height: height
                    // SVGs are rasterized per size; doing it on the UI thread cost a
                    // new cat ~25 ms. The parts start hidden, so they are ready in time.
                    asynchronous: true
                    source: catObject["catImagePrefix"].replace("%THEME%", root.catColor/*ThemeManager.currentTheme.catalogName*/) + modelData + ".svg"

                    Component.onCompleted: {
                        for (var i = 0; i < spec.animations.length; ++i)
                            animationComponent.createObject(delegateImage, spec.animations[i]);
                    }

                    transform: Rotation {
                        property point rotationPoint: {
                            const spec = delegateImage.spec;
                            return Qt.point((parseInt(spec.pivotX - spec.x) * root.__cof),
                                            (parseInt(spec.pivotY - spec.y) * root.__cof))
                        }

                        angle: delegateImage.rotation
                        origin.x: !!rotationPoint ? rotationPoint.x : delegateImage.width / 2
                        origin.y: !!rotationPoint ? rotationPoint.y : delegateImage.height / 2
                    }

                    Component {
                        id: animationComponent

                        PropertyAnimation {
                            id: propAnimation

                            property AdvancedTimer delayTimer: AdvancedTimer {
                                interval: propAnimation.delay

                                onTriggered: {
                                    propAnimation.start()
                                }
                            }

                            property Connections connection: Connections {
                                target: root

                                function onReverseAnimation() {
                                    propAnimation.reverseToHidden();
                                }
                                function onStartShow() {
                                    propAnimation.beginShow();
                                }
                            }

                            property Connections connection2: Connections {
                                target: Logic.session

                                function onPause() {
                                    if (delayTimer.running)
                                        delayTimer.pause();
                                    if (propAnimation.running)
                                        propAnimation.pause();
                                }
                                function onResume() {
                                    delayTimer.resume();
                                    propAnimation.resume();
                                }
                            }

                            function beginShow() {
                                delay > 0 ? delayTimer.start() : start();
                                if (Logic.sessionPaused) {
                                    if (delayTimer.running)
                                        delayTimer.pause();
                                    if (propAnimation.running)
                                        propAnimation.pause();
                                }
                            }
                            // Animate back to the hidden value. If the delayed show
                            // animation has not started yet, the part is still hidden:
                            // just cancel it instead of flashing it in and out.
                            function reverseToHidden() {
                                if (delayTimer.running || delayTimer.paused) {
                                    delayTimer.stop();
                                    return;
                                }
                                const hiddenValue = propAnimation.from;
                                propAnimation.stop();
                                propAnimation.from = propAnimation.target[propAnimation.property];
                                propAnimation.to = hiddenValue;
                                propAnimation.start();
                            }

                            property int delay: 0

                            target: delegateImage
                            duration: 300

                            Component.onCompleted: {
                                if (propAnimation.property  === "x" || propAnimation.property  === "y") {
                                    from = from * root.__cof;
                                    to = to * root.__cof;
                                }
                                if (Logic.session.currentStage > 0) {
                                    propAnimation.duration /= Math.pow(Logic.session.speedIncreaseCof, Logic.session.currentStage - 1)
                                    propAnimation.delay /= Math.pow(Logic.session.speedIncreaseCof, Logic.session.currentStage - 1)
                                }
                                if (root.longestFinishDuration < propAnimation.duration)
                                    root.longestFinishDuration = propAnimation.duration;

                                if (root.longestStartDuration < propAnimation.duration + propAnimation.delay)
                                    root.longestStartDuration = propAnimation.duration + propAnimation.delay;
                                delegateImage[propAnimation.property] = from;
                            }
                        }
                    }
                }
            }
            Repeater {
                id: cloudRepeater

                model: !!root.catObject ? Object.keys(root.catObject.clouds || {}) : 0

                delegate: Image {
                    id: cloudDelegateImage

                    readonly property var spec: Constants.partSpec(catObject.clouds[modelData])
                    property int rotation: spec.hasRotation ? spec.rotation : 0
                    property bool containsFood: model.index === (cloudRepeater.count - 1)

                    x: spec.x * root.__cof
                    y: spec.y * root.__cof
                    width: spec.width * root.__cof
                    height: spec.height * root.__cof
                    sourceSize.width: width
                    sourceSize.height: height
                    asynchronous: true
                    source: catObject["cloudImagePrefix"].replace("%THEME%", ThemeManager.currentTheme.catalogName) + modelData + ".svg"

                    Component.onCompleted: {
                        for (var i = 0; i < spec.animations.length; ++i)
                            animationComponent.createObject(cloudDelegateImage, spec.animations[i]);

                        if (containsFood)
                            sausageComponent.createObject(cloudDelegateImage)
                    }
                    transform: Rotation {
                        property var rotationPoint: {
                            const spec = cloudDelegateImage.spec;
                            if (!spec.hasPivot)
                                return undefined;
                            var map = cloudDelegateImage.mapFromItem(root, parseInt(spec.pivotX), parseInt(spec.pivotY))
                            return Qt.point(map.x, map.y)
                        }

                        angle: cloudDelegateImage.rotation
                        origin.x: !!rotationPoint ? rotationPoint.x : cloudDelegateImage.width / 2
                        origin.y: !!rotationPoint ? rotationPoint.y : cloudDelegateImage.height / 2
                    }

                    Component {
                        id: animationComponent

                        PropertyAnimation {
                            id: propAnimation

                            property AdvancedTimer delayTimer: AdvancedTimer {
                                interval: propAnimation.delay

                                onTriggered: {
                                    propAnimation.start()
                                }
                            }
                            property Connections connection: Connections {
                                target: root

                                function onReverseAnimation() {
                                    if (cloudDelegateImage.containsFood)
                                        return;
                                    propAnimation.reverseToHidden();
                                }
                                function onStartShow() {
                                    propAnimation.beginShow();
                                }
                            }
                            property Connections connection2: Connections {
                                target: Logic.session

                                function onPause() {
                                    if (delayTimer.running)
                                        delayTimer.pause();
                                    if (propAnimation.running)
                                        propAnimation.pause();
                                }
                                function onResume() {
                                    delayTimer.resume();
                                    propAnimation.resume()
                                }
                            }
                            function beginShow() {
                                delay > 0 ? delayTimer.start() : start();
                                if (Logic.sessionPaused) {
                                    if (delayTimer.running)
                                        delayTimer.pause();
                                    if (propAnimation.running)
                                        propAnimation.pause();
                                }
                            }
                            // Animate back to the hidden value. If the delayed show
                            // animation has not started yet, the part is still hidden:
                            // just cancel it instead of flashing it in and out.
                            function reverseToHidden() {
                                if (delayTimer.running || delayTimer.paused) {
                                    delayTimer.stop();
                                    return;
                                }
                                const hiddenValue = propAnimation.from;
                                propAnimation.stop();
                                propAnimation.from = propAnimation.target[propAnimation.property];
                                propAnimation.to = hiddenValue;
                                propAnimation.start();
                            }

                            property int delay: 0

                            target: cloudDelegateImage
                            duration: 300
                            Component.onCompleted: {
                                if (Logic.session.currentStage > 0) {
                                    propAnimation.duration /= Math.pow(Logic.session.speedIncreaseCof, Logic.session.currentStage - 1)
                                    propAnimation.delay /= Math.pow(Logic.session.speedIncreaseCof, Logic.session.currentStage - 1)
                                }
                                if (root.longestStartDuration < propAnimation.duration + propAnimation.delay)
                                    root.longestStartDuration = propAnimation.duration + propAnimation.delay;
                                cloudDelegateImage[propAnimation.property] = from;
                            }
                        }
                    }

                    Component {
                        id: sausageComponent

                        Image {
                            id: foodImage

                            property int type: Math.random() * 6

                            anchors {
                                centerIn: parent
                                verticalCenterOffset: -1
                                horizontalCenterOffset: -1
                            }

                            width: parent.width / 1.6
                            height: parent.height / 1.6
                            fillMode: Image.PreserveAspectFit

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
                            rotation: {
                                switch (type) {
                               case 0:
                                   return -30 - parent.rotation;
        //                        case 1:
        //                            return 90 - parent.rotation;
        //                        case 2:
        //                            return 0;
        //                        case 3:
        //                            return 0;
        //                        case 4:
        //                            return 0;
        //                        case 5:
        //                            return 0;
                                default:
                                    return -parent.rotation;
                                }
                            }
                            sourceSize.width: width
                            sourceSize.height: height
                            asynchronous: true

                            Connections {
                                target: root

                                function onChangeEmotion(isGood) {
                                    if (isGood) {
                                        foodImage.type = -1;
                                        foodImage.source = "qrc:/resources/icons/like.svg"
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
