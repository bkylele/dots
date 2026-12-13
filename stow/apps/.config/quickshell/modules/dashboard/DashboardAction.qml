pragma ComponentBehavior: Bound

import QtQuick
import qs.theme
import qs.components

IconButton {
    id: root

    property string label: ""
    property bool busy: false
    property bool hasDetails: false

    signal triggered
    signal inspected

    centerGlyph: true
    idleColor: busy ? Theme.color.outline : Theme.color.cardHigh
    disabledColor: Theme.color.disabled
    hasSecondaryAction: hasDetails
    Accessible.name: label
    Accessible.description: hasDetails ? qsTr("Hold or right-click for details") : ""
    onClicked: triggered()
    onRightClicked: inspected()
}
