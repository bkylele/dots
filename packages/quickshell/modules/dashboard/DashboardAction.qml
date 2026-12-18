pragma ComponentBehavior: Bound

import QtQuick
import qs.theme
import qs.components

IconButton {
    id: root

    property string label: ""
    property bool busy: false
    property bool hasDetails: false
    property string secondaryActionDescription: qsTr("Hold or right-click for details")

    signal triggered
    signal inspected

    centerGlyph: true
    idleColor: busy ? Theme.color.outline : Theme.color.cardHigh
    disabledColor: Theme.color.disabled
    hasSecondaryAction: hasDetails
    Accessible.name: label
    Accessible.description: hasDetails ? secondaryActionDescription : ""
    onClicked: triggered()
    onRightClicked: inspected()
}
