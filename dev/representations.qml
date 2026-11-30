/*
    Renders the panel representation and the Configure → General page so their
    layout can be inspected without a live panel or config dialog.
*/

import QtQuick
import QtQuick.Window

import "../contents/ui" as Ui

Window {
    id: win
    width: 520
    height: 780
    visible: true
    color: "#20242a"
    title: "Clock representations"

    Ui.ClockEngine {
        id: engine
    }

    Column {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 16

        Rectangle {
            width: parent.width
            height: 48
            radius: 10
            color: "#2d333b"

            Ui.CompactRepresentation {
                anchors.centerIn: parent
                engine: engine
            }
        }

        Loader {
            id: configLoader
            width: parent.width
            height: parent.height - 64 - 16
            source: "../contents/ui/configGeneral.qml"
        }
    }

    Timer {
        interval: 1500
        running: true
        onTriggered: {
            win.contentItem.grabToImage(function (result) {
                console.log("SHOT representations saved=" + result.saveToFile("/tmp/plasma-clock-representations.png"));
            });
        }
    }

    Timer {
        interval: 2500
        running: true
        onTriggered: Qt.quit()
    }
}
