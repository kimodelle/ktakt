import QtQuick

import "../contents/ui" as Ui

Item {
    Item {
        id: store
        function read(key) { return ""; }
        function write(key, value) {}
    }

    Ui.ClockEngine {
        id: engine
        store: store
    }

    Timer {
        interval: 1500
        running: true
        onTriggered: {
            console.log("ENGINE_SOUNDS count=" + engine.systemSounds.length
                + " default=" + (engine.defaultSound() || {}).path);
            Qt.quit();
        }
    }
}
