/*
    Renders the desktop clock views and the General settings page for layout
    inspection without a live desktop containment.
*/

import QtQuick
import QtQuick.Window

import "../contents/ui" as Ui

Window {
    id: win
    width: 900
    height: 2320
    visible: true
    color: "#20242a"
    title: "Desktop clock preview"

    Ui.ClockEngine {
        id: clockEngine
    }

    Column {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        Rectangle {
            width: parent.width
            height: 250
            radius: 12
            color: "#2d333b"

            Ui.DesktopClock {
                anchors.fill: parent
                engine: clockEngine
                showDigital: true
                showAnalogue: false
            }
        }

        Rectangle {
            width: parent.width
            height: 250
            radius: 12
            color: "#2d333b"

            Ui.DesktopClock {
                anchors.fill: parent
                engine: clockEngine
                showDigital: false
                showAnalogue: true
            }
        }

        Rectangle {
            width: parent.width
            height: 320
            radius: 12
            color: "#2d333b"

            Ui.DesktopClock {
                anchors.fill: parent
                engine: clockEngine
                showDigital: true
                showAnalogue: true
            }
        }

        Loader {
            width: parent.width
            height: 340
            source: "../contents/ui/configGeneral.qml"
        }

        Loader {
            width: parent.width
            height: 400
            source: "../contents/ui/configTimer.qml"
        }

        Item {
            id: appHolder
            width: 470
            height: 640

            Ui.ClockApp {
                anchors.fill: parent
                showHomeButton: true
            }
        }
    }

    Timer {
        interval: 1800
        running: true
        onTriggered: {
            win.contentItem.grabToImage(function (result) {
                console.log("SHOT desktop saved=" + result.saveToFile("/tmp/plasma-clock-desktop.png"));
            });
        }
    }

    Timer {
        interval: 2400
        running: true
        onTriggered: {
            appHolder.grabToImage(function (result) {
                console.log("SHOT app saved=" + result.saveToFile("/tmp/plasma-clock-app.png"));
            });
        }
    }

    Timer {
        interval: 3400
        running: true
        onTriggered: Qt.quit()
    }
}
