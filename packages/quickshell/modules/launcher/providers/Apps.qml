import QtQuick
import Quickshell
import qs.config
import qs.modules.launcher
import qs.services

// Installed applications. Searching ranks matches against an index built once
// per change to the application list, not on every keystroke.
LauncherProvider {
    id: root

    providerId: "apps"

    // One entry per visible app, with the text to match already lowercased:
    // { app, name, words, rest }.
    property var index: []

    function rebuild(): void {
        const entries = [];
        for (const app of DesktopEntries.applications.values) {
            if (app.noDisplay)
                continue;
            const name = String(app.name).toLowerCase();
            entries.push({
                app,
                name,
                words: name.split(/[\s\-_.()\/]+/).filter(word => word !== ""),
                rest: `${app.genericName} ${app.comment} ${app.keywords.join(" ")}`.toLowerCase()
            });
        }
        index = entries;
    }

    Component.onCompleted: rebuild()

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged(): void {
            root.rebuild();
            root.resultsChanged();
        }
    }

    // 0 is the best match: the name starts with the query, then a word of the
    // name does, then the name contains it, then the other fields do.
    function rank(entry: var, needle: string): int {
        if (entry.name.startsWith(needle))
            return 0;
        if (entry.words.some(word => word.startsWith(needle)))
            return 1;
        if (entry.name.includes(needle))
            return 2;
        if (entry.rest.includes(needle))
            return 3;
        return -1;
    }

    function search(query: string, limit: int): var {
        const needle = query.trim().toLowerCase();
        if (!needle)
            return [];

        const matches = [];
        for (const entry of index) {
            const score = rank(entry, needle);
            if (score >= 0)
                matches.push({ entry, score });
        }
        // Equal ranks: shorter names first, then alphabetical.
        matches.sort((a, b) => a.score - b.score
            || a.entry.name.length - b.entry.name.length
            || (a.entry.name < b.entry.name ? -1 : a.entry.name > b.entry.name ? 1 : 0));

        return matches.slice(0, limit).map(({ entry }) => ({
            providerId,
            key: entry.app.id,
            title: entry.app.name,
            subtitle: entry.app.genericName || entry.app.comment || "Application",
            value: entry.app.id
        }));
    }

    function activate(result: var): bool {
        const app = DesktopEntries.byId(result.value);
        if (!app)
            return false;
        if (!Exec.allowed(`launch ${app.name}`))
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
