/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

import "util.js" as Util

Item {
    id: page
    property var engine: null
    property string digits: ""
    property bool showSetup: false
    property string pendingLabel: ""

    readonly property var timerList: page.engine ? page.engine.timers : []
    readonly property bool singleMode: page.engine ? page.engine.timerMode === "single" : false
    readonly property var singleTimer: (page.singleMode && timerList.length > 0) ? timerList[0] : null
    readonly property bool singleActive: singleTimer !== null
    readonly property bool setupVisible: page.singleMode
        ? !page.singleActive
        : (page.showSetup || timerList.length === 0)

    readonly property int typedSeconds: {
        if (page.digits.length === 0) {
            return 0;
        }
        var padded = ("000000" + page.digits).slice(-6);
        var h = parseInt(padded.substring(0, 2), 10) || 0;
        var m = parseInt(padded.substring(2, 4), 10) || 0;
        var s = parseInt(padded.substring(4, 6), 10) || 0;
        return h * 3600 + m * 60 + s;
    }

    // The single timer's remaining time, refreshed by the engine clock.
    readonly property double singleLeft: {
        var at = page.engine ? page.engine.now.getTime() : 0;
        return page.engine && page.singleTimer ? page.engine.timerLeftAt(page.singleTimer, at) : 0;
    }
    readonly property double dialValue: page.singleActive ? page.singleLeft : page.typedSeconds * 1000
    readonly property double dialTotal: page.singleActive
        ? page.singleTimer.totalMs
        : page.typedSeconds * 1000
    readonly property real dialProgress: page.dialTotal > 0
        ? Math.max(0, Math.min(1, page.dialValue / page.dialTotal))
        : 0
    readonly property string dialStatus: {
        if (page.singleActive) {
            if (page.singleTimer.running) {
                return i18n("Running");
            }
            return page.singleLeft < page.singleTimer.totalMs ? i18n("Paused") : i18n("Ready");
        }
        return page.typedSeconds > 0 ? i18n("Ready") : i18n("Set a duration");
    }

    function pressDigit(digit) {
        if (page.digits.length >= 6) {
            return;
        }
        var candidate = page.digits + digit;
        var padded = ("000000" + candidate).slice(-6);
        var minutes = parseInt(padded.substring(2, 4), 10) || 0;
        var seconds = parseInt(padded.substring(4, 6), 10) || 0;
        if (minutes > 59 || seconds > 59) {
            return;
        }
        page.digits = candidate;
    }

    function backspace() {
        page.digits = page.digits.slice(0, Math.max(0, page.digits.length - 1));
    }

    function startTypedTimer() {
        if (page.typedSeconds > 0 && page.engine) {
            page.engine.addTimer(page.typedSeconds * 1000, page.pendingLabel.trim());
            page.digits = "";
            page.pendingLabel = "";
            page.showSetup = false;
        }
    }

    function cancelSetup() {
        page.digits = "";
        page.pendingLabel = "";
        page.showSetup = false;
    }

    function clearSingle() {
        if (page.engine) {
            page.engine.clearTimers();
        }
    }

    Flickable {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.gridUnit
        anchors.rightMargin: Kirigami.Units.gridUnit
        contentWidth: width
        contentHeight: content.implicitHeight + Kirigami.Units.gridUnit
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: content
            width: parent.width
            spacing: Kirigami.Units.smallSpacing

            // Multiple timer mode: one card per timer.
            Repeater {
                model: page.singleMode ? [] : page.timerList

                Rectangle {
                    id: card
                    required property int index
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.topMargin: card.index === 0 ? Kirigami.Units.smallSpacing : 0
                    implicitHeight: cardColumn.implicitHeight + Kirigami.Units.gridUnit * 1.2
                    radius: Kirigami.Units.gridUnit * 0.6
                    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.05)

                    readonly property double leftMs: {
                        var at = page.engine ? page.engine.now.getTime() : 0;
                        return page.engine ? page.engine.timerLeftAt(card.modelData, at) : 0;
                    }
                    readonly property bool running: card.modelData.running === true
                    readonly property string status: card.running
                        ? i18n("Running")
                        : (card.leftMs >= card.modelData.totalMs ? i18n("Ready") : i18n("Paused"))

                    ColumnLayout {
                        id: cardColumn
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.gridUnit * 0.6
                        spacing: Kirigami.Units.smallSpacing

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing

                            QQC2.TextField {
                                Layout.fillWidth: true
                                placeholderText: i18n("Timer %1", card.index + 1)
                                text: card.modelData.label || ""
                                background: null
                                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                                Accessible.name: i18n("Timer name")
                                onEditingFinished: if (page.engine) {
                                    page.engine.setTimerLabelAt(card.index, text.trim());
                                }
                            }

                            QQC2.Label {
                                text: card.status
                                color: card.running ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                                opacity: card.running ? 1.0 : 0.55
                                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                            }

                            QQC2.ToolButton {
                                icon.name: "edit-delete"
                                display: QQC2.AbstractButton.IconOnly
                                Accessible.name: i18n("Remove timer")
                                onClicked: if (page.engine) {
                                    page.engine.removeTimerAt(card.index);
                                }
                            }
                        }

                        // Countdown and controls stay together on the right so
                        // the time never runs underneath the buttons.
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing

                            Item {
                                Layout.fillWidth: true
                            }

                            QQC2.Label {
                                text: Util.timerText(card.leftMs, card.modelData.totalMs >= 3600000)
                                color: Kirigami.Theme.textColor
                                font.pixelSize: Math.round(Kirigami.Units.gridUnit * 1.6)
                                font.weight: Font.Light
                            }

                            QQC2.Button {
                                implicitHeight: Kirigami.Units.gridUnit * 2.1
                                text: card.running ? i18n("Pause") : i18n("Resume")
                                enabled: card.running || card.leftMs > 0
                                highlighted: !card.running
                                onClicked: {
                                    if (!page.engine) {
                                        return;
                                    }
                                    if (card.running) {
                                        page.engine.pauseTimerAt(card.index);
                                    } else {
                                        page.engine.resumeTimerAt(card.index);
                                    }
                                }
                            }

                            QQC2.Button {
                                implicitHeight: Kirigami.Units.gridUnit * 2.1
                                text: "+1:00"
                                onClicked: if (page.engine) {
                                    page.engine.addTimerMinuteAt(card.index);
                                }
                            }

                            QQC2.Button {
                                implicitHeight: Kirigami.Units.gridUnit * 2.1
                                text: i18n("Reset")
                                onClicked: if (page.engine) {
                                    page.engine.resetTimerAt(card.index);
                                }
                            }
                        }
                    }
                }
            }

            // Single timer mode: the active timer's name sits above the dial.
            QQC2.TextField {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.smallSpacing
                visible: page.singleActive
                placeholderText: i18n("Timer name (optional)")
                text: page.singleTimer ? (page.singleTimer.label || "") : ""
                Accessible.name: i18n("Timer name")
                onEditingFinished: if (page.engine) {
                    page.engine.setTimerLabelAt(0, text.trim());
                }
            }

            Item {
                id: dialArea
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 8.5
                visible: page.singleActive || page.setupVisible

                readonly property real progress: page.dialProgress

                Canvas {
                    id: dial
                    width: dialArea.diameter
                    height: dialArea.diameter
                    anchors.centerIn: parent

                    onPaint: {
                        var ctx = getContext("2d");
                        var w = width;
                        var h = height;
                        ctx.clearRect(0, 0, w, h);
                        var cx = w / 2;
                        var cy = h / 2;
                        var radius = Math.min(w, h) / 2 - Kirigami.Units.gridUnit * 0.35;
                        var lineWidth = Kirigami.Units.gridUnit * 0.22;

                        ctx.lineWidth = lineWidth;
                        ctx.lineCap = "round";
                        ctx.strokeStyle = Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.13);
                        ctx.beginPath();
                        ctx.arc(cx, cy, radius, 0, Math.PI * 2);
                        ctx.stroke();

                        if (dialArea.progress > 0) {
                            ctx.strokeStyle = Kirigami.Theme.highlightColor;
                            ctx.beginPath();
                            ctx.arc(cx, cy, radius, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * dialArea.progress);
                            ctx.stroke();
                        }
                    }

                    Connections {
                        target: dialArea
                        function onProgressChanged() {
                            dial.requestPaint();
                        }
                        function onVisibleChanged() {
                            if (dialArea.visible) {
                                dial.requestPaint();
                            }
                        }
                    }
                }

                readonly property real diameter: Math.max(Kirigami.Units.gridUnit * 6,
                                                         Math.min(width, height) - Kirigami.Units.gridUnit * 0.5)

                ColumnLayout {
                    anchors.centerIn: dial
                    spacing: 0

                    QQC2.Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: Util.timerText(page.dialValue, page.dialTotal >= 3600000)
                        color: Kirigami.Theme.textColor
                        font.pixelSize: Math.round(Math.min(dialArea.diameter * 0.2, Kirigami.Units.gridUnit * 2.4))
                        font.weight: Font.Light
                    }

                    QQC2.Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: page.dialStatus
                        color: Kirigami.Theme.textColor
                        opacity: 0.55
                        font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                    }
                }
            }

            // Single timer mode: old-style controls for the one timer.
            RowLayout {
                Layout.fillWidth: true
                visible: page.singleActive
                spacing: Kirigami.Units.smallSpacing

                QQC2.Button {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 2.2
                    text: i18n("Reset")
                    icon.name: "chronometer-reset"
                    onClicked: page.clearSingle()
                }

                QQC2.Button {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 2.2
                    text: "+1:00"
                    icon.name: "list-add"
                    onClicked: if (page.engine) {
                        page.engine.addTimerMinuteAt(0);
                    }
                }

                QQC2.Button {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 2.2
                    text: page.singleTimer && page.singleTimer.running ? i18n("Pause") : i18n("Resume")
                    icon.name: page.singleTimer && page.singleTimer.running ? "chronometer-pause" : "chronometer-start"
                    highlighted: true
                    onClicked: {
                        if (!page.engine) {
                            return;
                        }
                        if (page.singleTimer && page.singleTimer.running) {
                            page.engine.pauseTimerAt(0);
                        } else {
                            page.engine.resumeTimerAt(0);
                        }
                    }
                }
            }

            QQC2.Label {
                Layout.fillWidth: true
                visible: page.singleMode && page.timerList.length > 1
                text: i18n("Other timers are still running. Switch to Multiple timers in Settings to see them.")
                color: Kirigami.Theme.textColor
                opacity: 0.55
                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                wrapMode: Text.WordWrap
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: page.timerList.length > 0 ? Kirigami.Units.smallSpacing : 0
                visible: page.setupVisible
                spacing: Kirigami.Units.smallSpacing

                QQC2.Label {
                    visible: !page.singleMode && page.timerList.length > 0
                    text: i18n("New timer")
                    color: Kirigami.Theme.textColor
                    opacity: 0.6
                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    columns: 3
                    columnSpacing: Kirigami.Units.smallSpacing
                    rowSpacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "00", "0"]

                        QQC2.Button {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.9
                            text: modelData
                            font.pixelSize: Kirigami.Units.gridUnit * 1.1
                            onClicked: page.pressDigit(modelData)
                        }
                    }

                    QQC2.Button {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 1.9
                        icon.name: "edit-clear"
                        Accessible.name: i18n("Delete digit")
                        onClicked: page.backspace()
                    }
                }

                QQC2.TextField {
                    Layout.fillWidth: true
                    placeholderText: i18n("Name (optional)")
                    text: page.pendingLabel
                    Accessible.name: i18n("Timer name")
                    onTextEdited: page.pendingLabel = text
                }

                QQC2.Button {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 2.4
                    text: i18n("Start")
                    highlighted: true
                    enabled: page.typedSeconds > 0
                    onClicked: page.startTypedTimer()
                }

                QQC2.Button {
                    Layout.fillWidth: true
                    visible: !page.singleMode && page.timerList.length > 0
                    text: i18n("Cancel")
                    onClicked: page.cancelSetup()
                }
            }

            QQC2.Button {
                Layout.fillWidth: true
                visible: !page.setupVisible && !page.singleMode && page.timerList.length > 0
                text: i18n("New timer")
                icon.name: "list-add"
                onClicked: page.showSetup = true
            }

            QQC2.Button {
                Layout.fillWidth: true
                text: page.engine ? i18n("Sound: %1", Util.soundSummary(page.engine.timerSound)) : i18n("Sound")
                icon.name: "audio-volume-high"
                onClicked: timerSoundSheet.open()
            }
        }
    }

    SoundSheet {
        id: timerSoundSheet
        anchors.fill: parent
        engine: page.engine
        config: page.engine ? page.engine.timerSound : ({})
        onAccepted: function (config) {
            if (page.engine) {
                page.engine.setTimerSound(config);
            }
        }
    }
}
