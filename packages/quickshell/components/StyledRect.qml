import QtQuick

// Rectangle whose colour changes animate. Transparent by default.
Rectangle {
    color: "transparent"

    Behavior on color {
        ColorAnim {}
    }
}
