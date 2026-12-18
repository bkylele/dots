import QtQuick
import Quickshell
import Quickshell.Io

// State the shell owns and remembers across restarts (DND, idle inhibit,
// history...), in $XDG_STATE_HOME/quickshell/<name>.json. Never use this for
// configuration: config is Config.qml, which the shell never writes.
//
//   StateFile {
//       name: "notifications"
//       adapter: JsonAdapter {
//           id: saved
//           property bool dnd: false
//       }
//   }
//   ... saved.dnd = true   // written to disk automatically
FileView {
    id: root

    required property string name

    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell"

    path: `${dir}/${name}.json`
    blockLoading: true
    blockWrites: true
    atomicWrites: true
    printErrors: false

    onAdapterUpdated: writeAdapter()
    onLoadFailed: error => {
        if (error !== FileViewError.FileNotFound)
            console.warn(`StateFile: can't read ${path}:`, FileViewError.toString(error));
    }
    onSaveFailed: error => console.warn(`StateFile: can't save ${path}:`, FileViewError.toString(error))
}
