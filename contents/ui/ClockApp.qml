/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

Item {
    id: app

    property var engine: null
    property int currentTab: 0
    property bool editorShown: false
    property var editorAlarm: ({})
    property alias editor: alarmEditor

    // Clock display options, configured in Settings → General.
    property bool showDigitalClock: true
    property bool showAnalogueClock: false
    property string cityName: "Berlin"
    // Shown when the app is opened from the desktop clock widget.
    property bool showHomeButton: false

    signal homeRequested()

    function showTab(index) {
        app.currentTab = index;
    }

    readonly property var tabTitles: [i18n("Alarm"), i18n("Clock"), i18n("Timer"), i18n("Stopwatch")]
    readonly property var tabIcons: ["alarm", "clock", "timer", "stopwatch"]
    readonly property real margin: Kirigami.Units.gridUnit * 0.9
    readonly property real navHeight: Kirigami.Units.gridUnit * 3.4

    readonly property string headerTitle: tabTitles[currentTab]
    readonly property string headerSubtitle: {
        if (!engine) {
            return "";
        }
        if (currentTab === 0) {
            return engine.nextAlarmText;
        }
        return "";
    }

    function createAlarm() {
        if (!engine) {
            return;
        }
        editorAlarm = engine.newAlarm();
        editorShown = true;
        alarmEditor.open();
    }

    function editAlarm(alarm) {
        editorAlarm = alarm;
        editorShown = true;
        alarmEditor.open();
    }

    Rectangle {
        anchors.fill: parent
        color: Kirigami.Theme.backgroundColor

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: headerColumn.implicitHeight + app.margin * 1.4

                QQC2.ToolButton {
                    id: homeButton
                    objectName: "homeButton"
                    visible: app.showHomeButton
                    anchors.left: parent.left
                    anchors.leftMargin: app.margin
                    anchors.verticalCenter: parent.verticalCenter
                    icon.name: "go-previous"
                    display: QQC2.AbstractButton.IconOnly
                    Accessible.name: i18n("Back to the clock")
                    onClicked: app.homeRequested()
                }

                ColumnLayout {
                    id: headerColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: app.margin + (app.showHomeButton ? homeButton.width + Kirigami.Units.smallSpacing : 0)
                    anchors.rightMargin: app.margin
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    QQC2.Label {
                        objectName: "headerTitle"
                        text: app.headerTitle
                        color: Kirigami.Theme.textColor
                        font.pixelSize: Math.round(Kirigami.Theme.defaultFont.pixelSize * 1.45)
                        font.weight: Font.Medium
                    }

                    QQC2.Label {
                        visible: app.headerSubtitle.length > 0
                        text: app.headerSubtitle
                        color: Kirigami.Theme.textColor
                        opacity: 0.55
                        font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                    }
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: app.currentTab

                AlarmPage {
                    engine: app.engine
                    onEditRequested: function (alarm) {
                        app.editAlarm(alarm);
                    }
                    onAddRequested: app.createAlarm()
                }

                ClockPage {
                    engine: app.engine
                    showDigital: app.showDigitalClock
                    showAnalogue: app.showAnalogueClock
                    cityName: app.cityName
                }

                TimerPage {
                    engine: app.engine
                }

                StopwatchPage {
                    engine: app.engine
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: app.navHeight
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.04)

                RowLayout {
                    anchors.fill: parent
                    spacing: 0

                    Repeater {
                        model: 4

                        Item {
                            id: navItem
                            required property int index
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 3

                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: Kirigami.Units.gridUnit * 2.4
                                    implicitHeight: Kirigami.Units.gridUnit * 1.6

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: parent.width
                                        height: Kirigami.Units.gridUnit * 1.4
                                        radius: height / 2
                                        color: Kirigami.Theme.highlightColor
                                        opacity: app.currentTab === navItem.index ? 0.18 : 0.0

                                        Behavior on opacity {
                                            NumberAnimation {
                                                duration: 120
                                            }
                                        }
                                    }

                                    NavIcon {
                                        anchors.centerIn: parent
                                        kind: app.tabIcons[navItem.index]
                                        color: app.currentTab === navItem.index ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                                        opacity: app.currentTab === navItem.index ? 1.0 : 0.6
                                        implicitWidth: Kirigami.Units.gridUnit * 1.15
                                        implicitHeight: Kirigami.Units.gridUnit * 1.15
                                    }
                                }

                                QQC2.Label {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: app.tabTitles[navItem.index]
                                    color: app.currentTab === navItem.index ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                                    opacity: app.currentTab === navItem.index ? 1.0 : 0.6
                                    font.pixelSize: Math.max(9, Kirigami.Theme.smallFont.pixelSize * 0.95)
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: app.currentTab = navItem.index
                            }
                        }
                    }
                }
            }
        }

        QQC2.RoundButton {
            id: fab
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: app.margin
            anchors.bottomMargin: app.navHeight + app.margin
            width: Kirigami.Units.gridUnit * 3
            height: Kirigami.Units.gridUnit * 3
            icon.name: "list-add"
            icon.width: Kirigami.Units.iconSizes.smallMedium
            icon.height: Kirigami.Units.iconSizes.smallMedium
            visible: app.currentTab === 0 && !app.editorShown && !(app.engine && app.engine.ringing)
            highlighted: true
            onClicked: app.createAlarm()
        }
    }

    AlarmEditor {
        id: alarmEditor
        anchors.fill: parent
        engine: app.engine
        alarm: app.editorAlarm

        onSaved: function (alarm) {
            if (app.engine) {
                app.engine.saveAlarm(alarm);
            }
        }
        onDeleted: function (alarmId) {
            if (app.engine) {
                app.engine.removeAlarm(alarmId);
            }
        }
        onClosed: app.editorShown = false
    }

    RingOverlay {
        anchors.fill: parent
        engine: app.engine
    }
}
