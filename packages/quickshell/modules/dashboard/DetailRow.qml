import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// One row of a dashboard detail list: icon, title with optional subtitle,
// small trailing text and a check mark. Extra content (e.g. a password field)
// declared inside the row goes under the main line and grows the row. Use as
// the root of a ListView delegate: it takes the list's width.
ButtonBase {
    id: root

    property string icon: ""
    property color iconColor: Theme.color.textMuted
    property int iconSize: Theme.size.icon
    property string title: ""
    property color titleColor: highlighted ? Theme.color.primaryContainerText : Theme.color.text
    property string subtitle: ""
    property string detail: ""
    property bool checked: false
    property bool highlighted: false
    // False makes the row inert; ButtonBase's overlay would otherwise sit
    // above (and swallow clicks for) content placed in `below`.
    property bool interactive: true
    default property alias below: extra.data

    width: ListView.view ? ListView.view.width : implicitWidth
    implicitHeight: Theme.size.row + extra.implicitHeight + (extra.implicitHeight > 0 ? Theme.spacing.sm : 0)
    radius: Theme.radius.md
    color: highlighted ? Theme.color.primaryContainer : "transparent"
    tint: highlighted ? Theme.color.primaryContainerText : Theme.color.text
    disabled: !interactive
    Accessible.name: title

    RowLayout {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacing.sm
        anchors.rightMargin: Theme.spacing.sm
        height: Theme.size.row

        Icon {
            name: root.icon
            size: root.iconSize
            color: root.highlighted ? Theme.color.primaryContainerText : root.iconColor
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: root.title
                color: root.titleColor
                font.pixelSize: root.subtitle !== "" ? Theme.font.sm : Theme.font.md
                elide: Text.ElideRight
            }

            StyledText {
                visible: root.subtitle !== ""
                text: root.subtitle
                color: root.highlighted ? Theme.alpha(Theme.color.primaryContainerText, 0.7) : Theme.color.textDim
                font.pixelSize: Theme.font.xs
            }
        }

        StyledText {
            visible: root.detail !== ""
            text: root.detail
            color: root.highlighted ? Theme.alpha(Theme.color.primaryContainerText, 0.7) : Theme.color.textDim
            font.pixelSize: Theme.font.xs
        }

        Icon {
            visible: root.checked
            name: "check"
            color: root.highlighted ? Theme.color.primaryContainerText : Theme.color.accent
        }
    }

    ColumnLayout {
        id: extra

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Theme.spacing.sm
        anchors.rightMargin: Theme.spacing.sm
        anchors.bottomMargin: Theme.spacing.sm
    }
}
