/*
    SPDX-FileCopyrightText: 2026 jBot
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick

import org.kde.plasma.configuration

ConfigModel {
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
