import QtQuick
import QtQuick.Controls
import Singletons 1.0

import "pages" as Pages

StackView {
    id: root

    property QtObject storedGameArea
    property QtObject storedPause

    // Creating the game and pause pages takes ~250-500 ms on a phone, so they
    // are built in the background (incubated between frames) while the player
    // is on a page a game starts from, and only handed over on start.
    property var __gameIncubator: null
    property var __pauseIncubator: null
    property bool __startingGame: false

    function __prepareGame() {
        if (!__gameIncubator)
            __gameIncubator = gameComponent.incubateObject(root, { visible: false, active: false });
        if (!__pauseIncubator)
            __pauseIncubator = pauseComponent.incubateObject(root, { visible: false });
    }
    function __take(incubator) {
        if (incubator.status === Component.Loading)
            incubator.forceCompletion();
        return incubator.status === Component.Ready ? incubator.object : null;
    }

    function updatePage(page) {
        switch (page) {
        case "game":
            // pushing the pause page below the game passes through the
            // "pause" state; don't prepare the next game for that
            __startingGame = true;
            __prepareGame();
            let pausePage = __take(__pauseIncubator) || pauseComponent.createObject(root, { visible: false });
            let gameArea = __take(__gameIncubator) || gameComponent.createObject(root, { visible: false, active: false });
            __pauseIncubator = null;
            __gameIncubator = null;

            clear();
            // pages pushed as items are not destroyed by the StackView
            if (!!storedPause)
                storedPause.destroy();
            if (!!storedGameArea)
                storedGameArea.destroy();
            root.storedPause = pausePage;
            root.storedGameArea = gameArea;
            push(pausePage);
            push(gameArea);
            Logic.newGame(false);
            gameArea.active = true;
            __startingGame = false;
            break;
        case "testGame":
            clear();
            push(pauseComponent);
            push(gameComponent);
            Logic.newGame(true);
            break;
        case "continue":
            if (!!storedGameArea) {
                push(storedGameArea);
                Logic.resume();
            }
            break;
        case "rules":
            push(rulesComponent);
            break;
        case "score":
            replace(scoreComponent);
            break;
        case "settings":
            push(settingsComponent);
            break;
        }
    }

    initialItem: menuComponent

    states: [
        State {
            name: "mainMenu"
        },
        State {
            name: "settings"
        },
        State {
            name: "rules"
        },
        State {
            name: "game"
        },
        State {
            name: "score"
        },
        State {
            name: "pause"
        }
    ]

    state: !!currentItem && currentItem.pageName ? currentItem.pageName : ""

    onStateChanged: {
        if (!__startingGame && (state === "mainMenu" || state === "rules"
                                || state === "score" || state === "pause"))
            __prepareGame();
    }

    Keys.onBackPressed: {
        if (root.depth === 1 || root.state === "score") {
            event.accepted = false;
            return;
        }

        root.pop();
    }

    Binding {
        target: SoundManager

        property: "menuSoundPlaying"
        value: root.state === "mainMenu" || root.state === "rules" ||
               root.state === "settings" || root.state === "score"
    }
    Binding {
        target: SoundManager

        property: "gameMusicPlaying"
        value: root.state === "game" || root.state === "pause"
               || (root.state === "settings" && Logic.sessionStarted)
    }
    Connections {
        target: Logic

        function onGameOver(time, score) {
            updatePage("score")
        }
    }
    Component {
        id: menuComponent

        Pages.MainMenu {
            onStart: updatePage("rules")
            onStartTestMode: updatePage("testGame")
            onSettings: updatePage("settings")
        }
    }
    Component {
        id: settingsComponent

        Pages.Settings {}
    }
    Component {
        id: pauseComponent

        Pages.Pause {
            onContinueSig: updatePage("continue")
            onRestart: updatePage("game")
            onSettings: updatePage("settings")
            onVisibleChanged: if (visible) Logic.pause()
        }
    }
    Component {
        id: gameComponent

        Pages.GameArea {}
    }
    Component {
        id: scoreComponent

        Pages.Score {
            onRestart: updatePage("game")
            onSettings: updatePage("settings")
        }
    }
    Component {
        id: rulesComponent

        Pages.Rules {
            onRestart: updatePage("game")
            onSettings: updatePage("settings")
        }
    }
}
