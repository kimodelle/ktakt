/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

import "util.js" as Util

KCM.SimpleKCM {
    id: page

    // Same configuration key the in-app timer sound picker writes.
    property string cfg_timerSoundJson: ""
    property string cfg_timerMode: "multiple"
    property string selectedPath: ""
    property real repeatSeconds: 1

    readonly property bool customSound: page.selectedPath.length > 0

    Component.onCompleted: parseConfig()
    onCfg_timerSoundJsonChanged: parseConfig()

    function parseConfig() {
        var parsed = null;
        try {
            parsed = JSON.parse(page.cfg_timerSoundJson || "null");
        } catch (e) {
            parsed = null;
        }
        if (parsed && parsed.path) {
            page.selectedPath = parsed.path;
            page.repeatSeconds = Number(parsed.repeat) > 0 ? Number(parsed.repeat) : 1;
        } else {
            page.selectedPath = "";
            page.repeatSeconds = 1;
        }
    }

    function commit() {
        if (!page.customSound) {
            page.cfg_timerSoundJson = "";
            return;
        }
        page.cfg_timerSoundJson = JSON.stringify({
            kind: "system",
            path: page.selectedPath,
            name: Util.prettyName(page.selectedPath),
            repeat: page.repeatSeconds,
            plays: 3,
            indefinite: false
        });
    }

    ListModel {
        id: soundModel
    }

    SystemSoundScanner {
        id: nativeSounds
        onUpdated: function (list) {
            soundModel.clear();
            soundModel.append({ path: "", name: i18n("Default sound") });
            for (var i = 0; i < list.length; ++i) {
                soundModel.append({ path: list[i].path, name: list[i].name });
            }
        }
    }

    Kirigami.FormLayout {
        width: parent.width

        ColumnLayout {
            Kirigami.FormData.label: i18n("Timer mode:")

            QQC2.RadioButton {
                text: i18n("Single timer")
                checked: page.cfg_timerMode !== "multiple"
                onClicked: page.cfg_timerMode = "single"
            }

            QQC2.RadioButton {
                text: i18n("Multiple timers")
                checked: page.cfg_timerMode === "multiple"
                onClicked: page.cfg_timerMode = "multiple"
            }

            PlasmaComponents3.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                text: i18n("A single timer is replaced when you start a new one. Multiple timers run side by side.")
                opacity: 0.7
                font: Kirigami.Theme.smallFont
                wrapMode: Text.WordWrap
            }
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Timer sound:")
            spacing: 0

            Rectangle {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 20
                Layout.preferredHeight: Kirigami.Units.gridUnit * 10
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2)
                radius: Kirigami.Units.smallSpacing

                ListView {
                    id: soundList
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.smallSpacing
                    clip: true
                    model: soundModel

                    delegate: QQC2.RadioButton {
                        required property string name
                        required property string path
                        width: ListView.view.width
                        text: name
                        checked: page.selectedPath === path
                        onClicked: {
                            page.selectedPath = path;
                            page.commit();
                        }
                    }
                }
            }
        }

        Flow {
            Kirigami.FormData.label: i18n("Repeat interval:")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 20
            enabled: page.customSound
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: [0.5, 1, 2, 3, 5, 10]

                QQC2.RadioButton {
                    required property var modelData
                    text: Util.repeatSecondsText(modelData)
                    checked: Math.abs(page.repeatSeconds - modelData) < 0.001
                    onClicked: {
                        page.repeatSeconds = modelData;
                        page.commit();
                    }
                }
            }
        }

        PlasmaComponents3.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            text: i18n("A timer sound repeats at this interval until you stop it.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
            wrapMode: Text.WordWrap
        }
    }
}
