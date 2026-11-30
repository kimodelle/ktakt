import QtQuick
import QtQuick.Window

import "../contents/ui" as Ui

Window {
    id: win
    width: 470
    height: 840
    visible: true
    color: "#1b1e20"
    title: "Clock preview"

    // The applet's i18n() functions come from Plasma at runtime; this harness
    // runs under plain qml6, so it supplies English stand-ins.
    function i18n(text, arg1) {
        return arg1 === undefined ? text : String(text).replace("%1", arg1);
    }

    function i18np(singular, plural, count) {
        return String(count === 1 ? singular : plural).replace("%1", count);
    }

    property var mock: ({})
    property int step: 0

    Item {
        id: mockStore
        function read(key) {
            return win.mock[key] !== undefined ? win.mock[key] : "";
        }
        function write(key, value) {
            var next = Object.assign({}, win.mock);
            next[key] = value;
            win.mock = next;
        }
    }

    Ui.ClockEngine {
        id: engine
        store: mockStore
    }

    Ui.ClockApp {
        id: app
        anchors.fill: parent
        engine: engine
    }

    function grab(name) {
        win.contentItem.grabToImage(function (result) {
            console.log("SHOT " + name + " saved=" + result.saveToFile("/tmp/plasma-clock-" + name + ".png"));
        });
    }

    function seed() {
        engine.systemSounds = [
            { path: "/usr/share/sounds/oxygen/stereo/message-new-instant.ogg", name: "Message new instant", group: "oxygen/stereo" },
            { path: "/usr/share/sounds/oxygen/stereo/message-attention.ogg", name: "Message attention", group: "oxygen/stereo" },
            { path: "/usr/share/sounds/oxygen/stereo/complete.ogg", name: "Complete", group: "oxygen/stereo" },
            { path: "/usr/share/sounds/oxygen/stereo/phone-incoming-call.ogg", name: "Phone Incoming Call", group: "oxygen/stereo" },
            { path: "/usr/share/sounds/freedesktop/stereo/bell.oga", name: "Bell", group: "freedesktop/stereo" },
            { path: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga", name: "Alarm clock elapsed", group: "freedesktop/stereo" }
        ];
        engine.alarms = [
            {
                id: "a1",
                hour: 6,
                minute: 30,
                enabled: true,
                label: "Wake up",
                days: [1, 2, 3, 4, 5],
                sound: { kind: "system", path: "/usr/share/sounds/oxygen/stereo/message-new-instant.ogg", name: "Message new instant", repeat: 1, plays: 3, indefinite: false }
            },
            {
                id: "a2",
                hour: 8,
                minute: 0,
                enabled: false,
                label: "",
                days: [],
                sound: { kind: "system", path: "/usr/share/sounds/oxygen/stereo/message-new-instant.ogg", name: "Message new instant", repeat: 1, plays: 3, indefinite: false }
            },
            {
                id: "a3",
                hour: 18,
                minute: 15,
                enabled: true,
                label: "Gym",
                days: [1, 3, 5],
                sound: { kind: "file", path: "/home/leftoid/Music/alarm.mp3", name: "alarm", repeat: 1, plays: 3, indefinite: true }
            }
        ];
        engine.worldClocks = [
            { city: "Tokyo", zone: "Asia/Tokyo" },
            { city: "London", zone: "Europe/London" }
        ];
        engine.timerSound = { kind: "system", path: "/usr/share/sounds/oxygen/stereo/complete.ogg", name: "Complete", repeat: 1, plays: 3, indefinite: false };
        engine.recentSounds = [
            { path: "/home/leftoid/Music/alarm.mp3", name: "alarm" },
            { path: "/home/leftoid/Videos/morning.mp4", name: "morning" }
        ];
    }

    function advance() {
        switch (win.step) {
        case 0:
            win.seed();
            break;
        case 1:
            win.grab("alarms");
            break;
        case 2:
            app.createAlarm();
            break;
        case 3:
            win.grab("editor");
            break;
        case 4:
            app.editor.showSound(0);
            break;
        case 5:
            win.grab("sound-system");
            break;
        case 6:
            app.editor.showSound(1);
            break;
        case 7:
            win.grab("sound-files");
            break;
        case 8:
            app.editor.closeSound();
            app.editor.close();
            app.currentTab = 2;
            break;
        case 9:
            win.grab("timer");
            break;
        case 10:
            app.currentTab = 3;
            break;
        case 11:
            win.grab("stopwatch");
            break;
        case 12:
            app.currentTab = 1;
            break;
        case 13:
            win.grab("clock");
            break;
        case 14:
            engine.startAlarmRing(engine.alarms[0]);
            break;
        case 15:
            win.grab("ringing");
            break;
        default:
            engine.stopRinging();
            Qt.quit();
            break;
        }
        win.step += 1;
    }

    Timer {
        interval: 900
        repeat: true
        running: win.step < 17
        onTriggered: win.advance()
    }
}
