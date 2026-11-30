import QtQuick

import "../contents/ui" as Ui

Item {
    id: test

    // The applet's i18n() functions come from Plasma at runtime; this harness
    // runs under plain qml6, so it supplies English stand-ins.
    function i18n(text, arg1) {
        return arg1 === undefined ? text : String(text).replace("%1", arg1);
    }

    function i18np(singular, plural, count) {
        return String(count === 1 ? singular : plural).replace("%1", count);
    }

    property int failures: 0
    property int stage: 0
    readonly property string systemSound: "/usr/share/sounds/oxygen/stereo/message-new-instant.ogg"

    Ui.ClockEngine {
        id: engine
        systemSounds: [
            { path: "/usr/share/sounds/oxygen/stereo/message-new-instant.ogg", name: "Message new instant", group: "oxygen/stereo" }
        ]
    }

    function check(name, condition) {
        console.log((condition ? "PASS " : "FAIL ") + name);
        if (!condition) {
            test.failures += 1;
        }
    }

    function makeAlarm(hour, minute) {
        return {
            id: "test-alarm",
            hour: hour,
            minute: minute,
            enabled: true,
            label: "Test",
            days: [],
            sound: { kind: "system", path: test.systemSound, name: "Message new instant", repeat: 1, plays: 3, indefinite: false }
        };
    }

    function waitThenNext(ms) {
        stepTimer.interval = ms;
        stepTimer.restart();
    }

    Timer {
        id: stepTimer
        running: false
        onTriggered: test.advance()
    }

    Component.onCompleted: {
        // 1. system notification sound repeats at the chosen interval.
        engine.ringing = true;
        engine.startSound({ kind: "system", path: test.systemSound, name: "Message new instant", repeat: 0.5 });
        test.waitThenNext(2200);
    }

    function advance() {
        switch (test.stage) {
        case 0:
            test.check("system sound repeats (>=3 starts in 2.2s at 0.5s, got " + engine.playsDone + ")", engine.playsDone >= 3);
            test.check("ringing stays active for system sounds", engine.ringing === true);
            engine.stopRinging();
            test.check("stopRinging stops playback", engine.ringing === false);

            engine.startSound({ kind: "file", path: test.systemSound, name: "two plays", plays: 2, indefinite: false });
            engine.ringing = true;
            test.waitThenNext(4500);
            break;
        case 1:
            test.check("mp3-style file stops after its play count", engine.ringing === false);
            test.check("file played exactly twice (got " + engine.playsDone + ")", engine.playsDone === 2);

            engine.ringing = true;
            engine.startSound({ kind: "file", path: test.systemSound, name: "loop", plays: 2, indefinite: true });
            engine.ringing = true;
            test.waitThenNext(3500);
            break;
        case 2:
            test.check("indefinite file keeps ringing past its play count", engine.ringing === true);
            test.check("indefinite file repeated more than twice", engine.playsDone > 2);
            engine.stopRinging();

            engine.alarms = [test.makeAlarm(7, 0)];
            engine.startAlarmRing(engine.alarms[0]);
            test.check("alarm rings", engine.ringing === true);
            engine.snooze();
            test.check("snooze queues the alarm", engine.snoozes.length === 1);
            test.check("snooze stops the current ring", engine.ringing === false);

            engine.snoozes = [{ due: Date.now() - 10, alarm: engine.alarms[0] }];
            engine.tick();
            test.check("due snooze rings again", engine.ringing === true);
            engine.stopRinging();

            var now = new Date();
            now.setSeconds(0);
            engine.now = now;
            engine.fireLog = ({});
            engine.alarms = [test.makeAlarm(now.getHours(), now.getMinutes())];
            engine.checkAlarms();
            test.check("alarm fires at its scheduled time", engine.ringing === true);
            test.check("one-shot alarm disables itself after firing", engine.alarms[0].enabled === false);
            engine.stopRinging();

            engine.startTimer(1500);
            test.waitThenNext(2600);
            break;
        case 3:
            test.check("timer rings when it reaches zero", engine.ringing === true);
            test.check("timer ring uses the timer label", engine.ringKind === "timer");
            test.check("timer is no longer running", engine.timerRunning === false);
            engine.stopRinging();
            console.log("RESULT failures=" + test.failures);
            Qt.quit();
            break;
        }
        test.stage += 1;
    }
}
