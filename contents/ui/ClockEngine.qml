/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtMultimedia

import "util.js" as Util

/*
    Non-visual heart of the applet. It lives in the PlasmoidItem, not in the
    popup, so alarms, the countdown and the ringtone keep working while the
    popup is closed.
*/
Item {
    id: engine
    visible: false

    // Injected from main.qml: an object with read(key) / write(key, value).
    property var store: null
    property var systemSounds: []

    property var alarms: []
    property var recentSounds: []
    property var worldClocks: []
    // The first clock: its name, its time zone and whether it is shown.
    property string homeCity: "Berlin"
    property string homeZone: "Europe/Berlin"
    property bool homeVisible: true
    // The desktop widget face can follow the first clock or show its own city.
    property string frontCity: ""
    property string frontZone: ""
    readonly property string faceCity: frontCity.length > 0 ? frontCity : homeCity
    readonly property string faceZone: frontZone.length > 0 ? frontZone : homeZone
    property var timerSound: ({})
    property int snoozeMinutes: 10
    property int ringVolume: 100
    // "system", "12" or "24"; bound from the applet configuration.
    property string timeFormat: "system"

    property var now: new Date()

    property bool ringing: false
    property string ringKind: ""
    property string ringTitle: ""
    property string ringSubtitle: ""
    property var ringAlarm: null
    property int ringSnoozeMinutes: 10
    property var snoozes: []
    property var fireLog: ({})

    // Independent countdown timers, each with an optional label. "single"
    // starts a new timer in place of the old one, like the original design.
    property string timerMode: "multiple"
    property var timers: []
    property string ringTimerLabel: ""

    readonly property int runningTimerCount: {
        var list = timers || [];
        var count = 0;
        for (var i = 0; i < list.length; ++i) {
            if (list[i].running) {
                count += 1;
            }
        }
        return count;
    }
    readonly property bool timerRunning: runningTimerCount > 0
    // The smallest remaining time, so the panel tooltip can show one timer.
    readonly property double timerRemainingMs: {
        var list = timers || [];
        var at = now.getTime();
        var best = -1;
        for (var i = 0; i < list.length; ++i) {
            var timer = list[i];
            var left = timer.running ? Math.max(0, Number(timer.endAt) - at) : Math.max(0, Number(timer.remainingMs) || 0);
            if (left <= 0) {
                continue;
            }
            if (best < 0 || left < best) {
                best = left;
            }
        }
        return best < 0 ? 0 : best;
    }

    // Three independent stopwatches, persisted together as stopwatchJson.
    property var stopwatches: [
        { running: false, baseMs: 0, startedAt: 0, laps: [] },
        { running: false, baseMs: 0, startedAt: 0, laps: [] },
        { running: false, baseMs: 0, startedAt: 0, laps: [] }
    ]
    property var stopwatchElapsed: [0, 0, 0]

    property var ringSound: ({})
    property int playsDone: 0
    property bool previewing: false

    signal alarmRang()
    signal timerCompleted()

    readonly property var sortedAlarms: {
        var list = (alarms || []).slice(0);
        list.sort(function (a, b) {
            return (a.hour * 60 + a.minute) - (b.hour * 60 + b.minute);
        });
        return list;
    }
    readonly property string nextAlarmText: Util.nextAlarmText(sortedAlarms, now)
    readonly property bool hasSystemSounds: (systemSounds || []).length > 0
    readonly property bool anyStopwatchRunning: {
        var list = stopwatches || [];
        for (var i = 0; i < list.length; ++i) {
            if (list[i].running) {
                return true;
            }
        }
        return false;
    }

    Component.onCompleted: {
        Util.setTimeFormat(timeFormat);
        engine.load();
    }

    onTimeFormatChanged: Util.setTimeFormat(timeFormat)

    onSystemSoundsChanged: {
        if (systemSounds.length === 0) {
            return;
        }
        if (!timerSound || !timerSound.path) {
            timerSound = defaultSound();
        }
        var missing = false;
        for (var i = 0; i < alarms.length; ++i) {
            if (!alarms[i].sound || !alarms[i].sound.path) {
                missing = true;
                break;
            }
        }
        if (missing) {
            var fallback = defaultSound();
            var next = [];
            for (var j = 0; j < alarms.length; ++j) {
                var alarm = alarms[j];
                if (!alarm.sound || !alarm.sound.path) {
                    var copy = Util.clone(alarm);
                    copy.sound = fallback;
                    next.push(copy);
                } else {
                    next.push(alarm);
                }
            }
            alarms = next;
            persistAlarms();
        }
    }

    // ---------------------------------------------------------------- clock

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: engine.tick()
    }

    Timer {
        interval: 50
        repeat: true
        running: engine.anyStopwatchRunning
        onTriggered: engine.refreshStopwatches()
    }

    function tick() {
        now = new Date();
        checkTimers();
        checkSnoozes();
        checkAlarms();
    }

    // --------------------------------------------------------------- alarms

    function newAlarmId() {
        return "alarm-" + Date.now() + "-" + Math.floor(Math.random() * 10000);
    }

    function defaultSound() {
        var sounds = systemSounds || [];
        if (sounds.length === 0) {
            return { kind: "system", path: "", name: "", repeat: 1, plays: 3, indefinite: false };
        }
        var preferred = ["message-new-instant", "bell", "complete", "message-attention", "dialog-information", "alarm-clock-elapsed"];
        var match = null;
        for (var i = 0; i < preferred.length && !match; ++i) {
            for (var j = 0; j < sounds.length; ++j) {
                if (String(sounds[j].path).toLowerCase().indexOf(preferred[i]) >= 0) {
                    match = sounds[j];
                    break;
                }
            }
        }
        if (!match) {
            match = sounds[0];
        }
        return { kind: "system", path: match.path, name: match.name, repeat: 1, plays: 3, indefinite: false };
    }

    function newAlarm() {
        var date = new Date();
        var hour = (date.getHours() + 1) % 24;
        return {
            id: newAlarmId(),
            hour: hour,
            minute: 0,
            enabled: true,
            label: "",
            days: [],
            sound: defaultSound()
        };
    }

    function saveAlarm(alarm) {
        var next = [];
        var found = false;
        for (var i = 0; i < alarms.length; ++i) {
            if (alarms[i].id === alarm.id) {
                next.push(Util.clone(alarm));
                found = true;
            } else {
                next.push(alarms[i]);
            }
        }
        if (!found) {
            next.push(Util.clone(alarm));
        }
        alarms = next;
        persistAlarms();
    }

    function removeAlarm(id) {
        var next = [];
        for (var i = 0; i < alarms.length; ++i) {
            if (alarms[i].id !== id) {
                next.push(alarms[i]);
            }
        }
        alarms = next;
        persistAlarms();
    }

    function toggleAlarm(id, enabled) {
        var next = [];
        for (var i = 0; i < alarms.length; ++i) {
            var alarm = alarms[i];
            if (alarm.id === id) {
                var copy = Util.clone(alarm);
                copy.enabled = enabled;
                next.push(copy);
            } else {
                next.push(alarm);
            }
        }
        alarms = next;
        persistAlarms();
    }

    function setSnoozeMinutes(minutes) {
        snoozeMinutes = Math.max(1, Math.round(minutes));
        if (store) {
            store.write("snoozeMinutes", snoozeMinutes);
        }
    }

    // Re-reads the settings the Configure dialog writes to the applet config.
    function refreshSettings() {
        if (!store) {
            return;
        }
        var snooze = Number(store.read("snoozeMinutes"));
        if (snooze >= 1) {
            snoozeMinutes = Math.round(snooze);
        }
        var storedVolume = store.read("ringVolume");
        if (storedVolume !== "" && storedVolume !== null && storedVolume !== undefined) {
            var volume = Number(storedVolume);
            if (!isNaN(volume)) {
                ringVolume = Math.max(0, Math.min(100, Math.round(volume)));
            }
        }
    }

    function checkAlarms() {
        if (ringing) {
            return;
        }
        var date = now;
        var dayKey = date.getFullYear() + "-" + date.getMonth() + "-" + date.getDate();
        for (var i = 0; i < alarms.length; ++i) {
            var alarm = alarms[i];
            if (!alarm.enabled) {
                continue;
            }
            if (alarm.hour !== date.getHours() || alarm.minute !== date.getMinutes()) {
                continue;
            }
            if (alarm.days && alarm.days.length > 0 && alarm.days.indexOf(date.getDay()) < 0) {
                continue;
            }
            var key = alarm.id + "@" + dayKey + "@" + alarm.hour + ":" + alarm.minute;
            if (fireLog[key]) {
                continue;
            }
            fireLog[key] = true;
            if (!alarm.days || alarm.days.length === 0) {
                // A one-shot alarm switches itself off once it rings.
                toggleAlarm(alarm.id, false);
            }
            startAlarmRing(alarm);
            break;
        }
    }

    function startAlarmRing(alarm) {
        ringKind = "alarm";
        ringAlarm = Util.clone(alarm);
        ringSnoozeMinutes = snoozeMinutes;
        ringTitle = Util.formatClock(alarm.hour, alarm.minute) + (Util.is24Hour() ? "" : " " + Util.meridiem(alarm.hour));
        ringSubtitle = alarm.label && alarm.label.length > 0 ? alarm.label : i18n("Alarm");
        startSound(alarm.sound);
        ringing = true;
        alarmRang();
    }

    function ringTimer(timer) {
        ringKind = "timer";
        ringAlarm = null;
        ringSnoozeMinutes = 5;
        ringTimerLabel = timer && timer.label ? String(timer.label) : "";
        ringTitle = ringTimerLabel.length > 0 ? ringTimerLabel : i18n("Timer");
        ringSubtitle = "";
        startSound(timerSound);
        ringing = true;
        timerCompleted();
    }

    function checkSnoozes() {
        if (snoozes.length === 0) {
            return;
        }
        var due = [];
        var waiting = [];
        for (var i = 0; i < snoozes.length; ++i) {
            if (snoozes[i].due <= now.getTime()) {
                due.push(snoozes[i]);
            } else {
                waiting.push(snoozes[i]);
            }
        }
        if (due.length === 0) {
            return;
        }
        snoozes = waiting;
        if (!ringing) {
            startAlarmRing(due[0].alarm);
        }
    }

    function stopRinging() {
        repeatTimer.stop();
        nextPlayTimer.stop();
        ringer.stop();
        ringing = false;
        previewing = false;
        ringKind = "";
        ringTitle = "";
        ringSubtitle = "";
        ringTimerLabel = "";
        ringAlarm = null;
        ringSound = ({});
    }

    function snooze() {
        if (ringKind === "alarm" && ringAlarm) {
            snoozes = snoozes.concat([{ due: Date.now() + ringSnoozeMinutes * 60000, alarm: ringAlarm }]);
        } else if (ringKind === "timer") {
            addTimer(5 * 60000, ringTimerLabel);
        }
        stopRinging();
    }

    // ---------------------------------------------------------------- timer

    function newTimerId() {
        return "timer-" + Date.now() + "-" + Math.floor(Math.random() * 10000);
    }

    function emptyTimer() {
        return { id: newTimerId(), label: "", running: false, totalMs: 0, remainingMs: 0, endAt: 0 };
    }

    function timerAt(index) {
        var list = timers || [];
        return list[index] || emptyTimer();
    }

    function timerLeftAt(timer, at) {
        if (!timer) {
            return 0;
        }
        if (timer.running) {
            return Math.max(0, Number(timer.endAt) - at);
        }
        return Math.max(0, Number(timer.remainingMs) || 0);
    }

    function addTimer(ms, label) {
        if (!(ms > 0)) {
            return null;
        }
        var timer = {
            id: newTimerId(),
            label: label || "",
            running: true,
            totalMs: ms,
            remainingMs: ms,
            endAt: Date.now() + ms
        };
        if (timerMode === "single") {
            timers = [timer];
        } else {
            timers = (timers || []).slice(0).concat([timer]);
        }
        persistTimers();
        return timer.id;
    }

    function updateTimerAt(index, changes) {
        var list = (timers || []).slice(0);
        if (index < 0 || index >= list.length) {
            return;
        }
        var timer = Util.clone(list[index]);
        for (var key in changes) {
            timer[key] = changes[key];
        }
        list[index] = timer;
        timers = list;
        persistTimers();
    }

    function removeTimerAt(index) {
        var list = (timers || []).slice(0);
        if (index < 0 || index >= list.length) {
            return;
        }
        list.splice(index, 1);
        timers = list;
        persistTimers();
    }

    function clearTimers() {
        timers = [];
        persistTimers();
        if (ringKind === "timer") {
            stopRinging();
        }
    }

    function setTimerLabelAt(index, label) {
        var timer = timerAt(index);
        if (timer.label === label) {
            return;
        }
        updateTimerAt(index, { label: label || "" });
    }

    function pauseTimerAt(index) {
        var timer = timerAt(index);
        if (!timer.running) {
            return;
        }
        updateTimerAt(index, {
            running: false,
            endAt: 0,
            remainingMs: Math.max(0, Number(timer.endAt) - Date.now())
        });
    }

    function resumeTimerAt(index) {
        var timer = timerAt(index);
        var left = timerLeftAt(timer, Date.now());
        if (timer.running || left <= 0) {
            return;
        }
        updateTimerAt(index, { running: true, remainingMs: left, endAt: Date.now() + left });
    }

    function resetTimerAt(index) {
        var timer = timerAt(index);
        updateTimerAt(index, {
            running: false,
            endAt: 0,
            remainingMs: Number(timer.totalMs) || 0
        });
    }

    function addTimerMinuteAt(index) {
        var timer = timerAt(index);
        var left = timerLeftAt(timer, Date.now()) + 60000;
        var patch = { totalMs: (Number(timer.totalMs) || 0) + 60000, remainingMs: left };
        if (timer.running) {
            patch.endAt = Date.now() + left;
        }
        updateTimerAt(index, patch);
    }

    function checkTimers() {
        if (ringing) {
            return;
        }
        var list = timers || [];
        var at = now.getTime();
        for (var i = 0; i < list.length; ++i) {
            if (!list[i].running || Number(list[i].endAt) > at) {
                continue;
            }
            var finished = Util.clone(list[i]);
            removeTimerAt(i);
            ringTimer(finished);
            break;
        }
    }

    // Kept for callers that start a single unnamed timer.
    function startTimer(ms) {
        return addTimer(ms, "");
    }

    function setTimerSound(config) {
        timerSound = Util.clone(config);
        if (store) {
            store.write("timerSoundJson", JSON.stringify(timerSound));
        }
    }

    // The Timer settings page writes the same key; keep the running engine in
    // step without restarting the applet.
    function reloadTimerSound() {
        if (!store) {
            return;
        }
        try {
            var stored = JSON.parse(store.read("timerSoundJson") || "null");
            if (stored && stored.path) {
                timerSound = stored;
            } else {
                timerSound = defaultSound();
            }
        } catch (e) {
            timerSound = defaultSound();
        }
    }

    // ------------------------------------------------------------ stopwatch

    readonly property int stopwatchCount: 3

    function emptyStopwatch() {
        return { label: "", running: false, baseMs: 0, startedAt: 0, laps: [] };
    }

    function stopwatchAt(index) {
        var list = stopwatches || [];
        return list[index] || emptyStopwatch();
    }

    function refreshStopwatches() {
        var list = stopwatches || [];
        var elapsed = [];
        for (var i = 0; i < stopwatchCount; ++i) {
            var state = list[i] || emptyStopwatch();
            elapsed.push(state.running ? state.baseMs + (Date.now() - state.startedAt) : state.baseMs);
        }
        stopwatchElapsed = elapsed;
    }

    function setStopwatch(index, state) {
        var list = (stopwatches || []).slice(0);
        for (var i = 0; i < stopwatchCount; ++i) {
            if (!list[i]) {
                list[i] = emptyStopwatch();
            }
        }
        list[index] = state;
        stopwatches = list;
        refreshStopwatches();
        persistStopwatches();
    }

    function startStopwatch(index) {
        var state = Util.clone(stopwatchAt(index));
        if (state.running) {
            return;
        }
        state.startedAt = Date.now();
        state.running = true;
        setStopwatch(index, state);
    }

    function pauseStopwatch(index) {
        var state = Util.clone(stopwatchAt(index));
        if (!state.running) {
            return;
        }
        state.baseMs += Date.now() - state.startedAt;
        state.startedAt = 0;
        state.running = false;
        setStopwatch(index, state);
    }

    function resetStopwatch(index) {
        var state = emptyStopwatch();
        state.label = stopwatchAt(index).label || "";
        setStopwatch(index, state);
    }

    function setStopwatchLabel(index, label) {
        var state = Util.clone(stopwatchAt(index));
        state.label = label || "";
        setStopwatch(index, state);
    }

    function lapStopwatch(index) {
        var state = Util.clone(stopwatchAt(index));
        if (!state.running) {
            return;
        }
        var elapsed = state.baseMs + (Date.now() - state.startedAt);
        var previous = state.laps.length > 0 ? state.laps[state.laps.length - 1].total : 0;
        state.laps.push({ total: elapsed, split: elapsed - previous });
        setStopwatch(index, state);
    }

    // -------------------------------------------------------- world clocks

    function addWorldClock(city) {
        var list = (worldClocks || []).slice(0);
        for (var i = 0; i < list.length; ++i) {
            if (list[i].zone === city.zone) {
                return;
            }
        }
        list.push({ city: city.city, zone: city.zone });
        worldClocks = list;
        persistWorldClocks();
    }

    function removeWorldClock(zone) {
        var list = [];
        for (var i = 0; i < worldClocks.length; ++i) {
            if (worldClocks[i].zone !== zone) {
                list.push(worldClocks[i]);
            }
        }
        worldClocks = list;
        persistWorldClocks();
    }

    function renameWorldClock(zone, city) {
        var name = String(city || "").trim();
        if (name.length === 0) {
            return;
        }
        var list = [];
        for (var i = 0; i < worldClocks.length; ++i) {
            var entry = worldClocks[i];
            if (entry.zone === zone) {
                list.push({ city: name, zone: entry.zone });
            } else {
                list.push(entry);
            }
        }
        worldClocks = list;
        persistWorldClocks();
    }

    function moveWorldClock(zone, delta) {
        var list = (worldClocks || []).slice(0);
        var from = -1;
        for (var i = 0; i < list.length; ++i) {
            if (list[i].zone === zone) {
                from = i;
                break;
            }
        }
        var to = from + delta;
        if (from < 0 || to < 0 || to >= list.length) {
            return;
        }
        var entry = list.splice(from, 1)[0];
        list.splice(to, 0, entry);
        worldClocks = list;
        persistWorldClocks();
    }

    function setHomeCity(city, zone) {
        var name = String(city || "").trim();
        if (name.length === 0) {
            return;
        }
        homeCity = name;
        if (store) {
            store.write("homeCity", name);
        }
        var zoneName = String(zone || "").trim();
        if (zoneName.length > 0) {
            homeZone = zoneName;
            if (store) {
                store.write("homeZone", zoneName);
            }
        }
    }

    function setHomeVisible(visible) {
        homeVisible = visible === true;
        if (store) {
            store.write("homeVisible", homeVisible);
        }
    }

    // --------------------------------------------------------------- sounds

    SystemSoundScanner {
        id: nativeSounds
        onUpdated: function (list) {
            if (list.length > 0) {
                engine.systemSounds = list;
            }
        }
    }

    function normalizeSound(config) {
        var fallback = defaultSound();
        var out = {
            kind: "system",
            path: fallback.path,
            name: fallback.name,
            repeat: 1,
            plays: 3,
            indefinite: false
        };
        if (!config) {
            return out;
        }
        if (config.kind === "file") {
            out.kind = "file";
            out.indefinite = config.indefinite === true;
            out.plays = Math.max(1, Math.round(Number(config.plays) || 1));
        } else {
            out.repeat = Math.max(0.2, Number(config.repeat) || 1);
        }
        if (config.path) {
            out.path = config.path;
            out.name = config.name || Util.prettyName(config.path);
        }
        return out;
    }

    function startSound(config) {
        repeatTimer.stop();
        nextPlayTimer.stop();
        ringer.stop();
        ringSound = normalizeSound(config);
        playsDone = 0;
        if (!ringSound.path) {
            return;
        }
        playSoundOnce();
        if (ringSound.kind === "system") {
            repeatTimer.interval = Math.max(200, ringSound.repeat * 1000);
            repeatTimer.start();
        }
    }

    function playSoundOnce() {
        if (!ringSound || !ringSound.path) {
            return;
        }
        playsDone += 1;
        var url = Util.toFileUrl(ringSound.path);
        if (String(ringer.source) !== url) {
            ringer.source = url;
        }
        ringer.position = 0;
        ringer.play();
    }

    function restartSound() {
        if (!ringing || !ringSound.path) {
            return;
        }
        if (ringSound.kind === "system") {
            playsDone += 1;
        }
        ringer.stop();
        ringer.position = 0;
        ringer.play();
    }

    function previewSound(config) {
        previewing = false;
        repeatTimer.stop();
        nextPlayTimer.stop();
        ringer.stop();
        ringSound = normalizeSound(config);
        playsDone = 0;
        previewing = true;
        playSoundOnce();
    }

    function stopPreview() {
        previewing = false;
        repeatTimer.stop();
        nextPlayTimer.stop();
        ringer.stop();
        ringSound = ({});
    }

    function addRecentSound(entry) {
        if (!entry || !entry.path) {
            return;
        }
        var list = [entry];
        for (var i = 0; i < recentSounds.length; ++i) {
            if (recentSounds[i].path !== entry.path && list.length < 8) {
                list.push(recentSounds[i]);
            }
        }
        recentSounds = list;
        persistSounds();
    }

    MediaPlayer {
        id: ringer
        audioOutput: AudioOutput {
            volume: Math.max(0, Math.min(1, engine.ringVolume / 100))
        }
        onMediaStatusChanged: {
            if (ringer.mediaStatus !== MediaPlayer.EndOfMedia) {
                return;
            }
            if (engine.previewing) {
                engine.stopPreview();
                return;
            }
            if (!engine.ringing) {
                return;
            }
            if (engine.ringSound.kind === "system") {
                // The repeat timer restarts the notification sound.
                return;
            }
            var wanted = Math.max(1, Math.round(Number(engine.ringSound.plays) || 1));
            if (engine.ringSound.indefinite || engine.playsDone < wanted) {
                nextPlayTimer.restart();
            } else {
                // The file has played its configured number of times.
                engine.stopRinging();
            }
        }
    }

    Timer {
        id: repeatTimer
        repeat: true
        onTriggered: engine.restartSound()
    }

    Timer {
        id: nextPlayTimer
        repeat: false
        interval: 150
        onTriggered: engine.playSoundOnce()
    }

    // ---------------------------------------------------------- persistence

    function load() {
        if (store) {
            try {
                var storedAlarms = JSON.parse(store.read("alarmsJson") || "[]");
                if (storedAlarms instanceof Array) {
                    alarms = storedAlarms;
                }
            } catch (e) {
                alarms = [];
            }
            try {
                var storedSounds = JSON.parse(store.read("recentSoundsJson") || "[]");
                if (storedSounds instanceof Array) {
                    recentSounds = storedSounds;
                }
            } catch (e) {
                recentSounds = [];
            }
            try {
                var storedClocks = JSON.parse(store.read("worldClocksJson") || "[]");
                if (storedClocks instanceof Array) {
                    worldClocks = storedClocks;
                }
            } catch (e) {
                worldClocks = [];
            }
            var storedHomeCity = store.read("homeCity");
            if (storedHomeCity !== "" && storedHomeCity !== null && storedHomeCity !== undefined) {
                homeCity = String(storedHomeCity);
            }
            var storedHomeZone = store.read("homeZone");
            if (storedHomeZone !== "" && storedHomeZone !== null && storedHomeZone !== undefined) {
                homeZone = String(storedHomeZone);
            }
            var storedHomeVisible = store.read("homeVisible");
            if (typeof storedHomeVisible === "boolean") {
                homeVisible = storedHomeVisible;
            }
            try {
                var storedSound = JSON.parse(store.read("timerSoundJson") || "null");
                if (storedSound && storedSound.path) {
                    timerSound = storedSound;
                }
            } catch (e) {
                timerSound = ({});
            }
            refreshSettings();
            try {
                var storedTimers = JSON.parse(store.read("timersJson") || "null");
                if (storedTimers instanceof Array) {
                    var loadedTimers = [];
                    for (var t = 0; t < storedTimers.length; ++t) {
                        var savedTimer = storedTimers[t];
                        if (!savedTimer || typeof savedTimer !== "object") {
                            continue;
                        }
                        var timerTotal = Number(savedTimer.totalMs) || 0;
                        if (timerTotal <= 0) {
                            continue;
                        }
                        var timerRunningState = savedTimer.running === true;
                        var timerEndAt = Number(savedTimer.endAt) || 0;
                        var timerRemaining = Number(savedTimer.remainingMs);
                        if (!(timerRemaining >= 0)) {
                            timerRemaining = timerTotal;
                        }
                        if (timerRunningState) {
                            timerRemaining = Math.max(0, timerEndAt - Date.now());
                        }
                        loadedTimers.push({
                            id: savedTimer.id || newTimerId(),
                            label: savedTimer.label || "",
                            running: timerRunningState,
                            totalMs: timerTotal,
                            remainingMs: timerRemaining,
                            endAt: timerRunningState ? timerEndAt : 0
                        });
                    }
                    timers = loadedTimers;
                } else {
                    // Older versions stored a single timer under timerStateJson.
                    var state = JSON.parse(store.read("timerStateJson") || "null");
                    if (state && state.totalMs > 0) {
                        var singleRunning = state.running === true && Number(state.endAt) > Date.now();
                        var singleLeft = singleRunning ? Number(state.endAt) - Date.now() : Math.max(0, Number(state.remainingMs) || 0);
                        timers = [{
                            id: newTimerId(),
                            label: "",
                            running: singleRunning,
                            totalMs: Number(state.totalMs),
                            remainingMs: singleLeft,
                            endAt: singleRunning ? Number(state.endAt) : 0
                        }];
                    }
                }
            } catch (e) {
            }
            try {
                var storedStopwatches = JSON.parse(store.read("stopwatchJson") || "null");
                if (storedStopwatches instanceof Array) {
                    var loaded = [];
                    for (var w = 0; w < 3; ++w) {
                        var saved = storedStopwatches[w];
                        if (saved && typeof saved === "object") {
                            loaded.push({
                                label: saved.label || "",
                                running: saved.running === true,
                                baseMs: Number(saved.baseMs) || 0,
                                startedAt: Number(saved.startedAt) || 0,
                                laps: saved.laps instanceof Array ? saved.laps : []
                            });
                        } else {
                            loaded.push(emptyStopwatch());
                        }
                    }
                    stopwatches = loaded;
                    refreshStopwatches();
                }
            } catch (e) {
            }
        }
        if (!timerSound || !timerSound.path) {
            timerSound = defaultSound();
        }
        for (var i = 0; i < alarms.length; ++i) {
            if (!alarms[i].sound || !alarms[i].sound.path) {
                var copy = Util.clone(alarms[i]);
                copy.sound = defaultSound();
                alarms[i] = copy;
            }
        }
    }

    function persistAlarms() {
        if (store) {
            store.write("alarmsJson", JSON.stringify(alarms));
        }
    }

    function persistSounds() {
        if (store) {
            store.write("recentSoundsJson", JSON.stringify(recentSounds));
        }
    }

    function persistWorldClocks() {
        if (store) {
            store.write("worldClocksJson", JSON.stringify(worldClocks));
        }
    }

    function persistTimers() {
        if (store) {
            store.write("timersJson", JSON.stringify(timers));
        }
    }

    function persistStopwatches() {
        if (store) {
            store.write("stopwatchJson", JSON.stringify(stopwatches));
        }
    }
}
