pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.theme
import qs.components
import qs.services

Item {
    id: root

    required property string edge
    required property EdgeConfig cfg
    required property ShellScreen screen

    readonly property bool horizontal: edge === "top" || edge === "bottom"
    // The loaded pill widgets that have something to show
    // (PillWidget.available), in config order. (`children` also holds the
    // Repeater, which has no `item`.)
    readonly property var widgets: (cfg.cyclePill ? cycleContent : pillGrid).children
        .filter(loader => loader.item?.available ?? false)
    readonly property bool hasPill: widgets.length > 0
    readonly property Item cycleWidget: cfg.cyclePill ? widgets[pillIndex] ?? null : null
    readonly property bool screenBusy: !!screen && Panels.selection?.screen === screen.name
    readonly property string target: screenBusy && Panels.edgeOf(Panels.selection.id) === edge ? Panels.selection.id : ""
    readonly property string primaryPanel: cfg.panels.find(id => Panels.edgeOf(id) === edge) ?? ""
    readonly property Panel panel: panelLoader.item

    property string loadedId: ""
    property int pillIndex: 0
    property bool previewRequested: false
    property bool expanded: false
    property bool retiring: false
    property bool contentReady: false
    property bool retainingHover: false
    property bool openingInputAccepted: false
    property int revealDuration: Config.edges.touchTimeout

    readonly property bool hovered: stripHover.hovered || pillHover.hovered
    readonly property bool preview: previewRequested && hasPill && !screenBusy && !Lock.locked
    readonly property bool landingOnPill: preview || (retiring && target !== "")
    // Opening glides on the emphasized curve; closing is quicker, so the
    // panel gets out of the way, and lands softly on the pill or the edge.
    readonly property int geometryDuration: expanded ? Theme.anim.slow : retiring ? Theme.anim.exit : Theme.anim.normal
    readonly property list<real> geometryCurve: expanded ? Theme.anim.curves.emphasized : Theme.anim.curves.standard

    readonly property Item strip: stripArea
    readonly property Item corridor: preview ? hoverArea : null
    readonly property Item morphItem: morph

    readonly property real pillW: horizontal ? Math.max(Theme.size.pill, pillGrid.implicitWidth, cycleWidth) + Theme.spacing.md * 2 : Theme.size.pill
    readonly property real pillH: horizontal ? Theme.size.pill : Math.max(Theme.size.pill, pillGrid.implicitHeight, cycleHeight) + Theme.spacing.md * 2
    readonly property real cycleWidth: cfg.cyclePill ? Math.max(0, ...widgets.map(item => item.implicitWidth)) : 0
    readonly property real cycleHeight: cfg.cyclePill ? Math.max(0, ...widgets.map(item => item.implicitHeight)) : 0
    readonly property real pillX: horizontal ? along(width, pillW) : hug(width, pillW)
    readonly property real pillY: horizontal ? hug(height, pillH) : along(height, pillH)

    readonly property real panelW: Math.min(width, panel?.implicitWidth ?? pillW)
    readonly property real panelH: Math.min(height, panel?.implicitHeight ?? pillH)
    readonly property bool centered: panel?.placement === "center"
    readonly property real panelX: centered ? (width - panelW) / 2 : horizontal ? along(width, panelW) : hug(width, panelW)
    readonly property real panelY: panel?.verticalPosition >= 0
        ? Math.max(0, Math.min(height - panelH, height * panel.verticalPosition - panelH / 2))
        : centered ? (height - panelH) / 2 : horizontal ? hug(height, panelH) : along(height, panelH)

    function along(total: real, size: real): real {
        switch (cfg.align) {
        case "start": return Math.min(Theme.spacing.xl, Math.max(0, total - size));
        case "end": return Math.max(0, total - size - Theme.spacing.xl);
        default: return (total - size) / 2;
        }
    }

    function hug(total: real, size: real): real {
        return edge === "top" || edge === "left" ? cfg.margin : total - size - cfg.margin;
    }

    function offscreen(total: real, size: real): real {
        return edge === "top" || edge === "left" ? -size : total;
    }

    onTargetChanged: sync()
    onWidgetsChanged: {
        if (pillIndex >= widgets.length)
            pillIndex = 0;
    }
    Component.onCompleted: sync()

    function sync(): void {
        if (expanded && target !== loadedId) {
            if (target === "" && hovered)
                retainHover();
            retiring = true;
            expanded = false;
            contentReady = false;
            panel?.closing();
            openTimer.stop();
            retireTimer.restart();
        }
        if (target === "" || expanded || (retiring && target !== loadedId))
            return;
        if (!load(target))
            return;
        retireTimer.stop();
        retiring = false;
        openingInputAccepted = false;
        openingTextInput.text = "";
        expanded = true;
        if (panel.acceptsOpeningInput)
            openingTextInput.forceActiveFocus();
        if (Theme.anim.enabled)
            openTimer.restart();
        else
            Qt.callLater(finishOpening);
    }

    function load(id: string): bool {
        if (loadedId === id && panel)
            return true;
        panelLoader.setSource(Registry.panelUrl(id), { screen: root.screen, edge: root.edge });
        if (panelLoader.status === Loader.Ready && panel) {
            loadedId = id;
            return true;
        }
        console.warn(`EdgeSlot: can't open panel "${id}" from ${Registry.panelUrl(id)}`);
        panelLoader.source = "";
        loadedId = "";
        Qt.callLater(() => {
            if (root.target === id)
                Panels.close();
        });
        return false;
    }

    function finishOpening(): void {
        if (expanded) {
            contentReady = true;
            panel?.opened();
            if (panel?.acceptsOpeningInput)
                panel?.receiveOpeningInput(openingTextInput.text, openingInputAccepted);
        }
    }

    function finishClosing(): void {
        retiring = false;
        panelLoader.source = "";
        loadedId = "";
        sync();
    }

    // Shows the pill for a while without hover: a tap on the strip, `panels
    // peek`, or a widget asking to be seen (PillWidget.revealRequested). A
    // cycling pill switches to the widget that asked.
    function revealTemporarily(duration: int, widget: Item): void {
        if (hasPill && !screenBusy && !Lock.locked) {
            if (cfg.cyclePill && widget) {
                const index = widgets.findIndex(loader => loader.item === widget);
                if (index >= 0)
                    pillIndex = index;
            }
            revealDuration = duration > 0 ? duration : Config.edges.touchTimeout;
            previewRequested = true;
            touchTimer.restart();
        }
    }

    function activatePill(button: int): void {
        if (!preview)
            return;
        if (cfg.cyclePill && button === Qt.LeftButton) {
            if (widgets.length > 1)
                pillIndex = (pillIndex + 1) % widgets.length;
        } else if (primaryPanel) {
            Panels.open(primaryPanel, screen.name);
        }
    }

    function containsEdgePoint(x: real, y: real): bool {
        return containsPoint(stripArea, x, y) || containsPoint(hoverArea, x, y);
    }

    function containsPoint(area: Item, x: real, y: real): bool {
        return x >= area.x && x < area.x + area.width && y >= area.y && y < area.y + area.height;
    }

    function retainHover(): void {
        if (hasPill) {
            retainingHover = true;
            previewRequested = true;
            hideTimer.stop();
        }
    }

    function releaseHover(): void {
        if (retainingHover) {
            retainingHover = false;
            if (!hovered)
                hideTimer.restart();
        }
    }

    // The trigger and the hover corridor stay in place throughout the morph.
    // A moving visual surface must not change the hover target under the mouse.
    onHoveredChanged: {
        if (hovered) {
            previewRequested = true;
            hideTimer.stop();
        } else if (!retainingHover) {
            hideTimer.restart();
        }
    }

    Connections {
        target: Panels

        function onPeekRequested(edge: string, screenName: string): void {
            if (edge === root.edge && screenName === root.screen.name)
                root.revealTemporarily(0, null);
        }
    }

    Connections {
        target: Lock

        function onLockedChanged(): void {
            if (Lock.locked) {
                root.releaseHover();
                root.previewRequested = false;
                touchTimer.stop();
            }
        }
    }

    Timer {
        id: hideTimer

        interval: Config.edges.hideDelay
        onTriggered: {
            if (!root.hovered && !root.retainingHover && !touchTimer.running)
                root.previewRequested = false;
        }
    }

    Timer {
        id: touchTimer

        interval: root.revealDuration
        onTriggered: {
            if (!root.hovered && !root.retainingHover)
                root.previewRequested = false;
        }
    }

    Timer {
        id: openTimer
        interval: Theme.anim.slow
        onTriggered: root.finishOpening()
    }

    Timer {
        id: retireTimer
        interval: Theme.anim.exit
        onTriggered: root.finishClosing()
    }

    Item {
        id: stripArea

        readonly property int length: Math.min(root.cfg.triggerLength, root.horizontal ? root.width : root.height)
        readonly property int thickness: root.hasPill && !Lock.locked ? root.cfg.triggerThickness : 0

        x: root.horizontal ? root.along(root.width, length) : (root.edge === "left" ? 0 : root.width - thickness)
        y: root.horizontal ? (root.edge === "top" ? 0 : root.height - thickness) : root.along(root.height, length)
        width: root.horizontal ? length : thickness
        height: root.horizontal ? thickness : length

        HoverHandler { id: stripHover }

        MouseArea {
            anchors.fill: parent
            enabled: !root.screenBusy
            onClicked: root.revealTemporarily(0, null)
        }
    }

    Item {
        id: hoverArea

        x: root.horizontal || root.edge === "right" ? root.pillX : 0
        y: !root.horizontal || root.edge === "bottom" ? root.pillY : 0
        width: root.horizontal ? root.pillW : root.pillW + root.cfg.margin
        height: root.horizontal ? root.pillH + root.cfg.margin : root.pillH

        HoverHandler {
            id: pillHover
            enabled: root.hasPill && !Lock.locked
        }
    }

    // The pill floats a little above the desktop; an open panel floats higher.
    Elevation {
        target: morph
        level: root.expanded || root.retiring ? Theme.elevation.panel : Theme.elevation.pill
        visible: morph.shown && Theme.elevation.enabled
    }

    StyledRect {
        id: morph

        // Something is on screen: a pill, or a panel opening or closing.
        readonly property bool shown: root.expanded || root.retiring || root.preview

        x: root.expanded ? root.panelX : root.horizontal || root.landingOnPill ? root.pillX : root.offscreen(root.width, root.pillW)
        y: root.expanded ? root.panelY : !root.horizontal || root.landingOnPill ? root.pillY : root.offscreen(root.height, root.pillH)
        width: root.expanded ? root.panelW : root.pillW
        height: root.expanded ? root.panelH : root.pillH
        radius: root.expanded ? Math.min(root.panel?.radius ?? Theme.radius.xl, Math.min(root.panelW, root.panelH) / 2) : Math.min(root.pillW, root.pillH) / 2
        color: root.expanded ? root.panel?.background ?? Theme.color.background : Theme.color.surface
        clip: true

        Behavior on x { Anim { duration: root.geometryDuration; curve: root.geometryCurve } }
        Behavior on y { Anim { duration: root.geometryDuration; curve: root.geometryCurve } }
        Behavior on width { Anim { duration: root.geometryDuration; curve: root.geometryCurve } }
        Behavior on height { Anim { duration: root.geometryDuration; curve: root.geometryCurve } }
        Behavior on radius { Anim { duration: root.geometryDuration; curve: root.geometryCurve } }
        Behavior on color { ColorAnim { duration: root.geometryDuration } }

        MouseArea {
            anchors.fill: parent
            enabled: root.expanded || root.preview
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: root.preview ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: mouse => root.activatePill(mouse.button)
            onPressAndHold: mouse => {
                if (root.preview && root.cfg.cyclePill)
                    root.activatePill(Qt.RightButton);
                else
                    mouse.accepted = false;
            }
        }

        Item {
            anchors.fill: parent
            opacity: root.preview ? 1 : 0
            visible: opacity > 0

            Behavior on opacity { Anim { duration: Theme.anim.fast } }

            Grid {
                id: pillGrid

                anchors.centerIn: parent
                columns: root.horizontal ? Math.max(1, root.cfg.pill.length) : 1
                spacing: Theme.spacing.md
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter

                Repeater {
                    model: root.cfg.cyclePill ? [] : root.cfg.pill

                    PillLoader {
                        // The grid skips hidden items, so unavailable widgets
                        // take no space.
                        visible: item?.available ?? false
                    }
                }
            }

            Item {
                id: cycleContent

                anchors.fill: parent

                Repeater {
                    model: root.cfg.cyclePill ? root.cfg.pill : []

                    PillLoader {
                        id: cycled

                        anchors.centerIn: parent
                        opacity: cycled === root.cycleWidget ? 1 : 0
                        visible: opacity > 0

                        Behavior on opacity { Anim { duration: Theme.anim.fast } }
                    }
                }
            }
        }

        Item {
            // Keep controls at the panel's final coordinates while the
            // background bounds move and clip the outgoing content.
            x: root.panelX - morph.x
            y: root.panelY - morph.y
            width: root.panelW
            height: root.panelH
            // Fade the content in while the surface is still growing, so the
            // panel reveals itself rather than appearing after a pause; it
            // takes input only once the morph has finished.
            opacity: root.expanded ? 1 : 0
            scale: root.expanded ? 1 : 0.97
            visible: opacity > 0 || root.contentReady
            enabled: root.contentReady

            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation { duration: root.expanded ? Theme.anim.slow * 0.3 : 0 }
                    Anim {
                        duration: root.expanded ? Theme.anim.slow * 0.7 : Theme.anim.fast
                        curve: root.expanded ? Theme.anim.curves.standardDecel : Theme.anim.curves.standardAccel
                    }
                }
            }
            Behavior on scale {
                Anim {
                    duration: root.expanded ? Theme.anim.slow : Theme.anim.exit
                    curve: root.expanded ? Theme.anim.curves.emphasizedDecel : Theme.anim.curves.standardAccel
                }
            }

            Loader {
                id: panelLoader
                anchors.fill: parent
            }
        }

        TextInput {
            id: openingTextInput

            // Capture keystrokes (launcher search) before the expanding panel
            // becomes interactive; Panel.receiveOpeningInput() gets them.
            width: 1
            height: 1
            opacity: 0
            enabled: root.expanded && !root.contentReady && (root.panel?.acceptsOpeningInput ?? false)
            onAccepted: root.openingInputAccepted = true
        }

        // Hairline edge, drawn above the content so full-bleed panels keep it.
        Rectangle {
            anchors.fill: parent
            radius: morph.radius
            color: "transparent"
            border.width: Theme.border.width
            border.color: Theme.border.color
            z: 10
        }
    }

    component PillLoader: EntryLoader {
        id: pillLoader

        required property var modelData

        entry: modelData
        folder: "modules/edges/pills"
        context: ({ screen: root.screen, edge: root.edge })

        Connections {
            target: pillLoader.item
            ignoreUnknownSignals: true

            function onRevealRequested(duration: int): void {
                root.revealTemporarily(duration, pillLoader.item);
            }
        }
    }
}
