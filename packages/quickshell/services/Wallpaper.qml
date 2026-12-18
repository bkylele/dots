pragma Singleton

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.components
import qs.services

// The user's wallpaper collection and the currently selected image.
Singleton {
    id: root

    readonly property int count: files.count
    readonly property var fitModes: [
        { name: qsTr("Crop"), fillMode: Image.PreserveAspectCrop },
        { name: qsTr("Fit"), fillMode: Image.PreserveAspectFit },
        { name: qsTr("Stretch"), fillMode: Image.Stretch }
    ]
    readonly property int currentFitIndex: (saved.fitModeIndex % fitModes.length + fitModes.length) % fitModes.length
    readonly property string fitModeName: fitModes[currentFitIndex].name
    readonly property int fillMode: fitModes[currentFitIndex].fillMode
    readonly property int currentIndex: {
        if (count === 0)
            return -1;
        const savedIndex = saved.selected === "" ? -1 : indexOfName(saved.selected);
        return savedIndex >= 0 ? savedIndex : 0;
    }
    readonly property url currentUrl: saved.selected === "" || count === 0 ? "" : urlAt(currentIndex)

    FolderListModel {
        id: files

        folder: `file://${Quickshell.shellPath("wallpapers")}/`
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"]
        caseSensitive: false
        sortField: FolderListModel.Name
        showDirs: false
        showDotAndDotDot: false
        showHidden: false
        showOnlyReadable: true
    }

    StateFile {
        name: "wallpaper"
        adapter: JsonAdapter {
            id: saved
            property string selected: ""
            property int fitModeIndex: 0
        }
    }

    function nameAt(index: int): string {
        if (index < 0 || index >= count)
            return "";
        return files.get(index, "fileName") ?? "";
    }

    function urlAt(index: int): url {
        if (index < 0 || index >= count)
            return "";
        return files.get(index, "fileUrl");
    }

    function indexOfName(name: string): int {
        for (let index = 0; index < count; index++) {
            if (nameAt(index) === name)
                return index;
        }
        return -1;
    }

    function select(index: int): void {
        if (count === 0)
            return;
        const next = (index % count + count) % count;
        saved.selected = nameAt(next);
    }

    function next(): void {
        select(currentIndex + 1);
    }

    function previous(): void {
        select(currentIndex - 1);
    }

    function cycleFitMode(): void {
        saved.fitModeIndex = (currentFitIndex + 1) % fitModes.length;
    }

    function open(): void {
        Panels.open("wallpaper", "");
    }

    function toggle(): void {
        Panels.toggle("wallpaper", "");
    }

    IpcHandler {
        target: "wallpaper"

        function open(): void { root.open(); }
        function toggle(): void { root.toggle(); }
        function next(): void { root.next(); }
        function previous(): void { root.previous(); }
    }
}
