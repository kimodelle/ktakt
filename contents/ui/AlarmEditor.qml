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
    id: editor

    property var engine: null
    property var alarm: ({})
    property bool shown: false
    property var current: ({})

    // Follows the app's time-format setting and updates live.
    readonly property bool use24Hour: {
        var format = editor.engine ? editor.engine.timeFormat : "system";
        if (format === "24") {
            return true;
        }
        if (format === "12") {
            return false;
        }
        return Util.is24Hour();
    }

    signal saved(var alarm)
    signal deleted(string alarmId)
    signal closed()

    visible: shown
    z: 40

    property bool syncing: false

    // Ten AM and ten PM entries, alternating, so the wheel reads as an
    // endless column instead of bouncing between two items.
    readonly property var meridiemModel: {
        var entries = [];
        for (var i = 0; i < 10; ++i) {
            entries.push("AM");
            entries.push("PM");
        }
        return entries;
    }

    onUse24HourChanged: {
        if (shown) {
            syncTumblers();
        }
    }

    function open() {
        var draft = Util.clone(alarm || ({}));
        if (!draft.days) {
            draft.days = [];
        }
        if (!draft.sound) {
            draft.sound = engine ? engine.defaultSound() : ({});
        }
        if (!draft.id) {
            draft.id = engine ? engine.newAlarmId() : "alarm";
        }
        current = draft;
        shown = true;
        syncTumblers();
        tuneTumblers();
    }

    function close() {
        shown = false;
        closed();
    }

    function showSound(soundMode) {
        soundSheet.open();
        if (soundMode !== undefined) {
            soundSheet.setMode(soundMode);
        }
    }

    function closeSound() {
        soundSheet.close();
    }

    function patch(changes) {
        var next = Object.assign({}, current);
        for (var key in changes) {
            next[key] = changes[key];
        }
        current = next;
    }

    // Qt's Tumbler animates index changes over one second. Shorten it on the
    // underlying view so stepping through the digits feels immediate.
    function tuneTumblers() {
        var tumblers = [hourTumbler, hour12Tumbler, minuteTumbler, ampmTumbler];
        for (var i = 0; i < tumblers.length; ++i) {
            var content = tumblers[i] ? tumblers[i].contentItem : null;
            var parts = content ? content.children : [];
            for (var j = 0; j < parts.length; ++j) {
                if (parts[j].highlightMoveDuration !== undefined) {
                    parts[j].highlightMoveDuration = 180;
                }
            }
        }
    }

    function syncTumblers() {
        syncing = true;
        minuteTumbler.currentIndex = current.minute;
        if (editor.use24Hour) {
            hourTumbler.currentIndex = current.hour;
        } else {
            var hour12 = current.hour % 12;
            if (hour12 === 0) {
                hour12 = 12;
            }
            hour12Tumbler.currentIndex = hour12 - 1;
            ampmTumbler.currentIndex = current.hour < 12 ? 0 : 1;
        }
        syncing = false;
    }

    function tumblerAtX(x) {
        if (x >= hoursBox.x && x <= hoursBox.x + hoursBox.width) {
            return editor.use24Hour ? hourTumbler : hour12Tumbler;
        }
        if (x >= minutesBox.x && x <= minutesBox.x + minutesBox.width) {
            return minuteTumbler;
        }
        if (meridiemBox.visible && x >= meridiemBox.x && x <= meridiemBox.x + meridiemBox.width) {
            return ampmTumbler;
        }
        return null;
    }

    function wheelTumbler(tumbler, event) {
        if (!tumbler || tumbler.count <= 0) {
            return;
        }
        var delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y;
        if (delta === 0) {
            return;
        }
        var count = tumbler.count;
        var next = tumbler.currentIndex + (delta > 0 ? 1 : -1);
        if (tumbler.wrap) {
            next = (next + count) % count;
        } else {
            next = Math.max(0, Math.min(count - 1, next));
        }
        tumbler.currentIndex = next;
    }

    Component.onCompleted: tuneTumblers()

    function toggleDay(day) {
        var days = (current.days || []).slice(0);
        var index = days.indexOf(day);
        if (index >= 0) {
            days.splice(index, 1);
        } else {
            days.push(day);
            days.sort(function (a, b) {
                return a - b;
            });
        }
        patch({ days: days });
    }

    Rectangle {
        anchors.fill: parent
        color: Kirigami.Theme.backgroundColor
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.gridUnit
        // No top margin of its own: the header band below supplies the same
        // inset as the Clock, Timer and Stopwatch headers, so the title sits at the same
        // height on every screen instead of a gridUnit lower.
        anchors.topMargin: 0
        spacing: Kirigami.Units.smallSpacing

        // Same band as the Clock/Clock/Timer header in ClockApp: the title and
        // both buttons hang off verticalCenter of an item sized from the title,
        // so the header sits at the same height on every screen. A RowLayout
        // instead put the label a few pixels below the icon buttons, because a
        // label's line box and an icon button share no baseline.
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: headerColumn.implicitHeight + Kirigami.Units.gridUnit * 0.9 * 1.4

            QQC2.ToolButton {
                id: backButton
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                icon.name: "arrow-left"
                display: QQC2.AbstractButton.IconOnly
                onClicked: editor.close()
            }

            ColumnLayout {
                id: headerColumn
                anchors.left: backButton.right
                anchors.right: deleteButton.left
                anchors.leftMargin: Kirigami.Units.smallSpacing
                anchors.rightMargin: Kirigami.Units.smallSpacing
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                QQC2.Label {
                    id: titleLabel
                    Layout.fillWidth: true
                    text: i18n("Alarm")
                    color: Kirigami.Theme.textColor
                    font.pixelSize: Math.round(Kirigami.Theme.defaultFont.pixelSize * 1.45)
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }

            QQC2.ToolButton {
                id: deleteButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon.name: "delete"
                display: QQC2.AbstractButton.IconOnly
                onClicked: {
                    editor.deleted(editor.current.id);
                    editor.shown = false;
                    editor.closed();
                }
            }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: form.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: form
                width: parent.width
                spacing: Kirigami.Units.smallSpacing

                QQC2.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Util.formatClock(editor.current.hour !== undefined ? editor.current.hour : 0,
                                           editor.current.minute !== undefined ? editor.current.minute : 0)
                          + (editor.use24Hour ? "" : " " + Util.meridiem(editor.current.hour !== undefined ? editor.current.hour : 0))
                    color: Kirigami.Theme.textColor
                    font.pixelSize: Math.round(editor.width * 0.2)
                    font.weight: Font.Light
                    topPadding: Kirigami.Units.smallSpacing
                }

                Item {
                    id: tumblerRowArea
                    Layout.fillWidth: true
                    Layout.preferredHeight: tumblerRow.implicitHeight

                    RowLayout {
                        id: tumblerRow
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: Kirigami.Units.smallSpacing

                    Rectangle {
                        id: hoursBox
                        objectName: "hoursBox"
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: Kirigami.Units.gridUnit * 3
                        implicitHeight: Kirigami.Units.gridUnit * 10.2
                        radius: Kirigami.Units.gridUnit * 0.5
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.22)

                        QQC2.Tumbler {
                            id: hourTumbler
                            objectName: "hour24Tumbler"
                            anchors.centerIn: parent
                            model: 24
                            visibleItemCount: 5
                            spacing: 0
                            wrap: false
                            visible: editor.use24Hour
                            width: Kirigami.Units.gridUnit * 2.6
                            height: Kirigami.Units.gridUnit * 9.5
                        onCurrentIndexChanged: {
                            if (!editor.syncing) {
                                editor.patch({ hour: currentIndex });
                            }
                        }
                        delegate: QQC2.Label {
                            required property int index
                            text: Util.pad2(index)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: Kirigami.Theme.textColor
                            font.pixelSize: Kirigami.Units.gridUnit * 1.6
                            opacity: 1.0 - Math.min(0.75, Math.abs(QQC2.Tumbler.displacement) * 0.28)
                        }
                    }

                    QQC2.Tumbler {
                        id: hour12Tumbler
                        objectName: "hour12Tumbler"
                        anchors.centerIn: parent
                                                    model: 12
                            visibleItemCount: 5
                            spacing: 0
                            wrap: true
                        visible: !editor.use24Hour
                        width: Kirigami.Units.gridUnit * 2.6
                        height: Kirigami.Units.gridUnit * 9.5
                        onCurrentIndexChanged: {
                            if (!editor.syncing) {
                                var hour12 = currentIndex + 1;
                                var base = hour12 % 12;
                                var pm = ampmTumbler.currentIndex % 2 === 1;
                                editor.patch({ hour: base + (pm ? 12 : 0) });
                            }
                        }
                        delegate: QQC2.Label {
                            required property int index
                            text: index + 1
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: Kirigami.Theme.textColor
                            font.pixelSize: Kirigami.Units.gridUnit * 1.6
                            opacity: 1.0 - Math.min(0.75, Math.abs(QQC2.Tumbler.displacement) * 0.28)
                        }
                    }

                    }

                    QQC2.Label {
                        text: ":"
                        visible: editor.use24Hour
                        color: Kirigami.Theme.textColor
                        opacity: 0.5
                        font.pixelSize: Kirigami.Units.gridUnit * 1.4
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Rectangle {
                        id: minutesBox
                        objectName: "minutesBox"
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: Kirigami.Units.gridUnit * 3
                        implicitHeight: Kirigami.Units.gridUnit * 10.2
                        radius: Kirigami.Units.gridUnit * 0.5
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.22)

                        QQC2.Tumbler {
                            id: minuteTumbler
                            objectName: "minuteTumbler"
                            anchors.centerIn: parent
                            model: 60
                            visibleItemCount: 5
                            spacing: 0
                            wrap: true
                            width: Kirigami.Units.gridUnit * 2.6
                            height: Kirigami.Units.gridUnit * 9.5
                        onCurrentIndexChanged: {
                            if (!editor.syncing) {
                                editor.patch({ minute: currentIndex });
                            }
                        }
                        delegate: QQC2.Label {
                            required property int index
                            text: Util.pad2(index)
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: Kirigami.Theme.textColor
                            font.pixelSize: Kirigami.Units.gridUnit * 1.6
                            opacity: 1.0 - Math.min(0.75, Math.abs(QQC2.Tumbler.displacement) * 0.28)
                        }
                    }

                    }

                    Rectangle {
                        id: meridiemBox
                        objectName: "meridiemBox"
                        Layout.alignment: Qt.AlignVCenter
                        visible: !editor.use24Hour
                        implicitWidth: Kirigami.Units.gridUnit * 2.7
                        implicitHeight: Kirigami.Units.gridUnit * 10.2
                        radius: Kirigami.Units.gridUnit * 0.5
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.22)

                        QQC2.Tumbler {
                            id: ampmTumbler
                            objectName: "meridiemTumbler"
                            anchors.centerIn: parent
                            model: editor.meridiemModel
                            visibleItemCount: 5
                            spacing: 0
                            wrap: true
                            visible: !editor.use24Hour
                            width: Kirigami.Units.gridUnit * 2.2
                            height: Kirigami.Units.gridUnit * 9.5
                        onCurrentIndexChanged: {
                            if (!editor.syncing) {
                                var hour = editor.current.hour !== undefined ? editor.current.hour : 0;
                                var base = hour % 12;
                                editor.patch({ hour: base + (currentIndex % 2 === 1 ? 12 : 0) });
                            }
                        }
                        delegate: QQC2.Label {
                            required property int index
                            required property var modelData
                            text: modelData
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: Kirigami.Theme.textColor
                            font.pixelSize: Kirigami.Units.gridUnit * 1.1
                            opacity: 1.0 - Math.min(0.75, Math.abs(QQC2.Tumbler.displacement) * 0.28)
                        }
                    }

                    }
                    }

                    // One capture layer for the whole row: every wheel event
                    // here is consumed, then routed to the wheel under the
                    // pointer. This keeps all three areas at the same speed.
                    MouseArea {
                        id: tumblerWheelArea
                        objectName: "tumblerWheelArea"
                        anchors.fill: tumblerRow
                        acceptedButtons: Qt.NoButton
                        z: 10
                        onWheel: function (wheel) {
                            wheel.accepted = true;
                            var target = editor.tumblerAtX(wheel.x);
                            if (target) {
                                editor.wheelTumbler(target, wheel);
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    Layout.topMargin: Kirigami.Units.smallSpacing
                    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)
                }

                QQC2.Label {
                    text: i18n("Repeat")
                    color: Kirigami.Theme.textColor
                    opacity: 0.6
                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: 7

                        QQC2.Button {
                            required property int index
                            Layout.fillWidth: true
                            implicitHeight: Kirigami.Units.gridUnit * 2.2
                            text: Util.dayNames()[index]
                            checkable: true
                            checked: (editor.current.days || []).indexOf(index) >= 0
                            onClicked: editor.toggleDay(index)
                        }
                    }
                }

                QQC2.Label {
                    Layout.topMargin: Kirigami.Units.smallSpacing
                    text: i18n("Name")
                    color: Kirigami.Theme.textColor
                    opacity: 0.6
                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                }

                QQC2.TextField {
                    Layout.fillWidth: true
                    placeholderText: i18n("Alarm name (optional)")
                    text: editor.current.label !== undefined ? editor.current.label : ""
                    Accessible.name: i18n("Alarm name")
                    onTextEdited: editor.patch({ label: text })
                }

                QQC2.ItemDelegate {
                    Layout.fillWidth: true
                    onClicked: soundSheet.open()

                    contentItem: RowLayout {
                        spacing: Kirigami.Units.smallSpacing

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            QQC2.Label {
                                text: i18n("Sound")
                                color: Kirigami.Theme.textColor
                            }

                            QQC2.Label {
                                Layout.fillWidth: true
                                text: Util.soundSummary(editor.current.sound)
                                color: Kirigami.Theme.textColor
                                opacity: 0.55
                                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                                elide: Text.ElideRight
                            }
                        }

                        Kirigami.Icon {
                            source: "go-next"
                            implicitWidth: Kirigami.Units.iconSizes.small
                            implicitHeight: Kirigami.Units.iconSizes.small
                            color: Kirigami.Theme.textColor
                            opacity: 0.5
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Kirigami.Units.smallSpacing
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.Label {
                        text: i18n("Snooze length")
                        color: Kirigami.Theme.textColor
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing

                        Repeater {
                            model: [5, 10, 15, 30]

                            QQC2.Button {
                                required property var modelData
                                Layout.fillWidth: true
                                text: i18n("%1 min", modelData)
                                checkable: true
                                checked: editor.engine && editor.engine.snoozeMinutes === modelData
                                onClicked: if (editor.engine) {
                                    editor.engine.setSnoozeMinutes(modelData);
                                }
                            }
                        }
                    }
                }
            }
        }

        QQC2.Button {
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 2.4
            text: i18n("Save")
            highlighted: true
            onClicked: {
                editor.saved(editor.current);
                editor.shown = false;
                editor.closed();
            }
        }
    }

    SoundSheet {
        id: soundSheet
        anchors.fill: parent
        engine: editor.engine
        config: editor.current.sound
        onAccepted: function (config) {
            editor.patch({ sound: config });
        }
    }
}
