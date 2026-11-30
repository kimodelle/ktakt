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
    id: overlay
    property var engine: null
    property bool shown: engine ? engine.ringing : false

    visible: shown
    z: 100

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.96)
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - Kirigami.Units.gridUnit * 2, Kirigami.Units.gridUnit * 20)
        spacing: Kirigami.Units.largeSpacing

        Kirigami.Icon {
            source: "clock"
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Kirigami.Units.iconSizes.huge
            Layout.preferredHeight: Kirigami.Units.iconSizes.huge
            color: Kirigami.Theme.highlightColor
            opacity: 0.9

            SequentialAnimation on opacity {
                running: overlay.shown
                loops: Animation.Infinite
                NumberAnimation {
                    to: 0.35
                    duration: 800
                    easing.type: Easing.InOutQuad
                }
                NumberAnimation {
                    to: 1.0
                    duration: 800
                    easing.type: Easing.InOutQuad
                }
            }
        }

        QQC2.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: overlay.engine ? overlay.engine.ringTitle : ""
            color: "white"
            font.pixelSize: Math.round(overlay.width * 0.16)
            font.weight: Font.Light
        }

        QQC2.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: overlay.engine ? overlay.engine.ringSubtitle : ""
            visible: text.length > 0
            color: "white"
            opacity: 0.8
            font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.2
            elide: Text.ElideRight
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            horizontalAlignment: Text.AlignHCenter
            text: overlay.engine ? Util.soundSummary(overlay.engine.ringSound) : ""
            visible: overlay.engine !== null && overlay.engine.ringKind !== "timer"
            color: "white"
            opacity: 0.55
            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            QQC2.Button {
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 2.4
                text: overlay.engine && overlay.engine.ringKind === "timer"
                    ? i18n("Snooze 5 min")
                    : i18n("Snooze %1 min", overlay.engine ? overlay.engine.ringSnoozeMinutes : 10)
                onClicked: if (overlay.engine) overlay.engine.snooze()
            }

            QQC2.Button {
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 2.4
                text: i18n("Stop")
                highlighted: true
                onClicked: if (overlay.engine) overlay.engine.stopRinging()
            }
        }
    }
}
