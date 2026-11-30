import QtQuick
import org.kde.kirigami as Kirigami
import "../contents/ui" as ClockUi

Item {
    width: 500
    height: 700

    QtObject {
        id: mockEngine
        property var now: new Date()
        property var worldClocks: [{ city: "Berlin", zone: "Europe/Berlin" }]
        function addWorldClock() {}
        function removeWorldClock() {}
    }

    ClockUi.ClockPage {
        id: page
        anchors.fill: parent
        engine: mockEngine
        showDigital: true
        showAnalogue: false
    }

    function walk(item, out) {
        for (var i = 0; i < item.children.length; ++i) {
            var child = item.children[i];
            if (child.text !== undefined && child.text !== "") {
                out.push("TEXT[" + child.text + "]");
            }
            if (child.children) {
                walk(child, out);
            }
        }
    }

    Timer {
        interval: 1200
        running: true
        onTriggered: {
            var out = [];
            walk(page, out);
            console.log("PAGE_TEXTS " + out.join(" "));
            console.log("PAGE_NOW " + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm:ss"));
            Qt.quit();
        }
    }
}
