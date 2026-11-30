/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.clock as PlasmaClock

import "util.js" as Util

Item {
    id: page
    property var engine: null
    property bool addSheetOpen: false
    property bool renameOpen: false
    property string renameTarget: "home"
    property string renameZone: ""

    // Display options from Settings → General.
    property bool showDigital: true
    property bool showAnalogue: false
    property string cityName: "Berlin"

    readonly property bool digitalVisible: page.showDigital || !page.showAnalogue
    readonly property string homeCity: page.engine ? page.engine.homeCity : page.cityName
    readonly property bool homeVisible: page.engine ? page.engine.homeVisible : true
    readonly property var worldClocks: page.engine ? page.engine.worldClocks : []
    readonly property string homeZone: page.engine ? page.engine.homeZone : "Europe/Berlin"
    readonly property string homeOffset: homeZoneClock.timeZoneOffset
    readonly property var homeNow: {
        var at = page.engine ? page.engine.now : new Date();
        return page.homeOffset.length > 0 ? Util.zoneDate(at, page.homeOffset) : at;
    }

    readonly property var cities: Util.worldCities()

    function openRename(target, city, zone) {
        page.renameTarget = target;
        page.renameZone = zone;
        renameField.text = Util.cityLabel(city);
        page.renameOpen = true;
        renameField.forceActiveFocus();
        renameField.selectAll();
    }

    function commitRename() {
        var typed = renameField.text.trim();
        if (typed.length === 0 || !page.engine) {
            return;
        }
        // A known city keeps its canonical name in the settings, so its label
        // can keep following the interface language; anything else is kept as typed.
        var name = Util.canonicalCity(typed);
        if (page.renameTarget === "home") {
            var zone = "";
            for (var i = 0; i < page.cities.length; ++i) {
                if (page.cities[i].city === name) {
                    zone = page.cities[i].zone;
                    break;
                }
            }
            page.engine.setHomeCity(name, zone);
        } else {
            page.engine.renameWorldClock(page.renameZone, name);
        }
        page.renameOpen = false;
    }

    // Supplies the UTC offset used by the first clock.
    PlasmaClock.Clock {
        id: homeZoneClock
        timeZone: page.homeZone
        trackSeconds: false
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.gridUnit
        anchors.rightMargin: Kirigami.Units.gridUnit
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 0.5
        }

        // The local clock: labelled, analogue first, managed by right click.
        Rectangle {
            id: homeCard
            Layout.fillWidth: true
            Layout.preferredHeight: homeColumn.implicitHeight
            visible: page.homeVisible
            color: "transparent"

            ColumnLayout {
                id: homeColumn
                width: parent.width
                spacing: 0

                QQC2.Label {
                    objectName: "homeCityLabel"
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Util.cityLabel(page.homeCity).toUpperCase()
                    color: Kirigami.Theme.textColor
                    opacity: 0.55
                    font.pixelSize: Math.max(9, Math.round(Kirigami.Theme.defaultFont.pixelSize * 0.9))
                    font.letterSpacing: 1
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 9
                    visible: page.showAnalogue

                    AnalogueClock {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height)
                        height: width
                        engine: page.engine
                        timeZoneOffset: page.homeOffset
                    }
                }

                QQC2.Label {
                    objectName: "homeTimeLabel"
                    Layout.fillWidth: true
                    visible: page.digitalVisible
                    horizontalAlignment: Text.AlignHCenter
                    text: page.engine ? Util.formatClock(page.homeNow.getHours(), page.homeNow.getMinutes()) : "--:--"
                    color: Kirigami.Theme.textColor
                    font.pixelSize: Math.round(width * 0.24)
                    font.weight: Font.Light
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: page.engine ? Qt.formatDateTime(page.homeNow, "dddd, d MMMM") : ""
                    color: Kirigami.Theme.textColor
                    opacity: 0.6
                    font.pixelSize: Kirigami.Theme.defaultFont.pixelSize
                    bottomPadding: Kirigami.Units.largeSpacing
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: homeMenu.popup()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)
        }

        ListView {
            id: clockList
            Layout.fillWidth: true
            Layout.fillHeight: true
            topMargin: Kirigami.Units.smallSpacing
            clip: true
            spacing: 2
            model: page.worldClocks

            delegate: Item {
                id: cityRow
                required property var modelData
                required property int index

                width: clockList.width
                height: Kirigami.Units.gridUnit * 3.2

                PlasmaClock.Clock {
                    id: zoneClock
                    timeZone: cityRow.modelData.zone
                    trackSeconds: false
                }

                RowLayout {
                    anchors.fill: parent
                    spacing: Kirigami.Units.smallSpacing

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0

                        QQC2.Label {
                            text: Util.cityLabel(cityRow.modelData.city)
                            color: Kirigami.Theme.textColor
                            font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.15
                        }

                        RowLayout {
                            spacing: Kirigami.Units.smallSpacing

                            QQC2.Label {
                                text: Util.formatZoneTime(page.engine ? page.engine.now : new Date(), zoneClock.timeZoneOffset)
                                color: Kirigami.Theme.textColor
                                font.pixelSize: Math.round(Kirigami.Units.gridUnit * 1.5)
                                font.weight: Font.Light
                            }

                            QQC2.Label {
                                Layout.alignment: Qt.AlignBaseline
                                text: {
                                    var now = page.engine ? page.engine.now : new Date();
                                    var day = Util.zoneDayLabel(Util.zoneDate(now, zoneClock.timeZoneOffset), now);
                                    var parts = [];
                                    if (day.length > 0) {
                                        parts.push(day);
                                    }
                                    parts.push(zoneClock.timeZoneOffset);
                                    return parts.join(" · ");
                                }
                                color: Kirigami.Theme.textColor
                                opacity: 0.55
                                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                            }
                        }
                    }

                    QQC2.ToolButton {
                        icon.name: "delete"
                        display: QQC2.AbstractButton.IconOnly
                        Accessible.name: i18n("Remove clock")
                        onClicked: if (page.engine) page.engine.removeWorldClock(cityRow.modelData.zone)
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton
                    onClicked: rowMenu.popup()
                }

                QQC2.Menu {
                    id: rowMenu

                    QQC2.MenuItem {
                        text: i18n("Rename…")
                        icon.name: "edit-rename"
                        onTriggered: page.openRename("world", cityRow.modelData.city, cityRow.modelData.zone)
                    }
                    QQC2.MenuItem {
                        text: i18n("Move up")
                        icon.name: "go-up"
                        enabled: cityRow.index > 0
                        onTriggered: if (page.engine) page.engine.moveWorldClock(cityRow.modelData.zone, -1)
                    }
                    QQC2.MenuItem {
                        text: i18n("Move down")
                        icon.name: "go-down"
                        enabled: cityRow.index < clockList.count - 1
                        onTriggered: if (page.engine) page.engine.moveWorldClock(cityRow.modelData.zone, 1)
                    }
                    QQC2.MenuSeparator {}
                    QQC2.MenuItem {
                        text: i18n("Remove")
                        icon.name: "edit-delete"
                        onTriggered: if (page.engine) page.engine.removeWorldClock(cityRow.modelData.zone)
                    }
                }
            }
        }

        QQC2.Button {
            Layout.fillWidth: true
            Layout.bottomMargin: Kirigami.Units.gridUnit * 0.75
            text: i18n("Add city")
            icon.name: "list-add"
            onClicked: page.addSheetOpen = true
        }
    }

    QQC2.Menu {
        id: homeMenu

        QQC2.MenuItem {
            text: i18n("Rename clock…")
            icon.name: "edit-rename"
            onTriggered: page.openRename("home", page.homeCity, "")
        }
        QQC2.MenuItem {
            text: i18n("Remove clock")
            icon.name: "edit-delete"
            onTriggered: if (page.engine) page.engine.setHomeVisible(false)
        }
    }

    // --------------------------------------------------------- add city sheet

    Item {
        id: addSheet
        anchors.fill: parent
        visible: page.addSheetOpen
        z: 50

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.45)
            MouseArea {
                anchors.fill: parent
                onClicked: page.addSheetOpen = false
            }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.height * 0.82
            radius: Kirigami.Units.gridUnit * 0.9
            color: Kirigami.Theme.backgroundColor
            border.width: 1
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Kirigami.Units.gridUnit
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true

                    QQC2.Label {
                        Layout.fillWidth: true
                        text: i18n("Add city")
                        color: Kirigami.Theme.textColor
                        font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.3
                    }

                    QQC2.Button {
                        text: i18n("Close")
                        onClicked: page.addSheetOpen = false
                    }
                }

                QQC2.ItemDelegate {
                    Layout.fillWidth: true
                    visible: page.engine && !page.engine.homeVisible
                                            text: i18n("Local clock (%1)", Util.cityLabel(page.homeCity))
                    icon.name: "clock"
                    onClicked: {
                        if (page.engine) {
                            page.engine.setHomeVisible(true);
                        }
                        page.addSheetOpen = false;
                    }
                }

                ListView {
                    id: cityList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: page.cities

                    delegate: QQC2.ItemDelegate {
                        id: cityDelegate
                        required property var modelData
                        width: cityList.width
                        height: Kirigami.Units.gridUnit * 2.4
                        text: cityDelegate.modelData.label
                        onClicked: {
                            if (page.engine) {
                                page.engine.addWorldClock(cityDelegate.modelData);
                            }
                            page.addSheetOpen = false;
                        }
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------ rename sheet

    Item {
        id: renameSheet
        anchors.fill: parent
        visible: page.renameOpen
        z: 60

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.45)
            MouseArea {
                anchors.fill: parent
                onClicked: page.renameOpen = false
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - Kirigami.Units.gridUnit * 2, Kirigami.Units.gridUnit * 20)
            height: renameColumn.implicitHeight + Kirigami.Units.gridUnit * 2
            radius: Kirigami.Units.gridUnit * 0.9
            color: Kirigami.Theme.backgroundColor
            border.width: 1
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)

            ColumnLayout {
                id: renameColumn
                anchors.fill: parent
                anchors.margins: Kirigami.Units.gridUnit
                spacing: Kirigami.Units.smallSpacing

                QQC2.Label {
                    Layout.fillWidth: true
                    text: page.renameTarget === "home" ? i18n("Rename clock") : i18n("Rename world clock")
                    color: Kirigami.Theme.textColor
                    font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.15
                }

                QQC2.TextField {
                    id: renameField
                    Layout.fillWidth: true
                    placeholderText: i18n("Clock name")
                    onAccepted: page.commitRename()
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.Button {
                        Layout.fillWidth: true
                        text: i18n("Cancel")
                        onClicked: page.renameOpen = false
                    }

                    QQC2.Button {
                        Layout.fillWidth: true
                        text: i18n("Save")
                        highlighted: true
                        enabled: renameField.text.trim().length > 0
                        onClicked: page.commitRename()
                    }
                }
            }
        }
    }
}
