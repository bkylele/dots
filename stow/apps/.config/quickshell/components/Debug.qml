pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Development aid: renders a window's contents to a PNG, which also works
// inside a hidden nested compositor (where screen capture doesn't).
// StyledWindow registers itself as "<name>:<screen>".
//
//   qs ipc call debug list
//   qs ipc call debug snapshot overlay /tmp/overlay.png   (prefix match on the key)
Singleton {
    id: root

    property var items: ({})

    function register(key: string, item: Item): void {
        items[key] = item;
    }

    function unregister(key: string, item: Item): void {
        if (items[key] === item)
            delete items[key];
    }

    IpcHandler {
        target: "debug"

        function list(): string {
            return Object.keys(root.items).join("\n");
        }

        function snapshot(key: string, path: string): string {
            const match = root.items[key] ? key : Object.keys(root.items).find(k => k.startsWith(key));
            const item = match ? root.items[match] : null;
            if (!item)
                return `no window "${key}"; see: qs ipc call debug list`;
            item.grabToImage(result => result.saveToFile(path));
            return `saving ${match} to ${path}`;
        }
    }
}
