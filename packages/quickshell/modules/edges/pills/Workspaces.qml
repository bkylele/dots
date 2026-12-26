pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.theme
import qs.components
import qs.services

// niri's workspaces on this screen: a hollow dot for each, filled for the
// active one. niri adds and removes workspaces as windows come and go; dots
// fade and slide in and out with them. Switching workspace pops the pill out
// for `revealDuration` ms, and scrolling over it switches workspace.
// Options: revealDuration.
PillWidget {
    id: root

    property int revealDuration: 1200

    readonly property string output: screen?.name ?? ""
    readonly property var spaces: Niri.workspacesOn(output)
    readonly property var activeId: spaces.find(w => w.is_active)?.id ?? null
    readonly property int pitch: Theme.font.lg + Theme.spacing.xs
    property bool ready: false

    available: Niri.available && spaces.length > 0
    implicitWidth: vertical ? pitch : dots.contentWidth
    implicitHeight: vertical ? dots.contentHeight : pitch

    // Wait for the first event-stream snapshot before reacting to changes, so
    // starting the shell doesn't pop every pill.
    Timer {
        running: root.spaces.length > 0 && !root.ready
        interval: Theme.anim.slow
        onTriggered: root.ready = true
    }

    onActiveIdChanged: {
        if (ready && activeId !== null && !Niri.overviewOpen)
            revealRequested(revealDuration);
        if (targetIndex >= 0 && spaces[targetIndex]?.id === activeId)
            targetIndex = -1;
    }

    // Scrolling over the pill moves through this screen's workspaces: one per
    // wheel notch (touchpads build up a notch's worth first), down for the
    // next and up for the previous, stopping at the ends. Fast scrolling
    // counts from the workspace already asked for, not niri's last reply.
    property real wheelDelta: 0
    property int targetIndex: -1

    function scrollBy(steps: int): void {
        const from = targetIndex >= 0 ? targetIndex : spaces.findIndex(w => w.id === activeId);
        const to = Math.max(0, Math.min(spaces.length - 1, from + steps));
        if (from < 0 || to === from)
            return;
        targetIndex = to;
        Niri.action("FocusWorkspace", { reference: { Id: spaces[to].id } });
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            root.wheelDelta += delta;
            const steps = Math.trunc(root.wheelDelta / 120);
            if (steps !== 0) {
                root.wheelDelta -= steps * 120;
                root.scrollBy(-steps);
            }
        }
    }

    // Forget a request niri never carried out (say, the workspace vanished).
    Timer {
        running: root.targetIndex >= 0
        interval: Theme.anim.emphasized
        onTriggered: root.targetIndex = -1
    }

    Accessible.role: Accessible.StaticText
    Accessible.name: qsTr("Workspace %1 of %2")
        .arg(spaces.findIndex(w => w.id === activeId) + 1).arg(spaces.length)

    ListView {
        id: dots

        anchors.fill: parent
        orientation: root.vertical ? ListView.Vertical : ListView.Horizontal
        interactive: false
        // Keyed by workspace id, so a dot keeps its delegate (and its
        // animations) when niri renumbers or reorders workspaces.
        model: ScriptModel {
            values: root.spaces.map(w => w.id)
        }

        delegate: Item {
            id: dot

            required property var modelData
            readonly property bool active: modelData === root.activeId

            width: root.pitch
            height: root.pitch

            // Two glyphs crossfade, so the fill eases in rather than snapping.
            Repeater {
                model: ["○", "●"]

                StyledText {
                    required property string modelData
                    required property int index

                    anchors.centerIn: parent
                    text: modelData
                    font.pixelSize: Theme.font.md
                    color: dot.active ? Theme.color.text : Theme.color.textMuted
                    opacity: (index === 1) === dot.active ? 1 : 0
                    scale: index === 1 ? (dot.active ? 1 : 0.6) : 1

                    Behavior on opacity {
                        Anim {
                            duration: Theme.anim.normal
                            curve: Theme.anim.curves.effects
                        }
                    }
                    Behavior on scale {
                        Anim {
                            duration: Theme.anim.normal
                            curve: Theme.anim.curves.expressive
                        }
                    }
                }
            }
        }

        add: Transition {
            ParallelAnimation {
                Anim {
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Theme.anim.normal
                    curve: Theme.anim.curves.standardDecel
                }
                Anim {
                    property: "scale"
                    from: 0.4
                    to: 1
                    duration: Theme.anim.normal
                    curve: Theme.anim.curves.expressive
                }
            }
        }

        remove: Transition {
            ParallelAnimation {
                Anim {
                    property: "opacity"
                    to: 0
                    duration: Theme.anim.fast
                    curve: Theme.anim.curves.standardAccel
                }
                Anim {
                    property: "scale"
                    to: 0.4
                    duration: Theme.anim.fast
                    curve: Theme.anim.curves.standardAccel
                }
            }
        }

        displaced: Transition {
            Anim {
                properties: "x,y"
            }
        }
    }
}
