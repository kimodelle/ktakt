/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

KCM.SimpleKCM {
    id: page

    property alias cfg_snoozeMinutes: snoozeMinutes.value
    property alias cfg_ringVolume: ringVolume.value

    Kirigami.FormLayout {
        width: parent.width

        PlasmaComponents3.SpinBox {
            id: snoozeMinutes
            objectName: "snoozeMinutesSpinBox"
            Kirigami.FormData.label: i18n("Default snooze length:")
            from: 1
            to: 60
            editable: true
            textFromValue: function (value) {
                return i18np("%1 minute", "%1 minutes", value);
            }
        }

        PlasmaComponents3.SpinBox {
            id: ringVolume
            objectName: "ringVolumeSpinBox"
            Kirigami.FormData.label: i18n("Alarm volume:")
            from: 0
            to: 100
            stepSize: 5
            editable: true
            textFromValue: function (value) {
                return i18n("%1 %", value);
            }
        }

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            text: i18n("Each alarm chooses its own sound, repeat interval or play count in the alarm editor.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
            wrapMode: Text.WordWrap
        }
    }
}
