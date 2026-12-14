import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services
import qs.theme

Panel {
    id: root

    placement: "center"
    radius: Theme.radius.xl
    background: Theme.color.background
    implicitWidth: Math.max(1, Math.min(Config.launcher.width, (screen?.width ?? 750) - Theme.spacing.xl * 2))
    implicitHeight: Math.min(Theme.size.button + Theme.spacing.md * 2 + Theme.size.row * Math.max(1, Math.min(results.length, Config.launcher.maxResults)) + Theme.spacing.sm * 2 + 1, (screen?.height ?? 750) * 0.8)

    property string query: ""
    property var results: []
    property int selectedIndex: 0
    property bool navigating: false

    StateFile {
        name: "launcher"
        adapter: JsonAdapter {
            id: saved
            property list<var> history: []
            property bool legacyImported: false
        }
    }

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

    function updateResults(): void {
        const q = query.replace(/^\s+/, "");
        const limit = Math.max(0, Config.launcher.maxResults);

        // Empty input is useful immediately: show the most recently selected
        // items, newest first, followed by provider defaults.
        const explicitShell = q.startsWith(">");
        if (explicitShell && !Config.launcher.allowShellCommands) {
            results = [];
            return;
        }
        const historyQuery = (explicitShell ? q.slice(1).trim() : q).toLowerCase();
        const history = saved.history.slice().reverse()
            .filter(entry => {
                if (entry.providerId === "shell" && !explicitShell)
                    return false;
                if (entry.providerId !== "shell" && explicitShell)
                    return false;
                return historyQuery === "" || String(entry.title).toLowerCase().startsWith(historyQuery);
            })
            .map(entry => Object.assign({}, entry, { historyEntry: true }));
        let next = explicitShell ? [] : history;

        for (let i = 0; i < providerRepeater.count && next.length < limit; i++) {
            const loader = providerRepeater.itemAt(i);
            const provider = loader?.item;
            if (!provider || typeof provider.search !== "function")
                continue;
            if (explicitShell !== (provider.providerId === "shell"))
                continue;
            const matches = provider.search(q, limit - next.length) || [];
            next = next.concat(matches);
        }
        if (explicitShell)
            next = next.concat(history);

        const unique = [];
        const seen = new Set();
        for (const entry of next) {
            if (unique.length >= limit)
                break;
            const key = `${entry.providerId}:${entry.key}`;
            if (seen.has(key))
                continue;
            seen.add(key);
            unique.push(entry);
        }
        results = unique;
        selectedIndex = results.length > 0 ? Math.min(selectedIndex, results.length - 1) : 0;
    }

    function record(entry: var): void {
        if (entry.historyEligible === false)
            return;
        const old = saved.history.filter(item => item.key !== entry.key || item.providerId !== entry.providerId);
        old.push({ providerId: entry.providerId, key: entry.key, title: entry.title, subtitle: entry.subtitle ?? "", value: entry.value ?? "" });
        const size = Math.max(0, Config.launcher.historySize);
        saved.history = size > 0 ? old.slice(-size) : [];
    }

    function activate(entry: var): void {
        if (!entry)
            return;

        if (entry.historyEntry) {
            if (entry.providerId === "calculator") {
                Quickshell.clipboardText = entry.value;
                Panels.close();
                return;
            }
        }

        for (let i = 0; i < providerRepeater.count; i++) {
            const provider = providerRepeater.itemAt(i)?.item;
            if (provider?.providerId === entry.providerId && typeof provider.activate === "function") {
                if (provider.activate(entry)) {
                    record(entry);
                    Panels.close();
                }
                return;
            }
        }
    }

    function handleMove(delta: int): void {
        if (results.length === 0)
            return;
        navigating = true;
        selectedIndex = (selectedIndex + delta + results.length) % results.length;
        resultsView.positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    function handleEscape(): bool {
        if (query !== "") {
            searchField.text = "";
            return true;
        }
        return false;
    }

    function opened(): void {
        searchField.input.forceActiveFocus();
        searchField.input.selectAll();
        updateResults();
    }

    function receiveOpeningInput(text: string, accepted: bool): void {
        searchField.text = text;
        searchField.input.cursorPosition = text.length;
        if (accepted)
            Qt.callLater(() => root.activate(root.results[root.selectedIndex]));
    }

    Repeater {
        id: providerRepeater
        model: Config.launcher.providers

        Loader {
            required property string modelData
            active: true
            source: Registry.url("modules/launcher/providers", modelData)
            onLoaded: root.updateResults()
            onStatusChanged: if (status === Loader.Error) console.warn(`Launcher: provider '${modelData}' failed to load`)

            Connections {
                target: item
                ignoreUnknownSignals: true
                function onResultsChanged(): void { root.updateResults(); }
            }
        }
    }

    Connections {
        target: saved
        function onHistoryChanged(): void { root.updateResults(); }
    }

    Column {
        anchors.fill: parent
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        TextField {
            id: searchField
            width: parent.width
            placeholder: Config.launcher.allowShellCommands ? "Search apps or calculate · type > to run a command" : "Search apps, calculate, or choose a command…"
            onTextChanged: {
                root.query = text;
                root.selectedIndex = 0;
                root.navigating = false;
                root.updateResults();
            }
            onAccepted: root.activate(root.results[root.selectedIndex])

            onKeyPressed: event => {
                if (event.key === Qt.Key_Down || (event.modifiers & Qt.ControlModifier && (event.key === Qt.Key_N || event.key === Qt.Key_J))) {
                    root.handleMove(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up || (event.modifiers & Qt.ControlModifier && (event.key === Qt.Key_P || event.key === Qt.Key_K))) {
                    root.handleMove(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Tab && root.results.length > 0) {
                    const result = root.results[root.selectedIndex];
                    searchField.text = (result.providerId === "shell" ? "> " : "") + result.title;
                    searchField.input.cursorPosition = searchField.text.length;
                    event.accepted = true;
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.color.outline
        }

        ListView {
            id: resultsView
            width: parent.width
            height: Math.max(Theme.size.row, parent.height - searchField.height - Theme.spacing.sm - 1)
            clip: true
            model: root.results
            currentIndex: root.selectedIndex
            spacing: 2

            delegate: Item {
                id: row
                required property int index
                required property var modelData
                width: resultsView.width
                height: Theme.size.row

                StyledRect {
                    anchors.fill: parent
                    radius: Theme.radius.md
                    color: row.index === root.selectedIndex && root.navigating ? Theme.color.cardHigh : "transparent"
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spacing.md
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spacing.md
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    StyledText {
                        width: parent.width
                        text: row.modelData.title ?? ""
                        font.pixelSize: Theme.font.md
                        elide: Text.ElideRight
                    }
                    StyledText {
                        width: parent.width
                        text: row.modelData.subtitle ?? ""
                        color: Theme.color.textMuted
                        font.pixelSize: Theme.font.xs
                        elide: Text.ElideRight
                    }
                }

                StateLayer {
                    anchors.fill: parent
                    radius: Theme.radius.md
                    onClicked: {
                        root.selectedIndex = row.index;
                        root.activate(row.modelData);
                    }
                }
            }

            StyledText {
                anchors.centerIn: parent
                text: root.query.trim() === "" ? "Start typing to search" : "No matching results"
                color: Theme.color.textMuted
                visible: root.results.length === 0
            }
        }
    }
}
