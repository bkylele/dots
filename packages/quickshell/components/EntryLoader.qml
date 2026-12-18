import QtQuick

// Loads one config entry by id from `folder` (see Registry.qml), passing the
// entry's options plus `context` as initial properties. Unknown ids and bad
// options are logged and render nothing.
//
//   Repeater {
//       model: Config.edges.top.pill
//       EntryLoader {
//           required property var modelData
//           entry: modelData
//           folder: "modules/edges/pills"
//           context: ({ screen: root.screen })
//       }
//   }
Loader {
    id: root

    required property var entry
    required property string folder
    property var context: ({})
    property bool initialized: false

    readonly property string entryId: Registry.entryId(entry)

    function load(): void {
        source = "";
        if (entryId === "") {
            console.warn(`EntryLoader: entry without an id in ${folder}:`, JSON.stringify(entry));
            return;
        }
        setSource(Registry.url(folder, entryId), Object.assign({}, Registry.entryOptions(entry), context));
    }

    Component.onCompleted: {
        initialized = true;
        load();
    }
    onEntryChanged: {
        if (initialized)
            Qt.callLater(root.load);
    }

    onStatusChanged: {
        if (status === Loader.Error)
            console.warn(`EntryLoader: can't load "${entryId}" from ${folder}/${Registry.pascal(entryId)}.qml`);
    }
}
