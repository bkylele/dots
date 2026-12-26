import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Root of the dashboard detail pages (details/*.qml): a header with a back
// button, a title and trailing actions, a status line, and a list of rows.
// Children declared inside the page become header actions.
Item {
    id: root

    property string title: ""
    property string status: ""
    property bool statusIsError: false
    property alias model: list.model
    property alias delegate: list.delegate
    // Shown under the list when non-empty; pages clear it while there is
    // nothing to explain (rows present).
    property string emptyText: ""
    // Free-form body (replaces the list): a Component filling the page under
    // the status line. Leave null for the list.
    property Component content: null
    default property alias actions: header.data

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacing.sm

        RowLayout {
            id: header

            Layout.fillWidth: true

            IconButton {
                icon: "chevron_left"
                Accessible.name: qsTr("Back")
                onClicked: Dashboard.closeDetail()
            }

            StyledText {
                Layout.fillWidth: true
                text: root.title
                font.weight: Font.DemiBold
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.status !== ""
            text: root.status
            color: root.statusIsError ? Theme.color.danger : Theme.color.textDim
            font.pixelSize: Theme.font.xs
            elide: Text.ElideRight
        }

        StyledListView {
            id: list

            visible: root.content === null

            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: root.content !== null
            visible: active
            sourceComponent: root.content
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.emptyText !== ""
            text: root.emptyText
            horizontalAlignment: Text.AlignHCenter
            color: Theme.color.textDim
            font.pixelSize: Theme.font.xs
        }
    }
}
