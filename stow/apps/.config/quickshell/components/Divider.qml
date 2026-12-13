import QtQuick
import qs.theme

// 1px separator; horizontal unless `vertical`.
Rectangle {
    property bool vertical: false

    implicitWidth: vertical ? 1 : 100
    implicitHeight: vertical ? 100 : 1
    color: Theme.color.outline
}
