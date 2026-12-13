import QtQuick
import Quickshell
import qs.config
import qs.services

// Provider contract: each file exports an object with `providerId`,
// `search(query, limit) -> result[]`, and `activate(result) -> bool`.
// Results carry providerId, key, title, subtitle, and optional value. Search
// stays side-effect free; activation performs the action.
Scope {
    id: root

    readonly property string providerId: "apps"
    signal resultsChanged

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged(): void { root.resultsChanged(); }
    }

    function search(query: string, limit: int): var {
        const needle = query.trim().toLowerCase();
        if (!needle)
            return [];

        const found = [];
        const apps = DesktopEntries.applications.values;
        for (let i = 0; i < apps.length && found.length < limit; i++) {
            const app = apps[i];
            if (app.noDisplay)
                continue;
            const haystack = `${app.name} ${app.genericName} ${app.comment} ${app.keywords.join(" ")}`.toLowerCase();
            if (haystack.includes(needle))
                found.push({ providerId, key: app.id, title: app.name, subtitle: app.genericName || app.comment || "Application", value: app.id });
        }
        return found;
    }

    function activate(result: var): bool {
        const app = DesktopEntries.byId(result.value);
        if (!app)
            return false;
        if (Exec.dryRun)
            return true;
        if (app.runInTerminal) {
            const terminal = Array.from(Config.general.terminal);
            if (!terminal.length || !app.command.length)
                return false;
            Exec.detached(terminal.concat(Array.from(app.command)), app.workingDirectory);
        } else {
            app.execute();
        }
        return true;
    }
}
