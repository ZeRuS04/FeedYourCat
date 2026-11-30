pragma Singleton

import QtQuick
import QtMultimedia
import Singletons 1.0

Item {
    id: root

    property bool menuSoundPlaying: false
    property bool gameMusicPlaying: false
    property bool pauseMusic: false
    property int index: -1
    property list<SoundEffect> dropCoinSounds: [
        SoundEffect {
            muted: Qt.application.state === Qt.ApplicationInactive
            source: "qrc:/resources/sounds/dropcoin5.wav"
        },
        SoundEffect {
            muted: Qt.application.state === Qt.ApplicationInactive
            source: "qrc:/resources/sounds/dropcoin2.wav"
        },
        SoundEffect {
            muted: Qt.application.state === Qt.ApplicationInactive
            source: "qrc:/resources/sounds/dropcoin5.wav"
        },
        SoundEffect {
            muted: Qt.application.state === Qt.ApplicationInactive
            source: "qrc:/resources/sounds/dropcoin3.wav"
        },
        SoundEffect {
            muted: Qt.application.state === Qt.ApplicationInactive
            source: "qrc:/resources/sounds/dropcoin4.wav"
        },
        SoundEffect {
            muted: Qt.application.state === Qt.ApplicationInactive
            source: "qrc:/resources/sounds/dropcoin5.wav"
        },
        SoundEffect {
            muted: Qt.application.state === Qt.ApplicationInactive
            source: "qrc:/resources/sounds/dropcoin1.wav"
        }
    ]
    property real __globalVolume: 1

    function playDropCoinSounds(weight) {
        if (root.__globalVolume === 0 ) {
            return;
        }

        index++;
        let t = 0;
        let startPos = Math.floor(Math.random() * dropCoinSounds.length)
        while(t < dropCoinSounds.length) {
            t++;
            let mediaPlayer = dropCoinSounds[(startPos + index + t) % dropCoinSounds.length];
            if (!mediaPlayer.playing || t > dropCoinSounds.length) {
                if (mediaPlayer.playing)
                    mediaPlayer.stop();
                mediaPlayer.volume = Math.min(1,  weight / 0.3) * root.__globalVolume
                mediaPlayer.play();
                return;
            }
        }
    }
    // stop() only when needed: on Android it can recreate the output stream
    function __replay(effect) {
        // at zero volume don't play at all: a silent play() still costs a
        // stream restart (the keep-alive below is off then)
        if (root.__globalVolume === 0)
            return;
        if (effect.playing)
            effect.stop();
        effect.play();
    }
    function updateVolume(volume) {
        Qt.callLater(__updateVolume, volume)
    }
    function __updateVolume(volume) {
        __globalVolume = volume;
    }
    function buttonClickPlay() {
        __replay(buttonSound);
    }
    function feedCatPlay() {
        __replay(feedCatSound);
    }
    function feedTigerPlay() {
        __replay(feedTigerSound);
    }
    function fallPlay(index) {
        var player;
        switch(index) {
        case 0:
            player = fallSound3;
            break;
        case 1:
            player = fallSound2;
            break;
        case 2:
            player = fallSound1;
            break;
        default:
            player = fallSound3;
        }

        if (root.__globalVolume > 0)
            player.play();
    }
    function whooshPlay() {
        __replay(whoosh);
    }
    function drumhitPlay() {
        __replay(drumhit);
    }
    function hungryPlay() {
        __replay(hungrySound);
    }

    // Qt suspends the audio stream once no effect is playing, and resuming it
    // on the next play() blocks the UI thread for ~80 ms on Android (a fresh
    // AAudio stream). A silent looping effect keeps the stream running while
    // the app is in the foreground, so play() only queues the sample.
    SoundEffect {
        id: keepAlive

        readonly property bool needed: Qt.application.state === Qt.ApplicationActive
                                        && root.__globalVolume > 0

        loops: SoundEffect.Infinite
        source: "qrc:/resources/sounds/silence.wav"
        onNeededChanged: needed ? play() : stop()
        onStatusChanged: if (status === SoundEffect.Ready && needed) play()
    }
    SoundEffect {
        id: hungrySound

        volume: root.__globalVolume
        muted: Qt.application.state === Qt.ApplicationInactive
        source: "qrc:/resources/sounds/hungry.wav"
    }
    SoundEffect {
        id: fallSound1

        volume: root.__globalVolume
        muted: Qt.application.state === Qt.ApplicationInactive
        source: "qrc:/resources/sounds/fallonwood4.wav"
    }
    SoundEffect {
        id: fallSound2

        volume: root.__globalVolume
        muted: Qt.application.state === Qt.ApplicationInactive
        source: "qrc:/resources/sounds/fallonwood5.wav"
    }
    SoundEffect {
        id: fallSound3

        volume: root.__globalVolume
        muted: Qt.application.state === Qt.ApplicationInactive
        source: "qrc:/resources/sounds/fallonwood3.wav"
    }
    SoundEffect {
        id: drumhit

        volume: root.__globalVolume
        muted: Qt.application.state === Qt.ApplicationInactive
        source: "qrc:/resources/sounds/drumhit.wav"
    }
    SoundEffect {
        id: whoosh

        volume: root.__globalVolume
        muted: Qt.application.state === Qt.ApplicationInactive
        source: "qrc:/resources/sounds/whoosh.wav"
    }
    SoundEffect {
        id: buttonSound

        volume: root.__globalVolume
        muted: Qt.application.state === Qt.ApplicationInactive
        source: "qrc:/resources/sounds/buttons.wav"
    }
    SoundEffect {
        id: feedCatSound

        volume: root.__globalVolume
        muted: Qt.application.state === Qt.ApplicationInactive
        source: "qrc:/resources/sounds/feedcat.wav"
    }
    SoundEffect {
        id: feedTigerSound

        volume: root.__globalVolume
        muted: Qt.application.state === Qt.ApplicationInactive
        source: "qrc:/resources/sounds/feedtiger.wav"
    }
    MediaPlayer {
        id: menuSound

        property bool needPlay: Qt.application.state === Qt.ApplicationActive && root.menuSoundPlaying
        // open the file with FFmpeg only when it is first needed, not at startup
        property bool used: false

        loops: -1
        source: used ? "qrc:/resources/sounds/purring.ogg" : ""
        audioOutput: AudioOutput { volume: root.__globalVolume }
        onNeedPlayChanged: {
            if (needPlay) {
                menuSound.used = true;
                menuSound.play();
            }
            else if (root.menuSoundPlaying)
                menuSound.pause();
            else
                menuSound.stop();
        }
    }
    MediaPlayer {
        id: gameMusicSound

        property real realVolume: root.__globalVolume
        property bool needPlay: Qt.application.state === Qt.ApplicationActive && root.gameMusicPlaying
        property bool isLastPart: false
        property bool used: false
        property Connections connection: Connections {
            target: Logic

            function onSessionStartedChanged() {
                if (!Logic.sessionStarted) {
                    gameMusicSound.isLastPart = false;
                    gameMusicSound.loops = 1;
                }
            }
        }

        loops: 1
        source: !used ? ""
                      : !isLastPart ? "qrc:/resources/sounds/main1.ogg"
                                    : "qrc:/resources/sounds/main1loop.ogg"
        audioOutput: AudioOutput { volume: pauseMusic ? gameMusicSound.realVolume / 4 : gameMusicSound.realVolume }
        onNeedPlayChanged: {
            if (needPlay) {
                gameMusicSound.used = true;
                gameMusicSound.play();
            }
            else if (root.gameMusicPlaying)
                gameMusicSound.pause();
            else
                gameMusicSound.stop();
        }
        onPlayingChanged: {
            if (!gameMusicSound.playing && Logic.sessionStarted && !Logic.sessionPaused && needPlay) {
                loops = -1;
                isLastPart = true;
                play();
            }
        }
    }
}


