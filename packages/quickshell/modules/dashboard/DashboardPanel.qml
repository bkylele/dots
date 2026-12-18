pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services

Panel {
    id: root

    readonly property real diameter: Math.max(1, Math.min(Config.dashboard.size,
        screen ? Math.min(screen.width, screen.height) - Theme.spacing.xl : Config.dashboard.size))
    readonly property list<var> tabs: Config.dashboard.tabs
    property int currentTab: 0

    placement: "center"
    implicitWidth: diameter
    implicitHeight: diameter
    radius: diameter / 2
    background: Theme.color.surface

    function changeTab(step: int): void {
        if (tabs.length < 2 || pages.currentPage?.item?.modal)
            return;
        currentTab = (currentTab + step + tabs.length) % tabs.length;
        pages.show(tabs[currentTab], step);
    }

    function closing(): void {
        Dashboard.closeDetail();
    }

    function handleEscape(): bool {
        if (Dashboard.detail === "")
            return false;
        Dashboard.closeDetail();
        return true;
    }

    SlidePages {
        id: pages

        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.diameter * (root.diameter < 480 ? 0.025 : 0.015)
        width: root.diameter * 0.74
        height: root.diameter * (root.diameter < 480 ? 0.74 : 0.66)
        visible: root.tabs.length > 0
        initialValue: root.tabs.length ? root.tabs[0] : null
        page: Component {
            EntryLoader {
                required property var pageValue

                entry: pageValue
                folder: "modules/dashboard/tabs"
                onLoaded: {
                    if (item && "diameter" in item)
                        item.diameter = Qt.binding(() => root.diameter);
                }
            }
        }
    }

    IconButton {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -root.diameter * 0.20
        anchors.verticalCenter: parent.top
        anchors.verticalCenterOffset: root.diameter * 0.135
        visible: root.tabs.length > 1
        disabled: pages.currentPage?.item?.modal ?? false
        icon: "chevron_left"
        Accessible.name: qsTr("Previous dashboard tab")
        onClicked: root.changeTab(-1)
    }

    IconButton {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: root.diameter * 0.20
        anchors.verticalCenter: parent.top
        anchors.verticalCenterOffset: root.diameter * 0.135
        visible: root.tabs.length > 1
        disabled: pages.currentPage?.item?.modal ?? false
        icon: "chevron_right"
        Accessible.name: qsTr("Next dashboard tab")
        onClicked: root.changeTab(1)
    }
}
