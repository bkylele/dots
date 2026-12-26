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
        goToTab((currentTab + step + tabs.length) % tabs.length);
    }

    // Slides to tab `index`, in the shorter direction around the ring.
    function goToTab(index: int): void {
        if (index < 0 || index >= tabs.length || index === currentTab)
            return;
        const forward = (index - currentTab + tabs.length) % tabs.length;
        currentTab = index;
        Dashboard.tab = Registry.entryId(tabs[index]);
        pages.show(tabs[index], forward <= tabs.length - forward ? 1 : -1);
    }

    // Starts on the first tab, or the one asked for over IPC.
    Component.onCompleted: {
        currentTab = Math.max(0, Dashboard.tabIds().indexOf(Dashboard.tab));
        if (tabs.length)
            pages.show(tabs[currentTab], 1);
    }

    Connections {
        target: Dashboard

        function onTabRequested(): void {
            root.goToTab(Dashboard.tabIds().indexOf(Dashboard.tab));
        }
    }

    function closing(): void {
        Dashboard.closeDetail();
        Dashboard.tab = "";
    }

    function handleEscape(): bool {
        if (Dashboard.detail === "")
            return false;
        Dashboard.closeDetail();
        return true;
    }

    // With a detail page open, a click anywhere else in the circle closes it
    // and returns to the tab. (The tab's own overlay covers only its viewport.)
    MouseArea {
        anchors.fill: parent
        enabled: Dashboard.detail !== ""
        onPressed: mouse => {
            mouse.accepted = Math.hypot(mouse.x - width / 2, mouse.y - height / 2) <= root.diameter / 2;
        }
        onClicked: Dashboard.closeDetail()
    }

    SlidePages {
        id: pages

        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.diameter * (root.diameter < 480 ? 0.025 : 0.03)
        width: root.diameter * 0.74
        height: root.diameter * (root.diameter < 480 ? 0.74 : 0.70)
        visible: root.tabs.length > 0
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

    // The current tab's name between the arrows. It dims with the arrows
    // while a detail page is open and fades out and in on a tab change.
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.top
        anchors.verticalCenterOffset: root.diameter * 0.135
        width: root.diameter * 0.30
        height: tabTitle.implicitHeight
        visible: root.tabs.length > 1
        opacity: (pages.currentPage?.item?.modal ?? false) ? 0.4 : 1

        Behavior on opacity {
            Anim {
                duration: Theme.anim.normal
            }
        }

        StyledText {
            id: tabTitle

            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: Theme.color.textMuted
            font.pixelSize: Theme.font.sm
            font.weight: Font.DemiBold
            font.letterSpacing: 1
            text: pages.currentPage?.item?.title ?? ""

            Behavior on text {
                SequentialAnimation {
                    Anim {
                        target: tabTitle
                        property: "opacity"
                        to: 0
                        duration: Theme.anim.fast
                        curve: Theme.anim.curves.standardAccel
                    }
                    PropertyAction {}
                    Anim {
                        target: tabTitle
                        property: "opacity"
                        to: 1
                        duration: Theme.anim.normal
                        curve: Theme.anim.curves.standardDecel
                    }
                }
            }
        }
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
