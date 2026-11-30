/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.plasmoid

import "util.js" as Util

/*
    Desktop (Planar) view. It is a clock first, with an explicit menu that
    opens the alarm, timer and stopwatch pages of the full app.
*/
Item {
    id: desktop

    property var engine: null
    property bool showDigital: true
    property bool showAnalogue: false
    property string cityName: "Berlin"

    signal alarmRequested()

    readonly property var now: desktop.engine ? desktop.engine.now : new Date()
    readonly property string zoneOffset: zoneClock.timeZoneOffset
    readonly property var zoneNow: desktop.zoneOffset.length > 0
        ? Util.zoneDate(desktop.now, desktop.zoneOffset)
        : desktop.now
    readonly property bool digitalVisible: desktop.showDigital || !desktop.showAnalogue
    readonly property bool analogueVisible: desktop.showAnalogue
    readonly property bool menuVisible: desktop.height >= Kirigami.Units.gridUnit * 8
    // Scales with the applet geometry instead of a fixed size, so resizing
    // the widget resizes the clock with it.
    readonly property real timeSize: Math.max(18, Math.min(
        desktop.width * (desktop.analogueVisible ? 0.22 : 0.26),
        desktop.height * (desktop.menuVisible ? 0.28 : 0.42),
        Kirigami.Units.gridUnit * (desktop.analogueVisible ? 3.4 : 4.0)))
    readonly property string timeText: {
        var date = desktop.zoneNow;
        var text = Util.formatClock(date.getHours(), date.getMinutes());
        if (!Util.is24Hour()) {
            text += " " + Util.meridiem(date.getHours());
        }
        return text;
    }

    PlasmaClock.Clock {
        id: zoneClock
        timeZone: desktop.engine ? desktop.engine.faceZone : "Europe/Berlin"
        trackSeconds: false
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: desktop.alarmRequested()
    }

    Kirigami.Icon {
        id: settingsIcon
        objectName: "settingsButton"
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.smallSpacing
        source: "configure"
        implicitWidth: Kirigami.Units.iconSizes.smallMedium
        implicitHeight: Kirigami.Units.iconSizes.smallMedium
        opacity: settingsClickArea.containsMouse ? 1.0 : 0.75
        Accessible.name: i18n("Configure Clock")
        Accessible.role: Accessible.Button

        MouseArea {
            id: settingsClickArea
            anchors.fill: parent
            anchors.margins: -Kirigami.Units.smallSpacing
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Plasmoid.internalAction("configure").trigger()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.gridUnit * 0.7
        spacing: Kirigami.Units.smallSpacing

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Util.cityLabel(desktop.cityName).toUpperCase()
            color: Kirigami.Theme.textColor
            opacity: 0.55
            font.pixelSize: Math.max(9, Math.round(desktop.timeSize * 0.11))
            font.letterSpacing: 1
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Kirigami.Units.gridUnit * 0.5

            Item {
                visible: desktop.analogueVisible
                Layout.fillWidth: !desktop.digitalVisible
                Layout.fillHeight: true
                Layout.preferredWidth: desktop.digitalVisible
                    ? Math.min(desktop.width * 0.45, desktop.height)
                    : 0
                Layout.minimumWidth: desktop.digitalVisible ? Kirigami.Units.gridUnit * 4 : 0

                AnalogueClock {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height)
                    height: width
                    engine: desktop.engine
                    timeZoneOffset: desktop.zoneOffset
                }
            }

            ColumnLayout {
                visible: desktop.digitalVisible
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                Text {
                    objectName: "faceTimeLabel"
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: desktop.timeText
                    color: Kirigami.Theme.textColor
                    font.pixelSize: desktop.timeSize
                    font.weight: Font.Light
                    fontSizeMode: Text.Fit
                    minimumPixelSize: 16
                    wrapMode: Text.NoWrap
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatDateTime(desktop.zoneNow, "dddd, d MMMM")
                    color: Kirigami.Theme.textColor
                    opacity: 0.6
                    font.pixelSize: Math.max(10, Math.round(desktop.timeSize * 0.16))
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: Kirigami.Units.smallSpacing
                    horizontalAlignment: Text.AlignHCenter
                    visible: desktop.engine && desktop.engine.nextAlarmText.length > 0
                    text: desktop.engine ? desktop.engine.nextAlarmText : ""
                    color: Kirigami.Theme.highlightColor
                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: desktop.menuVisible
            spacing: Kirigami.Units.smallSpacing

            QQC2.Button {
                Layout.fillWidth: true
                text: i18n("FUNCTIONS")
                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                onClicked: desktop.alarmRequested()
            }
        }
    }
}
