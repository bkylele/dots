import QtQuick
import qs.components
import qs.theme

// The card list shared by the popups and the history panel, so both animate
// cards the same way. New cards fade and slide in a short distance from the
// outer edge; removed cards leave quickly towards it; ListView animates
// displaced delegates separately, so the other cards glide out of the way.
//
// Exit animations must not outlast Theme.anim.normal: Notifs keeps a
// dismissed entry alive for that long (deferCleanup) so the delegate keeps
// its contents while it animates.
StyledListView {
    id: root

    // Side of the screen the cards sit on: 1 = right edge, -1 = left edge.
    property int edgeSide: 1
    readonly property real slideDistance: Theme.spacing.xl * 2

    spacing: Theme.spacing.sm

    add: Transition {
        ParallelAnimation {
            Anim {
                property: "x"
                from: root.edgeSide * root.slideDistance
                to: 0
                duration: Theme.anim.slow
                curve: Theme.anim.curves.emphasizedDecel
            }
            Anim {
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.anim.normal
                curve: Theme.anim.curves.emphasizedDecel
            }
        }
    }

    // The popup window is created on the first notification, so that first
    // card uses populate instead of add.
    populate: Transition {
        ParallelAnimation {
            Anim {
                property: "x"
                from: root.edgeSide * root.slideDistance
                to: 0
                duration: Theme.anim.slow
                curve: Theme.anim.curves.emphasizedDecel
            }
            Anim {
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.anim.normal
                curve: Theme.anim.curves.emphasizedDecel
            }
        }
    }

    addDisplaced: Transition {
        Anim {
            property: "y"
        }
    }

    remove: Transition {
        ParallelAnimation {
            Anim {
                property: "x"
                to: root.edgeSide * root.slideDistance
                duration: Theme.anim.fast
                curve: Theme.anim.curves.standardAccel
            }
            Anim {
                property: "opacity"
                to: 0
                duration: Theme.anim.fast
                curve: Theme.anim.curves.standardAccel
            }
        }
    }

    removeDisplaced: Transition {
        Anim {
            property: "y"
        }
    }
}
