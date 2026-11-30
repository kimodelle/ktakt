import QtQuick

import "../contents/ui" as Ui

Item {
    Ui.SystemSoundScanner {
        id: scanner
    }

    Timer {
        interval: 1500
        running: true
        onTriggered: {
            console.log("NATIVE_SOUNDS count=" + scanner.sounds.length
                + " models=" + scanner.loadedModels
                + " first=" + (scanner.sounds.length > 0 ? scanner.sounds[0].group + "/" + scanner.sounds[0].name : "-"));
            Qt.quit();
        }
    }
}
