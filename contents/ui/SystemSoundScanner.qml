/*
    SPDX-FileCopyrightText: 2026 kimodelle
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import Qt.labs.folderlistmodel 2.15

import "util.js" as Util

/*
    Lists the notification sounds installed on the system without spawning a
    command: the executable data engine used before could silently return
    nothing inside the Plasma shell. Walks /usr/share/sounds → theme →
    theme/stereo, which is where freedesktop sound themes keep their files.
*/
Item {
    id: scanner
    visible: false

    readonly property var nameFilters: [
        "*.oga", "*.ogg", "*.wav", "*.mp3", "*.flac", "*.opus", "*.m4a", "*.aac"
    ]

    property var sounds: []
    property var seen: ({})
    property int loadedModels: 0

    signal updated(var list)

    FolderListModel {
        id: rootFiles
        folder: "file:///usr/share/sounds"
        showDirs: false
        showFiles: true
        nameFilters: scanner.nameFilters
        onStatusChanged: scanner.take(rootFiles, status === FolderListModel.Ready)
    }

    FolderListModel {
        id: rootDirs
        folder: "file:///usr/share/sounds"
        showDirs: true
        showFiles: false
        showDotAndDotDot: false
    }

    Repeater {
        model: rootDirs

        delegate: Item {
            id: themeEntry
            required property string filePath

            FolderListModel {
                id: themeFiles
                folder: "file://" + themeEntry.filePath
                showDirs: false
                showFiles: true
                nameFilters: scanner.nameFilters
                onStatusChanged: scanner.take(themeFiles, status === FolderListModel.Ready)
            }

            FolderListModel {
                id: themeDirs
                folder: "file://" + themeEntry.filePath
                showDirs: true
                showFiles: false
                showDotAndDotDot: false
            }

            Repeater {
                model: themeDirs

                delegate: Item {
                    id: subEntry
                    required property string filePath

                    FolderListModel {
                        id: subFiles
                        folder: "file://" + subEntry.filePath
                        showFiles: true
                        showDirs: false
                        nameFilters: scanner.nameFilters
                        onStatusChanged: scanner.take(subFiles, status === FolderListModel.Ready)
                    }
                }
            }
        }
    }

    function take(model, ready) {
        if (!ready) {
            return;
        }
        scanner.loadedModels += 1;
        var changed = false;
        for (var i = 0; i < model.count; ++i) {
            var path = model.get(i, "filePath");
            if (path && !scanner.seen[path]) {
                scanner.seen[path] = true;
                changed = true;
            }
        }
        if (changed) {
            scanner.publish();
        }
    }

    function publish() {
        var list = [];
        for (var path in scanner.seen) {
            var folder = path.substring(0, path.lastIndexOf("/"));
            var group = folder.replace("/usr/share/sounds", "").replace(/^\//, "");
            if (group.length === 0) {
                group = "sounds";
            }
            list.push({
                path: path,
                name: Util.prettyName(path),
                group: group
            });
        }
        list.sort(function (a, b) {
            if (a.group === b.group) {
                return a.name.toLowerCase() < b.name.toLowerCase() ? -1 : 1;
            }
            return a.group < b.group ? -1 : 1;
        });
        scanner.sounds = list;
        scanner.updated(list);
    }
}
