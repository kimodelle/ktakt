/*
    SPDX-FileCopyrightText: 2026 jBot
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support

import "util.js" as Util

PlasmoidItem {
    id: root

    // On the desktop (Planar form factor) the whole clock app is shown instead
    // of a lone icon. Everywhere else this has to stay null rather than name
    // the compact representation: the system tray only activates (expands)
    // applets that declare no preferred representation, and a panel applet
    // falls back to the compact representation anyway.
    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : null

    readonly property bool inSystemTray: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentDrawsPlasmoidHeading) !== 0
    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground | PlasmaCore.Types.ConfigurableBackground

    readonly property bool planar: Plasmoid.formFactor === PlasmaCore.Types.Planar

    // On the desktop the widget is a clock first; the full app (alarms, timer,
    // stopwatch) opens over it from the widget menu or the context menu.
    property bool desktopAppShown: false
    property int requestedTab: 0
    // The ClockApp lives inside fullRepresentation, so root functions reach it
    // through this property instead of its id.
    property Item appItem: null
    // Unambiguous alias for the engine; "engine: engine" on a child whose own
    // property is also called engine resolved to null inside the shell.
    readonly property var clockEngine: engine

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Alarms")
            icon.name: "alarm"
            onTriggered: root.openPage(0)
        },
        PlasmaCore.Action {
            text: i18n("Timer")
            icon.name: "timer"
            onTriggered: root.openPage(2)
        },
        PlasmaCore.Action {
            text: i18n("Stopwatch")
            icon.name: "chronometer"
            onTriggered: root.openPage(3)
        },
        PlasmaCore.Action {
            text: i18n("Clock")
            icon.name: "clock"
            onTriggered: root.showClockFace()
        }
    ]

    function openPage(index) {
        root.requestedTab = index;
        if (root.planar) {
            root.desktopAppShown = true;
        } else {
            root.expanded = true;
        }
        // The representation may still be created lazily; requestedTab makes
        // the app open on the right page either way.
        if (root.appItem) {
            root.appItem.showTab(index);
        }
    }

    function showClockFace() {
        root.requestedTab = 1;
        if (root.planar) {
            root.desktopAppShown = false;
        } else {
            root.expanded = true;
            if (root.appItem) {
                root.appItem.showTab(1);
            }
        }
    }

    property string nextAlarmText: engine.nextAlarmText
    property string clockText: Util.formatClock(engine.now.getHours(), engine.now.getMinutes())

    toolTipMainText: clockText
    toolTipSubText: {
        var lines = [];
        if (engine.timerRunning) {
            var count = engine.runningTimerCount;
            lines.push((count > 1 ? i18n("%1 timers", count) : i18n("Timer")) + " " + Util.timerText(engine.timerRemainingMs));
        }
        if (nextAlarmText.length > 0) {
            lines.push(nextAlarmText);
        }
        return lines.join("\n");
    }

    ClockEngine {
        id: engine
        store: configStore
        timeFormat: Plasmoid.configuration.timeFormat
        timerMode: Plasmoid.configuration.timerMode
        frontCity: Plasmoid.configuration.frontCity
        frontZone: Plasmoid.configuration.frontZone
    }

    // Small adapter so the engine does not depend on the Plasma API itself.
    Item {
        id: configStore

        function read(key) {
            var value = Plasmoid.configuration[key];
            return value === undefined || value === null ? "" : value;
        }

        function write(key, value) {
            try {
                Plasmoid.configuration[key] = value;
            } catch (e) {
            }
        }
    }

    Connections {
        target: engine
        function onRingingChanged() {
            if (!engine.ringing) {
                return;
            }
            // The ring overlay lives in the app, so reveal it on the desktop
            // as well as in the panel popup.
            if (root.planar) {
                root.desktopAppShown = true;
            } else {
                root.expanded = true;
            }
        }
    }

    // Plasma cannot move a running applet: the system tray keeps its applets in
    // a containment the scripting interface cannot reach, and the shell only
    // reads the layout when it starts. So the switch records the request and a
    // session-start hook applies it before the next Plasma start, without
    // restarting the shell. The widget stays usable where it is until then.
    readonly property string placement: root.inSystemTray ? "tray" : "panel"
    property bool placementReady: false

    Component.onCompleted: {
        var pending = Plasmoid.configuration.pendingPlacement;
        if (pending !== "") {
            // A move the last session never applied is retried.
            root.runPlacement("defer " + pending);
        } else if (Plasmoid.configuration.trayIcon !== root.inSystemTray) {
            // The switch always shows where the widget really is.
            Plasmoid.configuration.trayIcon = root.inSystemTray;
        }
        // Leftover duplicate sections from an older move are repaired at the
        // next Plasma start; this only notices them, it never edits the layout.
        root.runPlacement("watch");
        // Startup signals must not look like the user flipping the switch.
        Qt.callLater(function() { root.placementReady = true });
    }

    Plasma5Support.DataSource {
        id: placementSource
        engine: "executable"
        onNewData: (sourceName, data) => placementSource.disconnectSource(sourceName)
    }

    function runPlacement(args) {
        var helper = String(Qt.resolvedUrl("../bin/ktakt-placement")).replace(/^file:\/\//, "");
        placementSource.connectSource("setsid -f sh '" + helper + "' " + args);
    }

    // Settings from the Configure dialog are applied while the applet runs.
    Connections {
        target: Plasmoid.configuration
        function onTrayIconChanged() {
            if (!root.placementReady) {
                return;
            }
            var target = Plasmoid.configuration.trayIcon ? "tray" : "panel";
            if (target === root.placement) {
                Plasmoid.configuration.pendingPlacement = "";
                root.runPlacement("cancel");
            } else {
                Plasmoid.configuration.pendingPlacement = target;
                root.runPlacement("defer " + target);
            }
        }
        function onSnoozeMinutesChanged() { engine.refreshSettings(); }
        function onRingVolumeChanged() { engine.refreshSettings(); }
        function onTimerSoundJsonChanged() { engine.reloadTimerSound(); }
    }

    compactRepresentation: CompactRepresentation {
        engine: root.clockEngine
        onClicked: root.expanded = !root.expanded
    }

    fullRepresentation: PlasmaExtras.Representation {
        id: full

        // The implicit sizes are what the desktop containment uses, while the
        // Layout values size the panel popup.
        implicitWidth: Kirigami.Units.gridUnit * 26
        implicitHeight: Kirigami.Units.gridUnit * 38

        Layout.minimumWidth: Kirigami.Units.gridUnit * 21
        Layout.minimumHeight: Kirigami.Units.gridUnit * 26
        Layout.preferredWidth: Kirigami.Units.gridUnit * 26
        Layout.preferredHeight: Math.min(Kirigami.Units.gridUnit * 48, Math.max(Kirigami.Units.gridUnit * 30, Screen.height * 0.72))

        DesktopClock {
            anchors.fill: parent
            visible: root.planar && !root.desktopAppShown
            engine: root.clockEngine
            showDigital: Plasmoid.configuration.showDigitalClock
            showAnalogue: Plasmoid.configuration.showAnalogueClock
            cityName: root.clockEngine.faceCity
            onAlarmRequested: root.openPage(0)
        }

        ClockApp {
            id: app
            anchors.fill: parent
            visible: !root.planar || root.desktopAppShown
            engine: root.clockEngine
            showDigitalClock: Plasmoid.configuration.showDigitalClock
            showAnalogueClock: Plasmoid.configuration.showAnalogueClock
            cityName: root.clockEngine.homeCity
            showHomeButton: root.planar
            onHomeRequested: root.desktopAppShown = false
            onCurrentTabChanged: root.requestedTab = currentTab

            Component.onCompleted: {
                currentTab = root.requestedTab;
                root.appItem = app;
            }
            Component.onDestruction: if (root.appItem === app) root.appItem = null
        }
    }
}
