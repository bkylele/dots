import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import qs.theme

Panel {
    id: root

    placement: "center"
    acceptsOpeningInput: true
    radius: Theme.radius.xl
    background: Theme.color.background
    implicitWidth: Math.max(1, Math.min(Config.launcher.width, (screen?.width ?? 750) - Theme.spacing.xl * 2))
    implicitHeight: Math.min(Theme.size.button + Theme.spacing.md * 2 + Theme.size.row * Math.max(1, Math.min(results.length, Config.launcher.maxResults)) + Theme.spacing.sm * 2 + 1, (screen?.height ?? 750) * 0.8)

    property string query: ""
    property var results: []
    property int selectedIndex: 0
    property bool navigating: false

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
        const history = LauncherHistory.entries.slice().reverse()
            .filter(entry => {
                // Command-mode history only shows after ">", the rest only without it.
                if (providerFor(entry.providerId)?.commandMode !== explicitShell)
                    return false;
                return historyQuery === "" || String(entry.title).toLowerCase().startsWith(historyQuery);
            })
            .map(entry => Object.assign({}, entry, { historyEntry: true }));
        let next = explicitShell ? [] : history;

        for (let i = 0; i < providerRepeater.count && next.length < limit; i++) {
            const loader = providerRepeater.itemAt(i);
            const provider = loader?.item;
            if (!provider)
                continue;
            if (explicitShell !== provider.commandMode)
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

    // The loaded provider with this id, or null.
    function providerFor(providerId: string): var {
        for (let i = 0; i < providerRepeater.count; i++) {
            const provider = providerRepeater.itemAt(i)?.item;
            if (provider?.providerId === providerId)
                return provider;
        }
        return null;
    }

    function activate(entry: var): void {
        if (!entry)
            return;

        if (providerFor(entry.providerId)?.activate(entry)) {
            LauncherHistory.record(entry);
            Panels.close();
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

        EntryLoader {
            required property var modelData
            entry: modelData
            folder: "modules/launcher/providers"
            onLoaded: root.updateResults()

            Connections {
                target: item
                ignoreUnknownSignals: true
                function onResultsChanged(): void { root.updateResults(); }
            }
        }
    }

    Connections {
        target: LauncherHistory
        function onEntriesChanged(): void { root.updateResults(); }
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
                    searchField.text = (root.providerFor(result.providerId)?.commandMode ? "> " : "") + result.title;
                    searchField.input.cursorPosition = searchField.text.length;
                    event.accepted = true;
                }
            }
        }

        Divider {
            width: parent.width
        }

        StyledListView {
            id: resultsView
            width: parent.width
            height: Math.max(Theme.size.row, parent.height - searchField.height - Theme.spacing.sm - 1)
            model: root.results
            currentIndex: root.selectedIndex
            highlightMoveDuration: Theme.anim.normal
            highlightMoveVelocity: -1
            highlightResizeDuration: 0

            // One tinted bar that glides between rows.
            highlight: StyledRect {
                radius: Theme.radius.md
                color: Theme.color.primaryContainer
                opacity: root.results.length > 0 ? 1 : 0
            }

            delegate: Item {
                id: row
                required property int index
                required property var modelData
                readonly property bool current: row.index === root.selectedIndex
                width: resultsView.width
                height: Theme.size.row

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
                        color: row.current ? Theme.color.primaryContainerText : Theme.color.text
                        font.pixelSize: Theme.font.md
                        elide: Text.ElideRight
                    }
                    StyledText {
                        width: parent.width
                        text: row.modelData.subtitle ?? ""
                        color: row.current ? Theme.alpha(Theme.color.primaryContainerText, 0.72) : Theme.color.textMuted
                        font.pixelSize: Theme.font.xs
                        elide: Text.ElideRight
                    }
                }

                StateLayer {
                    anchors.fill: parent
                    radius: Theme.radius.md
                    tint: row.current ? Theme.color.primaryContainerText : Theme.color.text
                    onClicked: {
                        root.selectedIndex = row.index;
                        root.activate(row.modelData);
                    }
                }
            }

            StyledText {
                anchors.centerIn: parent
                text: root.query.trim() === "" ? "Start typing to search" : "No matching results"
                color: Theme.color.textDim
                visible: root.results.length === 0
            }
        }
    }
}
