pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// The launcher's run history, kept in the "launcher" state file so it survives
// restarts. It lives here, not in the panel, so the file is read once rather
// than every time the launcher opens.
Singleton {
    id: root

    // Remembered results, oldest first; each has providerId, key, title,
    // subtitle and value (see LauncherProvider).
    readonly property var entries: Array.from(saved.history)

    // Remembers a result the user ran. Re-running one moves it to the newest
    // slot; the oldest entries fall off past Config.launcher.historySize.
    function record(entry: var): void {
        if (entry.historyEligible === false)
            return;
        const old = saved.history.filter(item => item.key !== entry.key || item.providerId !== entry.providerId);
        old.push({ providerId: entry.providerId, key: entry.key, title: entry.title, subtitle: entry.subtitle ?? "", value: entry.value ?? "" });
        const size = Math.max(0, Config.launcher.historySize);
        saved.history = size > 0 ? old.slice(-size) : [];
    }

    StateFile {
        name: "launcher"
        adapter: JsonAdapter {
            id: saved
            property list<var> history: []
            property bool legacyImported: false
        }
    }

    // One-time import of the old runner's shell history.
    FileView {
        readonly property string dataHome: Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share"

        path: Config.launcher.allowShellCommands && !saved.legacyImported ? dataHome + "/quickshell/runner_history" : ""
        printErrors: false
        onLoaded: {
            if (saved.legacyImported)
                return;
            const older = text().split("\n").map(line => line.trim()).filter(line => line !== ""
                && !/\b(?:pass(?:word)?|token|secret|api[_-]?key)\s*[:=]/i.test(line));
            const existing = Array.from(saved.history);
            const known = new Set(existing.filter(item => item.providerId === "shell").map(item => item.key));
            const imported = [];
            for (const command of older.reverse()) {
                if (known.has(command))
                    continue;
                known.add(command);
                imported.unshift({ providerId: "shell", key: command, title: command, value: command, subtitle: qsTr("Run command") });
            }
            const limit = Math.max(0, Config.launcher.historySize);
            saved.history = limit ? imported.concat(existing).slice(-limit) : [];
            saved.legacyImported = true;
        }
    }
}
