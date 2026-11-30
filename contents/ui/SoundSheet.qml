/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Controls
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

import "util.js" as Util

Item {
    id: sheet

    property var engine: null
    property var config: ({})
    property bool shown: false

    property var draft: ({})
    property int mode: 0 // 0 = system notification sounds, 1 = files
    // The repeat controls fold away when the popup is short, leaving the room
    // to the sound list.
    property bool repeatOpen: true
    property bool repeatTouched: false
    property var lastSystem: ({})
    property var lastFile: ({})

    signal accepted(var config)
    signal closed()

    visible: shown
    z: 60

    // Collapse the repeat controls on short popups unless the user opened
    // them; height is only final after the sheet is laid out.
    onHeightChanged: if (!repeatTouched) repeatOpen = height >= 560

    function open() {
        draft = Util.clone(config || ({}));
        if (!draft.kind) {
            draft.kind = "system";
        }
        if (!draft.repeat) {
            draft.repeat = 1;
        }
        if (!draft.plays) {
            draft.plays = 3;
        }
        mode = draft.kind === "file" ? 1 : 0;
        repeatTouched = false;
        if (mode === 0) {
            lastSystem = { path: draft.path, name: draft.name };
            lastFile = engine && engine.recentSounds.length > 0 ? { path: engine.recentSounds[0].path, name: engine.recentSounds[0].name } : ({});
        } else {
            lastFile = { path: draft.path, name: draft.name };
            lastSystem = engine ? engine.defaultSound() : ({});
        }
        shown = true;
    }

    function close() {
        if (engine) {
            engine.stopPreview();
        }
        shown = false;
        closed();
    }

    function patch(changes) {
        var next = Object.assign({}, draft);
        for (var key in changes) {
            next[key] = changes[key];
        }
        draft = next;
    }

    function setMode(newMode) {
        if (newMode === mode) {
            return;
        }
        if (mode === 0) {
            lastSystem = { path: draft.path, name: draft.name };
        } else {
            lastFile = { path: draft.path, name: draft.name };
        }
        mode = newMode;
        if (newMode === 0) {
            var chosen = lastSystem && lastSystem.path ? lastSystem : (engine ? engine.defaultSound() : ({}));
            patch({
                kind: "system",
                path: chosen.path || "",
                name: chosen.name || "",
                repeat: draft.repeat || 1
            });
        } else {
            patch({
                kind: "file",
                path: lastFile && lastFile.path ? lastFile.path : "",
                name: lastFile && lastFile.name ? lastFile.name : "",
                plays: Math.max(1, draft.plays || 3),
                indefinite: draft.indefinite === true
            });
        }
    }

    function selectSystem(row) {
        lastSystem = { path: row.path, name: row.name };
        patch({ kind: "system", path: row.path, name: row.name, repeat: draft.repeat || 1 });
    }

    function selectFile(entry) {
        lastFile = { path: entry.path, name: entry.name };
        patch({
            kind: "file",
            path: entry.path,
            name: entry.name,
            plays: Math.max(1, draft.plays || 3),
            indefinite: draft.indefinite === true
        });
    }

    function chooseFile(url) {
        var path = url.toString();
        if (path.indexOf("file://") === 0) {
            path = path.substring(7);
        }
        path = decodeURIComponent(path);
        var entry = { path: path, name: Util.fileName(path) };
        if (engine) {
            engine.addRecentSound(entry);
        }
        selectFile(entry);
        mode = 1;
    }

    readonly property var systemRows: {
        var rows = [];
        var sounds = engine ? engine.systemSounds : [];
        var group = "";
        for (var i = 0; i < sounds.length; ++i) {
            if (sounds[i].group !== group) {
                group = sounds[i].group;
                rows.push({ header: true, group: group, name: group, path: "" });
            }
            rows.push({ header: false, group: group, name: sounds[i].name, path: sounds[i].path });
        }
        return rows;
    }

    // ------------------------------------------------------------------ UI

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.5)

        MouseArea {
            anchors.fill: parent
            onClicked: sheet.close()
        }
    }

    Rectangle {
        id: panel
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: parent.height * 0.94
        radius: Kirigami.Units.gridUnit * 0.9
        color: Kirigami.Theme.backgroundColor
        border.width: 1
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.14)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.gridUnit * 0.8
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                Layout.fillWidth: true

                QQC2.Label {
                    Layout.fillWidth: true
                    text: i18n("Alarm sound")
                    color: Kirigami.Theme.textColor
                    font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.35
                    font.weight: Font.Medium
                }

                QQC2.Button {
                    text: sheet.engine && sheet.engine.previewing ? i18n("Stop") : i18n("Preview")
                    icon.name: sheet.engine && sheet.engine.previewing ? "media-playback-stop" : "media-playback-start"
                    enabled: sheet.draft.path !== undefined && sheet.draft.path !== ""
                    onClicked: {
                        if (!sheet.engine) {
                            return;
                        }
                        if (sheet.engine.previewing) {
                            sheet.engine.stopPreview();
                        } else {
                            sheet.engine.previewSound(sheet.draft);
                        }
                    }
                }

                QQC2.Button {
                    text: i18n("Done")
                    highlighted: true
                    onClicked: {
                        if (sheet.engine) {
                            sheet.engine.stopPreview();
                        }
                        sheet.accepted(sheet.draft);
                        sheet.shown = false;
                    }
                }
            }

            QQC2.TabBar {
                id: modeTabs
                Layout.fillWidth: true
                currentIndex: sheet.mode
                onCurrentIndexChanged: sheet.setMode(currentIndex)

                QQC2.TabButton {
                    text: i18n("System sounds")
                }
                QQC2.TabButton {
                    text: i18n("My files (mp3 / mp4)")
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: sheet.mode

                // ------------------------------------------ system sounds pane
                ColumnLayout {
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.Label {
                        Layout.fillWidth: true
                        text: sheet.systemRows.length === 0
                            ? i18n("No system notification sounds were found in /usr/share/sounds. Use the “My files” tab to pick an mp3 or mp4.")
                            : i18n("Notification sounds installed on this system:")
                        color: Kirigami.Theme.textColor
                        opacity: 0.55
                        font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        wrapMode: Text.WordWrap
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ListView {
                            id: soundList
                            anchors.fill: parent
                            clip: true
                            model: sheet.systemRows

                            ScrollBar.vertical: ScrollBar {
                                policy: ScrollBar.AsNeeded
                            }

                        delegate: Item {
                            id: soundRow
                            required property var modelData

                            width: soundList.width
                            height: soundRow.modelData.header
                                ? Kirigami.Units.gridUnit * 1.5
                                : Kirigami.Units.gridUnit * 2.5

                            QQC2.Label {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                visible: soundRow.modelData.header
                                text: soundRow.modelData.group
                                color: Kirigami.Theme.textColor
                                opacity: 0.45
                                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                                font.capitalization: Font.AllUppercase
                            }

                            RowLayout {
                                anchors.fill: parent
                                visible: !soundRow.modelData.header
                                spacing: Kirigami.Units.smallSpacing

                                QQC2.RadioButton {
                                    Layout.fillWidth: true
                                    text: soundRow.modelData.name
                                    checked: sheet.draft.kind === "system" && sheet.draft.path === soundRow.modelData.path
                                    onClicked: sheet.selectSystem(soundRow.modelData)
                                }

                                QQC2.ToolButton {
                                    icon.name: "media-playback-start"
                                    display: QQC2.AbstractButton.IconOnly
                                    onClicked: if (sheet.engine) {
                                        sheet.engine.previewSound({ kind: "system", path: soundRow.modelData.path, name: soundRow.modelData.name, repeat: 1 });
                                    }
                                }
                            }
                        }
                    }

                        // Fade at the list edge when more sounds are below; the
                        // Breeze scrollbar only appears while hovering.
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: Kirigami.Units.gridUnit * 1.5
                            visible: !soundList.atYEnd
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "transparent" }
                                GradientStop { position: 1.0; color: Kirigami.Theme.backgroundColor }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        QQC2.Label {
                            Layout.fillWidth: true
                            text: i18n("Repeat interval: %1", Util.repeatSecondsText(sheet.draft.repeat || 1))
                            color: Kirigami.Theme.textColor
                            font.pixelSize: Kirigami.Theme.defaultFont.pixelSize
                        }

                        QQC2.ToolButton {
                            icon.name: sheet.repeatOpen ? "arrow-down" : "arrow-right"
                            display: QQC2.AbstractButton.IconOnly
                            Accessible.name: i18n("Repeat interval")
                            onClicked: {
                                sheet.repeatTouched = true;
                                sheet.repeatOpen = !sheet.repeatOpen;
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        visible: sheet.repeatOpen
                        columns: 3
                        columnSpacing: Kirigami.Units.smallSpacing
                        rowSpacing: Kirigami.Units.smallSpacing

                        Repeater {
                            model: [0.5, 1, 2, 3, 5, 10]

                            QQC2.Button {
                                required property var modelData
                                Layout.fillWidth: true
                                text: Util.repeatSecondsText(modelData)
                                checkable: true
                                checked: Math.abs(Number(sheet.draft.repeat) - modelData) < 0.001
                                onClicked: sheet.patch({ kind: "system", repeat: modelData })
                            }
                        }
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        visible: sheet.repeatOpen
                        text: i18n("The notification sound is played again at this interval until you tap Snooze or Stop.")
                        color: Kirigami.Theme.textColor
                        opacity: 0.55
                        font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        wrapMode: Text.WordWrap
                    }
                }

                // ------------------------------------------------ files pane
                ColumnLayout {
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.Button {
                        Layout.fillWidth: true
                        text: i18n("Choose mp3 or mp4 file…")
                        icon.name: "document-open"
                        onClicked: fileDialog.open()
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        text: sheet.draft.kind === "file" && sheet.draft.path
                            ? sheet.draft.path
                            : i18n("No file selected")
                        color: Kirigami.Theme.textColor
                        opacity: 0.55
                        font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        elide: Text.ElideMiddle
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: Kirigami.Units.gridUnit * 4
                        clip: true
                        model: sheet.engine ? sheet.engine.recentSounds : []

                        delegate: QQC2.RadioButton {
                            id: fileRow
                            required property var modelData
                            width: ListView.view.width
                            text: fileRow.modelData.name
                            checked: sheet.draft.kind === "file" && sheet.draft.path === fileRow.modelData.path
                            onClicked: sheet.selectFile(fileRow.modelData)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        QQC2.Label {
                            Layout.fillWidth: true
                            text: i18n("Times to play")
                            color: Kirigami.Theme.textColor
                        }

                        QQC2.SpinBox {
                            id: playCount
                            from: 1
                            to: 99
                            value: sheet.draft.plays !== undefined ? sheet.draft.plays : 3
                            enabled: !(sheet.draft.indefinite === true)
                            onValueModified: sheet.patch({ plays: value })
                        }
                    }

                    QQC2.CheckBox {
                        text: i18n("Play indefinitely")
                        checked: sheet.draft.indefinite === true
                        onToggled: sheet.patch({ indefinite: checked, kind: "file" })
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        text: sheet.draft.indefinite === true
                            ? i18n("The file loops until you tap Stop or Snooze.")
                            : i18n("The file is played the chosen number of times, then the alarm stops by itself.")
                        color: Kirigami.Theme.textColor
                        opacity: 0.55
                        font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    FileDialog {
        id: fileDialog
        title: i18n("Choose an alarm sound")
        fileMode: FileDialog.OpenFile
        nameFilters: [
            i18n("Audio files (*.mp3 *.m4a *.aac *.wav *.ogg *.oga *.opus *.flac)"),
            i18n("Video files (*.mp4 *.m4v *.webm *.mkv)"),
            i18n("All files (*)")
        ]
        onAccepted: sheet.chooseFile(selectedFile)
    }
}
