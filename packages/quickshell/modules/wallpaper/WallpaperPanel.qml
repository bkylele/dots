pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import qs.theme

Panel {
    id: root

    readonly property real cardWidth: Math.max(1, (implicitWidth - Theme.spacing.md * 2 - Theme.size.button * 2 - Theme.spacing.sm * 4) / 3)
    readonly property int currentIndex: Wallpaper.currentIndex

    verticalPosition: 0.77
    dim: false
    implicitWidth: Math.min(660, Math.max(0, (screen?.width ?? 800) - Theme.spacing.xl * 2))
    implicitHeight: Math.min(188, Math.max(132, (screen?.height ?? 600) * 0.29))

    function offsetIndex(offset: int): int {
        if (Wallpaper.count === 0)
            return -1;
        return (currentIndex + offset + Wallpaper.count) % Wallpaper.count;
    }

    function opened(): void {
        forceActiveFocus();
    }

    Keys.onLeftPressed: Wallpaper.previous()
    Keys.onRightPressed: Wallpaper.next()
    Keys.onReturnPressed: Panels.close()
    Keys.onEnterPressed: Panels.close()

    Shortcut {
        sequence: "Tab"
        context: Qt.WindowShortcut
        enabled: Panels.current === "wallpaper"
        onActivated: Wallpaper.cycleFitMode()
    }

    Row {
        anchors.fill: parent
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            icon: "arrow_left"
            activeFocusOnTab: false
            Accessible.name: qsTr("Previous wallpaper")
            disabled: Wallpaper.count < 2
            onClicked: Wallpaper.previous()
        }

        Repeater {
            model: 3

            delegate: Item {
                id: tile

                required property int index
                readonly property int itemIndex: root.offsetIndex(index - 1)
                readonly property bool selected: index === 1

                width: root.cardWidth
                height: parent.height

                StyledRect {
                    anchors.fill: parent
                    radius: Theme.radius.lg
                    color: Theme.color.card
                    border.color: Theme.border.color
                    border.width: Theme.border.width
                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: 2
                        source: Wallpaper.urlAt(tile.itemIndex)
                        fillMode: Wallpaper.fillMode
                        sourceSize: Qt.size(Math.round(root.cardWidth * 2), Math.round(parent.height * 2))
                        asynchronous: true
                        cache: true
                        smooth: true
                        visible: tile.itemIndex >= 0
                    }

                    StyledRect {
                        id: fitLabel

                        anchors.top: parent.top
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: Theme.spacing.sm
                        width: fitText.implicitWidth + Theme.spacing.md
                        height: Theme.size.button - Theme.spacing.xs
                        radius: Theme.radius.sm
                        color: Theme.alpha(Theme.color.background, 0.82)
                        visible: tile.selected

                        StyledText {
                            id: fitText

                            anchors.fill: parent
                            text: qsTr("%1 · Tab").arg(Wallpaper.fitModeName)
                            font.pixelSize: Theme.font.xs
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    StyledRect {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: Theme.size.button + Theme.spacing.xs
                        radius: Theme.radius.sm
                        color: Theme.alpha(Theme.color.background, 0.82)
                        visible: tile.itemIndex >= 0

                        StyledText {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            anchors.rightMargin: Theme.spacing.sm
                            text: Wallpaper.nameAt(tile.itemIndex)
                            font.pixelSize: Theme.font.xs
                            elide: Text.ElideMiddle
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    // Ring above the thumbnail: accent when selected, a hairline otherwise.
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: "transparent"
                        border.width: tile.selected ? Theme.border.focus : Theme.border.width
                        border.color: tile.selected ? Theme.color.accent : Theme.border.color
                        z: 2

                        Behavior on border.color {
                            ColorAnim {}
                        }
                    }

                    StateLayer {
                        onClicked: mouse => {
                            if (tile.itemIndex >= 0)
                                Wallpaper.select(tile.itemIndex);
                        }
                    }
                }
            }
        }

        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            icon: "arrow_right"
            activeFocusOnTab: false
            Accessible.name: qsTr("Next wallpaper")
            disabled: Wallpaper.count < 2
            onClicked: Wallpaper.next()
        }
    }

    StyledText {
        anchors.centerIn: parent
        visible: Wallpaper.count === 0
        text: qsTr("No wallpapers found in quickshell/wallpapers")
        font.pixelSize: Theme.font.sm
        elide: Text.ElideRight
    }
}
