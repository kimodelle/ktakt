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

    signal editRequested(var alarm)
    signal addRequested()

    ListView {
        id: alarmList
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.gridUnit * 0.75
        anchors.rightMargin: Kirigami.Units.gridUnit * 0.75
        topMargin: Kirigami.Units.smallSpacing
        bottomMargin: Kirigami.Units.gridUnit * 5
        clip: true
        spacing: 2
        model: page.engine ? page.engine.sortedAlarms : []

        delegate: QQC2.ItemDelegate {
            id: row
            required property var modelData

            width: alarmList.width
            height: Kirigami.Units.gridUnit * 3.4
            hoverEnabled: true
            onClicked: page.editRequested(row.modelData)

            background: Rectangle {
                radius: Kirigami.Units.gridUnit * 0.6
                color: row.hovered ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06) : "transparent"
            }

            contentItem: RowLayout {
                spacing: Kirigami.Units.largeSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    QQC2.Label {
                        text: Util.formatClock(row.modelData.hour, row.modelData.minute)
                              + (Util.is24Hour() ? "" : " " + Util.meridiem(row.modelData.hour))
                        font.pixelSize: Math.round(Kirigami.Units.gridUnit * 1.9)
                        font.weight: Font.Light
                        color: Kirigami.Theme.textColor
                        opacity: row.modelData.enabled ? 1.0 : 0.45
                    }

                    QQC2.Label {
                        visible: text.length > 0
                        text: {
                            var parts = [];
                            if (row.modelData.label && row.modelData.label.length > 0) {
                                parts.push(row.modelData.label);
                            }
                            parts.push(Util.repeatSummary(row.modelData.days));
                            return parts.join(" · ");
                        }
                        font.pixelSize: Math.max(Kirigami.Theme.smallFont.pixelSize, 10)
                        opacity: row.modelData.enabled ? 0.7 : 0.35
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                QQC2.Switch {
                    checked: row.modelData.enabled
                    onToggled: if (page.engine) page.engine.toggleAlarm(row.modelData.id, checked)
                }
            }
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width * 0.7
        spacing: Kirigami.Units.largeSpacing
        visible: !page.engine || page.engine.sortedAlarms.length === 0

        Kirigami.Icon {
            source: "clock"
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Kirigami.Units.iconSizes.huge
            Layout.preferredHeight: Kirigami.Units.iconSizes.huge
            color: Kirigami.Theme.textColor
            opacity: 0.25
        }

        QQC2.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: i18n("No alarms")
            color: Kirigami.Theme.textColor
            opacity: 0.8
            font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.2
        }

        QQC2.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: i18n("Tap the + button to add an alarm")
            color: Kirigami.Theme.textColor
            opacity: 0.45
            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
            wrapMode: Text.WordWrap
        }
    }
}
