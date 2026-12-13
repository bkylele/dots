pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

Item {
    id: root

    readonly property int todayMonth: Time.date.getFullYear() * 12 + Time.date.getMonth()
    readonly property string today: Qt.formatDate(Time.date, "yyyy-MM-dd")
    property int monthIndex: todayMonth

    function dateAt(index: int): date {
        return new Date(Math.floor(index / 12), index % 12, 1);
    }

    function goTo(index: int): void {
        if (index === monthIndex)
            return;
        const direction = index > monthIndex ? 1 : -1;
        monthIndex = index;
        months.show(index, direction);
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacing.xs

        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            IconButton {
                icon: "chevron_left"
                Accessible.name: qsTr("Previous month")
                onClicked: root.goTo(root.monthIndex - 1)
            }

            Item { Layout.fillWidth: true }

            StyledRect {
                id: monthButton

                Layout.preferredWidth: Math.min(heading.implicitWidth + Theme.spacing.md * 2,
                    Math.max(0, root.width - Theme.size.button * 2))
                Layout.maximumWidth: Math.max(0, root.width - Theme.size.button * 2)
                Layout.preferredHeight: Theme.size.button
                radius: Theme.radius.md
                color: "transparent"
                border.width: activeFocus ? 1 : 0
                border.color: Theme.color.accent
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: qsTr("%1. Return to the current month").arg(heading.text)
                Accessible.onPressAction: root.goTo(root.todayMonth)
                Keys.onReturnPressed: root.goTo(root.todayMonth)
                Keys.onEnterPressed: root.goTo(root.todayMonth)
                Keys.onSpacePressed: root.goTo(root.todayMonth)

                StyledText {
                    id: heading

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.md
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDate(root.dateAt(root.monthIndex), "MMMM yyyy")
                    font.pixelSize: Theme.font.md + 1
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }

                StateLayer {
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.goTo(root.todayMonth)
                }
            }

            Item { Layout.fillWidth: true }

            IconButton {
                icon: "chevron_right"
                Accessible.name: qsTr("Next month")
                onClicked: root.goTo(root.monthIndex + 1)
            }
        }

        Row {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.font.xs + 4

            Repeater {
                model: 7
                StyledText {
                    required property int index

                    width: parent.width / 7
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.locale().dayName(index === 0 ? 7 : index, Locale.ShortFormat)
                    font.pixelSize: Theme.font.xs + 1
                    color: Theme.color.textMuted
                }
            }
        }

        SlidePages {
            id: months

            Layout.fillWidth: true
            Layout.fillHeight: true
            initialValue: root.monthIndex

            page: Component {
                Grid {
                    id: grid

                    required property int pageValue
                    readonly property date first: root.dateAt(pageValue)
                    readonly property int startDay: first.getDay()
                    readonly property int weeks: Math.ceil((startDay + new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()) / 7)

                    columns: 7

                    Repeater {
                        model: grid.weeks * 7
                        Item {
                            required property int index

                            readonly property date day: new Date(grid.first.getFullYear(), grid.first.getMonth(), 1 + index - grid.startDay)
                            readonly property bool today: Qt.formatDate(day, "yyyy-MM-dd") === root.today

                            width: grid.width / 7
                            height: grid.height / grid.weeks

                            StyledRect {
                                anchors.centerIn: parent
                                width: Math.min(parent.height, parent.width)
                                height: width
                                radius: width / 2
                                color: Theme.color.primary
                                visible: parent.today
                            }

                            StyledText {
                                anchors.centerIn: parent
                                text: parent.day.getDate()
                                font.pixelSize: Math.min(Theme.font.sm + 1, Math.max(8, parent.height))
                                color: parent.today ? Theme.color.primaryText
                                     : parent.day.getMonth() === grid.first.getMonth() ? Theme.color.text : Theme.color.textDim
                            }
                        }
                    }
                }
            }
        }
    }
}
