/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import "util.js" as Util

/*
    Panel representation. Every size here is derived from theme metrics only:
    binding the font or the layout to the applet's own width/height makes the
    panel-allocated size collapse to zero, which leaves an invisible applet.
*/
Item {
    id: compact

    property var engine: null

    signal clicked()

    readonly property bool verticalPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    // The panel gives the applet its full implicit width, while the system tray
    // only has room for one icon; drop the time when there is no space for it.
    readonly property bool showTime: !compact.verticalPanel && compact.width >= compact.iconSize * 2.2
    readonly property int iconSize: Kirigami.Units.iconSizes.smallMedium
    readonly property int sidePadding: Kirigami.Units.smallSpacing * 2
    readonly property string timeText: compact.engine
        ? Util.formatClock(compact.engine.now.getHours(), compact.engine.now.getMinutes())
        : ""
    readonly property real contentWidth: layout.implicitWidth + compact.sidePadding

    implicitWidth: compact.verticalPanel ? compact.iconSize + compact.sidePadding : compact.contentWidth
    implicitHeight: compact.verticalPanel ? compact.contentWidth : compact.iconSize + compact.sidePadding
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    Layout.minimumWidth: implicitWidth
    Layout.minimumHeight: implicitHeight

    RowLayout {
        id: layout
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            source: "clock"
            implicitWidth: compact.iconSize
            implicitHeight: compact.iconSize
            color: Kirigami.Theme.textColor
        }

        Text {
            visible: compact.showTime
            text: compact.timeText
            color: Kirigami.Theme.textColor
            font.pixelSize: Math.round(Math.min(compact.iconSize * 0.85, Kirigami.Theme.defaultFont.pixelSize * 1.25))
            font.weight: Font.Medium
            verticalAlignment: Text.AlignVCenter
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onClicked: compact.clicked()
    }
}
