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
    // A short sound effect. On Android it plays through SoundPool (see
    // sfxpool.h: SoundEffect.play() stalls the UI thread there); elsewhere
    // it is a plain SoundEffect.
    component Effect: SoundEffect {
        property url file
        readonly property int poolId: Sfx.available ? Sfx.load(file) : -1

        volume: root.__globalVolume
        muted: Qt.application.state === Qt.ApplicationInactive
        source: Sfx.available ? "" : file

        // restart: stop a still playing SoundEffect first (stop() only when
        // needed: on Android it can recreate the output stream)
        function fire(restart, gain) {
            // at zero volume don't play at all: a silent play() still costs a
            // stream restart (the keep-alive below is off then)
            if (root.__globalVolume === 0)
                return;
            const v = (gain === undefined ? 1 : gain) * root.__globalVolume;
            if (Sfx.available) {
                if (Qt.application.state === Qt.ApplicationActive)
                    Sfx.play(poolId, v);
                return;
            }
            if (gain !== undefined)
                volume = v;
            if (restart && playing)
                stop();
            play();
        }
    }

    property list<Effect> dropCoinSounds: [
        Effect { file: "qrc:/resources/sounds/dropcoin5.wav" },
        Effect { file: "qrc:/resources/sounds/dropcoin2.wav" },
        Effect { file: "qrc:/resources/sounds/dropcoin5.wav" },
        Effect { file: "qrc:/resources/sounds/dropcoin3.wav" },
        Effect { file: "qrc:/resources/sounds/dropcoin4.wav" },
        Effect { file: "qrc:/resources/sounds/dropcoin5.wav" },
        Effect { file: "qrc:/resources/sounds/dropcoin1.wav" }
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
            let effect = dropCoinSounds[(startPos + index + t) % dropCoinSounds.length];
            // SoundPool mixes overlapping sounds itself
            if (Sfx.available || !effect.playing || t > dropCoinSounds.length) {
                effect.fire(true, Math.min(1, weight / 0.3));
                return;
            }
        }
    }
    function updateVolume(volume) {
        Qt.callLater(__updateVolume, volume)
    }
    function __updateVolume(volume) {
        __globalVolume = volume;
    }
    function buttonClickPlay() {
        buttonSound.fire(true);
    }
    function feedCatPlay() {
        feedCatSound.fire(true);
    }
    function feedTigerPlay() {
        feedTigerSound.fire(true);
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
        player.fire(false);
    }
    function whooshPlay() {
        whoosh.fire(true);
    }
    function drumhitPlay() {
        drumhit.fire(true);
    }
    function hungryPlay() {
        hungrySound.fire(true);
    }

    // Qt suspends the audio stream once no effect is playing, and resuming it
    // on the next play() blocks the UI thread for ~80 ms on Android (a fresh
    // AAudio stream). A silent looping effect keeps the stream running while
    // the app is in the foreground, so play() only queues the sample.
    // Not needed when the effects go through SoundPool.
    SoundEffect {
        id: keepAlive

        readonly property bool needed: !Sfx.available
                                        && Qt.application.state === Qt.ApplicationActive
                                        && root.__globalVolume > 0

        loops: SoundEffect.Infinite
        source: Sfx.available ? "" : "qrc:/resources/sounds/silence.wav"
        onNeededChanged: needed ? play() : stop()
        onStatusChanged: if (status === SoundEffect.Ready && needed) play()
    }
    Effect { id: hungrySound; file: "qrc:/resources/sounds/hungry.wav" }
    Effect { id: fallSound1; file: "qrc:/resources/sounds/fallonwood4.wav" }
    Effect { id: fallSound2; file: "qrc:/resources/sounds/fallonwood5.wav" }
    Effect { id: fallSound3; file: "qrc:/resources/sounds/fallonwood3.wav" }
    Effect { id: drumhit; file: "qrc:/resources/sounds/drumhit.wav" }
    Effect { id: whoosh; file: "qrc:/resources/sounds/whoosh.wav" }
    Effect { id: buttonSound; file: "qrc:/resources/sounds/buttons.wav" }
    Effect { id: feedCatSound; file: "qrc:/resources/sounds/feedcat.wav" }
    Effect { id: feedTigerSound; file: "qrc:/resources/sounds/feedtiger.wav" }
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


