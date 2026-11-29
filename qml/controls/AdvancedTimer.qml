import QtQuick

// A pausable countdown timer.
//
// - triggered() is emitted exactly once per countdown (once per period when
//   repeat is true).
// - Only timers with `ticking: true` wake up every `delta` ms, update timeLeft
//   and emit tick(); all others wait for the whole remaining time in one go and
//   account for elapsed time when paused.
QtObject {
    id: root

    property int interval: 0
    property int timeLeft: 0
    property int delta: 100
    property bool ticking: false
    property bool repeat: false
    property bool paused: false
    readonly property bool running: timer.running

    signal tick(time: int)
    signal triggered()

    function start() {
        if (timer.running)
            return;
        restart();
    }
    function restart() {
        paused = false;
        timeLeft = interval;
        __arm();
    }
    function stop() {
        paused = false;
        timer.stop();
        timeLeft = 0;
    }
    function pause() {
        if (!timer.running)
            return;
        if (!ticking) {
            const elapsed = Math.min(Date.now() - __armedAt, __step);
            timeLeft = Math.max(0, timeLeft - elapsed);
        }
        timer.stop();
        paused = true;
    }
    function resume() {
        if (!paused)
            return;
        paused = false;
        __arm();
    }

    property double __armedAt: 0
    property int __step: 0

    function __arm() {
        timer.stop();
        if (timeLeft <= 0) {
            __finish();
            return;
        }
        __step = ticking ? Math.min(timeLeft, delta) : timeLeft;
        __armedAt = Date.now();
        timer.interval = __step;
        timer.start();
    }
    function __finish() {
        timeLeft = 0;
        if (repeat) {
            timeLeft = interval;
            if (timeLeft > 0) {
                __step = ticking ? Math.min(timeLeft, delta) : timeLeft;
                __armedAt = Date.now();
                timer.interval = __step;
                timer.start();
            }
        }
        root.triggered();
    }

    property Timer __timer: Timer {
        id: timer

        repeat: false

        onTriggered: {
            const step = root.__step;
            if (root.ticking)
                root.tick(step);
            root.timeLeft = Math.max(0, root.timeLeft - step);
            if (root.timeLeft > 0)
                root.__arm();
            else
                root.__finish();
        }
    }
}
