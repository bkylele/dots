pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.theme

// The light/dark toggle. appearance.scheme is the scheme used until the user
// flips the toggle; after that the choice is remembered in the state file and
// switches between appearance.lightScheme and appearance.darkScheme.
Singleton {
    id: root

    readonly property bool dark: Theme.color.dark

    function setDark(enabled: bool): void {
        saved.scheme = enabled ? Config.appearance.darkScheme : Config.appearance.lightScheme;
    }

    function toggle(): void {
        setDark(!dark);
    }

    // Forget the toggle and follow appearance.scheme again.
    function reset(): void {
        saved.scheme = "";
    }

    Binding {
        target: Theme
        property: "schemeOverride"
        value: saved.scheme
    }

    StateFile {
        name: "theme"
        adapter: JsonAdapter {
            id: saved
            property string scheme: ""
        }
    }

    IpcHandler {
        target: "theme"

        function get(): string { return Theme.schemeName; }
        function dark(): void { root.setDark(true); }
        function light(): void { root.setDark(false); }
        function toggle(): string {
            root.toggle();
            return Theme.schemeName;
        }
        function reset(): void { root.reset(); }
    }
}
