pragma Singleton

import QtQuick
import QtCore
import Singletons 1.0

// Achievements and leaderboards of the game services (the design sheet "Feed
// Your Cat — достижения и таблицы рекордов"). Keys are the ids from the sheet;
// GameServices maps them to the platform ids.
//
// Unlocks and progress are kept here too, so that whatever was earned while
// the player was not signed in is sent once they sign in. They are kept per
// Play Games player, so that switching the account on a shared device does
// not hand one player's progress to another:
// - signed in: the progress of that player;
// - not signed in: a separate "local" record, which is never given to a
//   player (it also holds the progress from before the update).
QtObject {
    id: root

    // Achievements unlocked by a value of the current game reaching the goal;
    // they are unlocked right away, during the game
    readonly property var gameGoals: [
        { key: "fed_game_1", value: "fedCat", goal: 1 },
        { key: "fed_game_25", value: "fedCat", goal: 25 },
        { key: "fed_game_50", value: "fedCat", goal: 50 },
        { key: "fed_game_100", value: "fedCat", goal: 100 },
        { key: "fed_game_200", value: "fedCat", goal: 200 },
        { key: "fed_game_300", value: "fedCat", goal: 300 },
        { key: "streak_10", value: "maxStreak", goal: 10 },
        { key: "streak_20", value: "maxStreak", goal: 20 },
        { key: "streak_30", value: "maxStreak", goal: 30 },
        { key: "tiger_fed", value: "tigersFed", goal: 1 },
        { key: "close_call", value: "closeCall", goal: 1 },
        // 100 s in a row with the timer blinking
        { key: "stingy", value: "maxLowTime", goal: 100000 }
    ]
    // a game with at least this many cats and no tiger fed, checked when it ends
    readonly property int cleanGameCats: 50

    // Incremental achievements over the player's counters, which start with the
    // update (see __newRecord).
    // Play allows at most 10 000 steps, so a step is `unit` of the counter;
    // the number of steps in Play Console must be goal / unit.
    readonly property var totalGoals: [
        { key: "fed_total_500", value: "fedCat", goal: 500, unit: 1 },
        { key: "fed_total_5000", value: "fedCat", goal: 5000, unit: 1 },
        { key: "fed_total_50000", value: "fedCat", goal: 50000, unit: 10 },
        { key: "games_10", value: "games", goal: 10, unit: 1 },
        { key: "games_100", value: "games", goal: 100, unit: 1 },
        { key: "games_500", value: "games", goal: 500, unit: 1 },
        // play time is in ms, a step is a minute
        { key: "time_1h", value: "time", goal: 3600000, unit: 60000 },
        { key: "time_10h", value: "time", goal: 36000000, unit: 60000 }
    ]

    // player id -> { unlocked: [keys], fedCat, time (ms), games, bestFedCat,
    // bestStreak }, stored as JSON in setting.players
    property var __players: ({})
    // the record the game counts to now: a player id or "local"
    property string __current: "local"

    function __newRecord() {
        return { unlocked: [], fedCat: 0, time: 0, games: 0, bestFedCat: 0, bestStreak: 0 };
    }

    function __record() {
        if (!__players[__current])
            __players[__current] = __newRecord();
        return __players[__current];
    }

    function __save() {
        setting.players = JSON.stringify(__players);
    }

    // count to the signed-in player, or to "local" without one
    function __usePlayer() {
        const id = GameServices.signedIn && GameServices.playerId ? GameServices.playerId
                                                                  : "local";
        if (id === __current)
            return;
        __current = id;
        __record();
        __save();
    }

    function isUnlocked(key) {
        return __record().unlocked.indexOf(key) >= 0;
    }

    function unlock(key) {
        if (isUnlocked(key))
            return;
        __record().unlocked.push(key);
        __save();
        GameServices.unlock(key);
    }

    function checkGame(session) {
        if (!session || session.isTestMode)
            return;
        for (const g of gameGoals) {
            if (!isUnlocked(g.key) && Number(session[g.value]) >= g.goal)
                unlock(g.key);
        }
    }

    function sendProgress() {
        for (const g of totalGoals) {
            const steps = Math.floor(__record()[g.value] / g.unit);
            GameServices.setProgress(g.key, steps, g.goal / g.unit);
        }
    }

    function sendTotals() {
        GameServices.submitScore("fed_cats_total", __record().fedCat);
        GameServices.submitScore("time_total", __record().time);
    }

    // everything earned so far, e.g. while the player was not signed in;
    // the platforms keep the best score and never lower the progress
    function sync() {
        const r = __record();
        for (const key of r.unlocked)
            GameServices.unlock(key);
        sendProgress();
        sendTotals();
        if (r.bestFedCat > 0)
            GameServices.submitScore("fed_cats_game", r.bestFedCat);
        if (r.bestStreak > 0)
            GameServices.submitScore("best_streak", r.bestStreak);
    }

    // The system screens need a signed-in player: without one, sign in first
    // and show the screen once that succeeds
    property var __pendingScreen: null

    function showLeaderboard(key) {
        __show(function() { GameServices.showLeaderboard(key || ""); });
    }

    function showAchievements() {
        __show(function() { GameServices.showAchievements(); });
    }

    function __show(screen) {
        if (GameServices.signedIn) {
            screen();
        } else {
            __pendingScreen = screen;
            GameServices.signIn();
        }
    }

    property Settings setting: Settings {
        category: "achievements"

        // see __players
        property string players: ""
        // the single record of the first test builds, moved into players
        property string unlocked: "[]"
        property int bestStreak: 0
    }

    property Connections __session: Connections {
        target: Logic.session
        ignoreUnknownSignals: true

        function onFedCatChanged() { root.checkGame(Logic.session); }
        function onMaxStreakChanged() { root.checkGame(Logic.session); }
        function onTigersFedChanged() { root.checkGame(Logic.session); }
        function onCloseCallChanged() { root.checkGame(Logic.session); }
        function onMaxLowTimeChanged() { root.checkGame(Logic.session); }
    }

    property Connections __logic: Connections {
        target: Logic

        function onGameFinished(session) {
            root.checkGame(session);
            if (session.fedCat >= root.cleanGameCats && session.tigersFed === 0)
                root.unlock("clean_game");
            const r = root.__record();
            r.games++;
            r.fedCat += session.fedCat;
            r.time += session.totalSessionTime;
            r.bestFedCat = Math.max(r.bestFedCat, session.fedCat);
            r.bestStreak = Math.max(r.bestStreak, session.maxStreak);
            root.__save();
            GameServices.submitScore("fed_cats_game", session.fedCat);
            GameServices.submitScore("best_streak", session.maxStreak);
            root.sendTotals();
            root.sendProgress();
        }
    }

    property Connections __services: Connections {
        target: GameServices

        function onSignedInChanged() {
            root.__usePlayer();
            if (!GameServices.signedIn)
                return;
            root.sync();
            if (root.__pendingScreen) {
                const screen = root.__pendingScreen;
                root.__pendingScreen = null;
                screen();
            }
        }
    }

    Component.onCompleted: {
        try {
            __players = setting.players ? JSON.parse(setting.players) : {};
        } catch (e) {
            __players = {};
        }
        if (!setting.players) {
            // first start with per-player progress: what was earned so far
            // (the device record and the first test builds' unlocks) stays
            // local
            const r = __newRecord();
            r.bestFedCat = Logic.topFedCat;
            r.bestStreak = setting.bestStreak;
            try {
                r.unlocked = JSON.parse(setting.unlocked);
            } catch (e) {
            }
            __players["local"] = r;
            __save();
        }
        __current = "local";
        __usePlayer();
        if (GameServices.signedIn)
            sync();
    }
}
