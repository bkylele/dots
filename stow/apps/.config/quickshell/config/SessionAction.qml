import QtQuick

// One button in the session menu.
QtObject {
    property string label: ""
    property string icon: ""   // icon name, see assets/icons.json
    // argv to run, or one of the built-ins: ["lock"], ["suspend"],
    // ["logout"], ["reboot"], ["poweroff"].
    property list<string> command: []
}
