import QtQuick
import QtQuick.Window

import "../contents/ui" as Ui

Window {
    id: win
    width: 560
    height: Qt.application.arguments.indexOf("tall") >= 0 ? 840 : 469
    visible: true
    color: "#1b1e20"

    QtObject {
        id: stub
        property var systemSounds: []
        property var recentSounds: []
        property bool previewing: false
        function defaultSound() {
            return stub.systemSounds.length > 0 ? stub.systemSounds[0] : ({ path: "", name: "" });
        }
        function previewSound() {}
        function stopPreview() {}
        function addRecentSound() {}
    }

    Ui.SystemSoundScanner {
        id: scanner
        onUpdated: function (list) {
            if (list.length > 0) {
                stub.systemSounds = list;
            }
        }
    }

    Ui.SoundSheet {
        id: sheet
        anchors.fill: parent
        engine: stub
        config: ({ kind: "system", path: "", name: "", repeat: 1 })
        Component.onCompleted: open()
    }

    function findList(item) {
        for (var i = 0; i < item.children.length; ++i) {
            var child = item.children[i];
            if (child.contentHeight !== undefined && child.count !== undefined && child.count > 50) {
                return child;
            }
            var nested = findList(child);
            if (nested) {
                return nested;
            }
        }
        return null;
    }

    function audit(list) {
        var groups = [];
        var names = {};
        var dupSameGroup = [];
        var prevGroup = null;
        var orderOk = true;
        var prevName = "";
        for (var i = 0; i < list.length; ++i) {
            var s = list[i];
            if (s.group !== prevGroup) {
                if (groups.indexOf(s.group) >= 0) {
                    orderOk = false;
                }
                groups.push(s.group);
                prevGroup = s.group;
                prevName = "";
            }
            if (s.name.toLowerCase() < prevName.toLowerCase()) {
                orderOk = false;
            }
            prevName = s.name;
            var key = s.group + "|" + s.name.toLowerCase();
            if (names[key]) {
                dupSameGroup.push(key);
            }
            names[key] = true;
        }
        console.log("AUDIT count=" + list.length
            + " groups=" + groups.join(",")
            + " orderOk=" + orderOk
            + " dupSameGroup=" + dupSameGroup.length + (dupSameGroup.length ? " [" + dupSameGroup.slice(0, 5).join(" ; ") + "]" : ""));
    }

    Timer {
        interval: 2500
        running: true
        onTriggered: {
            audit(stub.systemSounds);
            var list = findList(win.contentItem);
            if (!list) {
                console.log("AUDIT noList");
                Qt.quit();
                return;
            }
            console.log("LIST h=" + Math.round(list.height) + " contentH=" + Math.round(list.contentHeight)
                + " count=" + list.count + " y=" + Math.round(list.contentY)
                + " repeatOpen=" + sheet.repeatOpen + " winH=" + win.height);
            win.contentItem.grabToImage(function (result) {
                console.log("SHOT top=" + result.saveToFile("/tmp/plasma-clock-real-sounds-top-" + win.height + ".png"));
                list.contentY = list.contentHeight - list.height;
                console.log("LIST scrolled y=" + Math.round(list.contentY));
                win.contentItem.grabToImage(function (result2) {
                    console.log("SHOT bottom=" + result2.saveToFile("/tmp/plasma-clock-real-sounds-bottom-" + win.height + ".png"));
                    Qt.quit();
                });
            });
        }
    }
}
