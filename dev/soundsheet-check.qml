import QtQuick
import QtQuick.Window

import "../contents/ui" as Ui

Window {
    id: win
    width: 470
    height: 840
    visible: true
    color: "#1b1e20"

    QtObject {
        id: stub
        property var systemSounds: [
            { path: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga", name: "Alarm clock elapsed", group: "freedesktop/stereo" },
            { path: "/usr/share/sounds/freedesktop/stereo/bell.oga", name: "Bell", group: "freedesktop/stereo" },
            { path: "/usr/share/sounds/freedesktop/stereo/complete.oga", name: "Complete", group: "freedesktop/stereo" },
            { path: "/usr/share/sounds/freedesktop/stereo/dialog-information.oga", name: "Dialog information", group: "freedesktop/stereo" },
            { path: "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga", name: "Message new instant", group: "freedesktop/stereo" },
            { path: "/usr/share/sounds/oxygen/stereo/message-attention.ogg", name: "Message attention", group: "oxygen/stereo" },
            { path: "/usr/share/sounds/oxygen/stereo/phone-incoming-call.ogg", name: "Phone incoming call", group: "oxygen/stereo" }
        ]
        property var recentSounds: []
        property bool previewing: false
        function defaultSound() { return systemSounds[0]; }
        function previewSound() {}
        function stopPreview() {}
        function addRecentSound() {}
    }

    Ui.SoundSheet {
        id: sheet
        anchors.fill: parent
        engine: stub
        config: ({ kind: "system", path: stub.systemSounds[0].path, name: stub.systemSounds[0].name, repeat: 1 })
        Component.onCompleted: open()
    }

    Timer {
        interval: 900
        running: true
        onTriggered: {
            console.log("SHEET_ROWS=" + sheet.systemRows.length + " mode=" + sheet.mode);
            win.contentItem.grabToImage(function (result) {
                console.log("SHOT saved=" + result.saveToFile("/tmp/plasma-clock-soundsheet.png"));
                Qt.quit();
            });
        }
    }
}
