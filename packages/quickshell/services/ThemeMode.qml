pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.theme

// Light/dark mode.
//
// - The toggle (dashboard quick action, `qs ipc call theme toggle`) switches
//   between appearance.lightScheme and appearance.darkScheme. The choice is
//   remembered across restarts.
// - With appearance.followSun the scheme follows sunrise and sunset
//   (services/Sun.qml). A manual toggle holds until the next sunrise or
//   sunset, which then takes over again.
// - With appearance.syncDesktop the mode is also written to the desktop's
//   color-scheme setting (org.gnome.desktop.interface, read by the
//   xdg-desktop-portal and so by GTK 4, libadwaita, Qt 6, Firefox and
//   Electron apps) and its GTK theme (for GTK 3 apps).
Singleton {
    id: root

    readonly property bool dark: Theme.color.dark
    readonly property bool following: Config.appearance.followSun && Sun.known

    function setDark(enabled: bool): void {
        saved.scheme = enabled ? Config.appearance.darkScheme : Config.appearance.lightScheme;
    }

    function toggle(): void {
        setDark(!dark);
    }

    // Forget the toggle: follow the sun again, or appearance.scheme without it.
    function reset(): void {
        saved.scheme = "";
        saved.phase = "";
        followSun();
    }

    // At each sunrise/sunset (and when the schedule first applies) the sun
    // decides; in between the last choice, manual or not, stands.
    function followSun(): void {
        if (!following)
            return;
        const phase = Sun.isDay ? "day" : "night";
        if (phase === saved.phase)
            return;
        saved.phase = phase;
        setDark(phase === "night");
    }

    Connections {
        target: Sun

        function onIsDayChanged(): void {
            root.followSun();
        }

        function onKnownChanged(): void {
            root.followSun();
        }
    }

    Connections {
        target: Config.appearance

        function onFollowSunChanged(): void {
            saved.phase = "";
            root.followSun();
        }
    }

    Binding {
        target: Theme
        property: "schemeOverride"
        value: saved.scheme
    }

    // --- Desktop color-scheme ---
    onDarkChanged: syncDesktop()

    function syncDesktop(): void {
        if (!Config.appearance.syncDesktop || !loaded)
            return;
        const gtk = dark ? Config.appearance.gtkThemeDark : Config.appearance.gtkThemeLight;
        const writes = [["color-scheme", dark ? "prefer-dark" : "prefer-light"]];
        if (gtk !== "")
            writes.push(["gtk-theme", gtk]);
        for (const [key, value] of writes)
            Exec.system(["dconf", "write", `/org/gnome/desktop/interface/${key}`, `'${value}'`]);
    }

    property bool loaded: false

    // StateFile loads synchronously, so the saved choice is in place here.
    Component.onCompleted: {
        loaded = true;
        followSun();
        syncDesktop();
    }

    StateFile {
        name: "theme"
        adapter: JsonAdapter {
            id: saved

            property string scheme: ""
            // "day" or "night": the sun phase the schedule last applied.
            property string phase: ""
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
        function sun(): string {
            if (!Sun.known)
                return "location unknown";
            const fmt = t => Qt.formatTime(t, "hh:mm");
            return Sun.sunrise ? `sunrise ${fmt(Sun.sunrise)}, sunset ${fmt(Sun.sunset)}, ${Sun.isDay ? "day" : "night"}`
                : Sun.isDay ? "polar day" : "polar night";
        }
    }
}
