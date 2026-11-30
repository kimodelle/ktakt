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

    property bool cfg_showDigitalClock: true
    property bool cfg_showAnalogueClock: false
    property bool cfg_trayIcon: true
    property string cfg_timeFormat: "system"
    property string cfg_frontCity: ""
    property string cfg_frontZone: ""

    readonly property var timeFormatValues: ["system", "12", "24"]
    readonly property var frontOptions: [{ city: "", zone: "", label: i18n("Same as Clock tab") }].concat(Util.worldCities())

    function frontClockIndex() {
        if (!page.cfg_frontZone) {
            return 0;
        }
        for (var i = 1; i < page.frontOptions.length; ++i) {
            if (page.frontOptions[i].zone === page.cfg_frontZone) {
                return i;
            }
        }
        return 0;
    }

    // Exactly one clock face is shown: selecting one clears the other.
    property bool updatingChecks: false

    Component.onCompleted: syncChecks()
    onCfg_showDigitalClockChanged: syncChecks()
    onCfg_showAnalogueClockChanged: syncChecks()

    function syncChecks() {
        if (page.updatingChecks) {
            return;
        }
        page.updatingChecks = true;
        var analogue = page.cfg_showAnalogueClock === true;
        digitalCheck.checked = !analogue;
        analogueCheck.checked = analogue;
        page.updatingChecks = false;
    }

    function chooseDigital() {
        if (page.updatingChecks) {
            return;
        }
        page.updatingChecks = true;
        digitalCheck.checked = true;
        analogueCheck.checked = false;
        page.cfg_showDigitalClock = true;
        page.cfg_showAnalogueClock = false;
        page.updatingChecks = false;
    }

    function chooseAnalogue() {
        if (page.updatingChecks) {
            return;
        }
        page.updatingChecks = true;
        digitalCheck.checked = false;
        analogueCheck.checked = true;
        page.cfg_showDigitalClock = false;
        page.cfg_showAnalogueClock = true;
        page.updatingChecks = false;
    }

    Kirigami.FormLayout {
        width: parent.width

        ColumnLayout {
            Kirigami.FormData.label: i18n("Time format:")
            spacing: 0

            QQC2.RadioButton {
                objectName: "timeFormatSystem"
                text: i18n("System default")
                checked: page.cfg_timeFormat !== "12" && page.cfg_timeFormat !== "24"
                onClicked: page.cfg_timeFormat = "system"
            }

            QQC2.RadioButton {
                objectName: "timeFormat12"
                text: i18n("12-hour")
                checked: page.cfg_timeFormat === "12"
                onClicked: page.cfg_timeFormat = "12"
            }

            QQC2.RadioButton {
                objectName: "timeFormat24"
                text: i18n("24-hour")
                checked: page.cfg_timeFormat === "24"
                onClicked: page.cfg_timeFormat = "24"
            }
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Front clock:")
            spacing: 0

            QQC2.ComboBox {
                id: frontClockCombo
                Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                model: page.frontOptions
                textRole: "label"
                currentIndex: page.frontClockIndex()
                onActivated: {
                    // The picker shows translated labels; the canonical city
                    // name and the zone are what get saved.
                    var option = page.frontOptions[index];
                    page.cfg_frontCity = option.city;
                    page.cfg_frontZone = option.zone;
                }
            }

            PlasmaComponents3.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                text: i18n("The desktop widget can show the same city as the Clock tab or a different one.")
                opacity: 0.7
                font: Kirigami.Theme.smallFont
                wrapMode: Text.WordWrap
            }
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        PlasmaComponents3.CheckBox {
            id: digitalCheck
            objectName: "showDigitalClockCheckBox"
            text: i18n("Show digital clock")
            onClicked: {
                if (page.updatingChecks) {
                    return;
                }
                if (checked) {
                    page.chooseDigital();
                } else {
                    page.chooseAnalogue();
                }
            }
        }

        PlasmaComponents3.CheckBox {
            id: analogueCheck
            objectName: "showAnalogueClockCheckBox"
            text: i18n("Show analogue clock")
            onClicked: {
                if (page.updatingChecks) {
                    return;
                }
                if (checked) {
                    page.chooseAnalogue();
                } else {
                    page.chooseDigital();
                }
            }
        }

        PlasmaComponents3.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            text: i18n("The desktop widget shows one clock face; selecting one clears the other.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
            wrapMode: Text.WordWrap
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        PlasmaComponents3.CheckBox {
            id: trayCheck
            objectName: "showInTrayCheckBox"
            text: i18n("Show KTakt in the system tray")
            checked: page.cfg_trayIcon
            onToggled: page.cfg_trayIcon = checked
        }

        PlasmaComponents3.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            text: i18n("Unchecking puts KTakt on the panel and checking puts it in the system tray. Plasma cannot move a widget while it is running, so the move happens the next time Plasma starts: log out and back in to see it. Nothing restarts now, and until then KTakt stays where it is so this window and its popup keep working. Alarms, timers and settings travel with it.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
            wrapMode: Text.WordWrap
        }

    }
}
