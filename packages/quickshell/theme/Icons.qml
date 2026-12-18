pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Icon names -> Nerd Font Material Design glyphs.
//
// assets/icons.json holds every "md-*" glyph from Nerd Fonts' glyphnames.json,
// keyed without the "md-" prefix: "wifi", "power_sleep", "battery_charging_50".
// Browse names at https://www.nerdfonts.com/cheat-sheet (search "md-").
// A string that is already a glyph (one character) is passed through.
Singleton {
    id: root

    readonly property var table: file.loaded ? JSON.parse(file.text()) : ({})
    readonly property bool ready: file.loaded
    property var warned: ({})

    function get(name: string): string {
        if (!name)
            return "";
        // Already a glyph: one code point (a surrogate pair is two UTF-16 units).
        if (name.length <= 2 && name.codePointAt(0) > 0x2000)
            return name;
        const glyph = table[name];
        if (glyph !== undefined)
            return glyph;
        if (ready && !warned[name]) {
            warned[name] = true;
            console.warn(`Icons: unknown icon "${name}" (see assets/icons.json)`);
        }
        return "\u{F0026}"; // md-alert
    }

    FileView {
        id: file

        path: Quickshell.shellPath("assets/icons.json")
        blockLoading: true
    }
}
