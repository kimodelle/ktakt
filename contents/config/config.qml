/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick

import org.kde.plasma.configuration

import "../ui/util.js" as Util

ConfigModel {
    // util.js cannot call i18n() itself; the city labels in the pickers need it.
    Component.onCompleted: Util.setTranslator(function (text, arg1, arg2) {
        if (arg2 !== undefined) {
            return i18n(text, arg1, arg2);
        }
        return arg1 === undefined ? i18n(text) : i18n(text, arg1);
    })

    ConfigCategory {
        name: i18n("General")
        icon: "preferences-system"
        source: "configGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Alarms")
        icon: "alarm"
        source: "configAlarms.qml"
    }
    ConfigCategory {
        name: i18n("Timer")
        icon: "timer"
        source: "configTimer.qml"
    }
}
