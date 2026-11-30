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

    Flickable {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.gridUnit
        anchors.rightMargin: Kirigami.Units.gridUnit
        contentWidth: width
        contentHeight: stopwatchColumn.implicitHeight + Kirigami.Units.gridUnit
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: stopwatchColumn
            width: parent.width
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: 3

                Rectangle {
                    id: card
                    required property int index

                    Layout.fillWidth: true
                    Layout.topMargin: card.index === 0 ? Kirigami.Units.smallSpacing : 0
                    implicitHeight: cardColumn.implicitHeight + Kirigami.Units.gridUnit * 1.2
                    radius: Kirigami.Units.gridUnit * 0.6
                    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.05)

                    readonly property var state: page.engine
                        ? page.engine.stopwatchAt(card.index)
                        : ({ label: "", running: false, baseMs: 0, startedAt: 0, laps: [] })
                    readonly property bool running: state.running
                    readonly property bool started: page.engine
                        ? (page.engine.stopwatchElapsed[card.index] > 0 || state.laps.length > 0 || running)
                        : false

                    ColumnLayout {
                        id: cardColumn
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.gridUnit * 0.6
                        spacing: Kirigami.Units.smallSpacing

                        RowLayout {
                            Layout.fillWidth: true

                            QQC2.TextField {
                                Layout.fillWidth: true
                                placeholderText: i18n("Stopwatch %1", card.index + 1)
                                text: card.state.label || ""
                                background: null
                                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                                Accessible.name: i18n("Stopwatch name")
                                onEditingFinished: if (page.engine) {
                                    page.engine.setStopwatchLabel(card.index, text.trim());
                                }
                            }

                            QQC2.Label {
                                visible: card.state.laps.length > 0
                                text: i18np("%1 lap", "%1 laps", card.state.laps.length)
                                color: Kirigami.Theme.textColor
                                opacity: 0.4
                                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing

                            QQC2.Label {
                                Layout.fillWidth: true
                                text: page.engine ? Util.stopwatchText(page.engine.stopwatchElapsed[card.index]) : "00:00.00"
                                color: Kirigami.Theme.textColor
                                font.pixelSize: Math.round(Math.min(card.width * 0.16, Kirigami.Units.gridUnit * 2.3))
                                font.weight: Font.Light
                                font.family: "monospace"
                            }

                            QQC2.Button {
                                implicitHeight: Kirigami.Units.gridUnit * 2.1
                                text: card.running ? i18n("Pause") : i18n("Start")
                                icon.name: card.running ? "chronometer-pause" : "chronometer-start"
                                highlighted: !card.running
                                onClicked: {
                                    if (!page.engine) {
                                        return;
                                    }
                                    if (card.running) {
                                        page.engine.pauseStopwatch(card.index);
                                    } else {
                                        page.engine.startStopwatch(card.index);
                                    }
                                }
                            }

                            QQC2.Button {
                                implicitHeight: Kirigami.Units.gridUnit * 2.1
                                text: card.running ? i18n("Lap") : i18n("Reset")
                                icon.name: card.running ? "chronometer-lap" : "chronometer-reset"
                                enabled: card.running || card.started
                                onClicked: {
                                    if (!page.engine) {
                                        return;
                                    }
                                    if (card.running) {
                                        page.engine.lapStopwatch(card.index);
                                    } else {
                                        page.engine.resetStopwatch(card.index);
                                    }
                                }
                            }
                        }

                        Repeater {
                            model: card.state.laps

                            RowLayout {
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true

                                QQC2.Label {
                                    Layout.fillWidth: true
                                    text: i18n("Lap %1", index + 1)
                                    color: Kirigami.Theme.textColor
                                    opacity: 0.55
                                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                                }

                                QQC2.Label {
                                    text: Util.stopwatchText(modelData.split)
                                    color: Kirigami.Theme.textColor
                                    opacity: 0.45
                                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                                    font.family: "monospace"
                                }

                                QQC2.Label {
                                    Layout.preferredWidth: Kirigami.Units.gridUnit * 4.5
                                    horizontalAlignment: Text.AlignRight
                                    text: Util.stopwatchText(modelData.total)
                                    color: Kirigami.Theme.textColor
                                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                                    font.family: "monospace"
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
