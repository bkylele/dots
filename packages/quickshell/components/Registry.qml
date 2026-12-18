pragma Singleton

import QtQuick
import Quickshell

// Ids in the config map to files by convention, so adding a widget, panel,
// tab, quick action or launcher provider means adding a file — no list to
// register it in. Ids are kebab-case; files are PascalCase:
//
//   pill         "foo-bar" -> modules/edges/pills/FooBar.qml
//   panel        "foo-bar" -> modules/foo-bar/FooBarPanel.qml
//   tab          "foo-bar" -> modules/dashboard/tabs/FooBar.qml
//   quick action "foo-bar" -> modules/dashboard/quickactions/FooBar.qml
//   provider     "foo-bar" -> modules/launcher/providers/FooBar.qml
Singleton {
    function pascal(id: string): string {
        return id.split(/[-_ ]/).filter(p => p !== "").map(p => p.charAt(0).toUpperCase() + p.slice(1)).join("");
    }

    // A file for `id` in `folder` (relative to the shell directory).
    function url(folder: string, id: string): string {
        return Quickshell.shellPath(`${folder}/${pascal(id)}.qml`);
    }

    function panelUrl(id: string): string {
        return Quickshell.shellPath(`modules/${id}/${pascal(id)}Panel.qml`);
    }

    // Splits a config entry ("clock" or { id: "clock", format: "hh:mm" }) into
    // its id and its options.
    function entryId(entry: var): string {
        return typeof entry === "string" ? entry : (entry?.id ?? "");
    }

    function entryOptions(entry: var): var {
        if (typeof entry !== "object" || entry === null)
            return {};
        const options = Object.assign({}, entry);
        delete options.id;
        return options;
    }
}
