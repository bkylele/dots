import QtQuick

// Settings shared by several modules.
QtObject {
    // Terminal used to run launcher entries that need one, as an argv prefix.
    property list<string> terminal: ["kitty", "-e"]

    // Use 24-hour time everywhere.
    property bool clock24h: false
}
