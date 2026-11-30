import QtQuick

import "../contents/ui" as Ui

Item {
    width: 500
    height: 900

    Item {
        id: store
        function read(key) { return ""; }
        function write(key, value) {}
    }

    Ui.ClockEngine {
        id: engine
        store: store
    }

    Ui.ClockApp {
        id: app
        anchors.fill: parent
        engine: engine
    }

    function findSheet(item) {
        if (item.systemRows !== undefined && item.draft !== undefined) {
            return item;
        }
        for (var i = 0; i < item.children.length; ++i) {
            var found = findSheet(item.children[i]);
            if (found) {
                return found;
            }
        }
        return null;
    }

    Timer {
        interval: 2000
        running: true
        onTriggered: {
            var sheet = findSheet(app);
            console.log("SHEET found=" + (sheet !== null)
                + " engine=" + (sheet && sheet.engine ? "yes" : "no")
                + " engineSounds=" + (sheet && sheet.engine ? sheet.engine.systemSounds.length : -1));
            if (sheet) {
                sheet.open();
                console.log("SHEET rows=" + sheet.systemRows.length + " mode=" + sheet.mode);
            }
            Qt.quit();
        }
    }
}
