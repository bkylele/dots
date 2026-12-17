import QtQuick

// One button in the session menu.
QtObject {
    property string label: ""
    property string icon: ""   // icon name, see assets/icons.json
    // argv to run, or one of the built-ins: ["lock"], ["suspend"],
    // ["logout"], ["reboot"], ["poweroff"].
    property list<string> command: []
    // Ask "Confirm <label>?" before running it. Locking is harmless and
    // runs straight away.
    property bool confirm: !(command.length === 1 && command[0] === "lock")
}
