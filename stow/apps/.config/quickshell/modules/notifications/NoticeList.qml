import QtQuick
import qs.components
import qs.theme

// The card list shared by the popups and the history panel, so both slide
// cards the same way. New cards enter from the outer edge and removed cards
// leave towards it; ListView animates displaced delegates separately, so the
// other cards glide out of the way.
StyledListView {
    id: root

    // Side of the screen the cards sit on: 1 = right edge, -1 = left edge.
    property int edgeSide: 1

    spacing: Theme.spacing.sm

    add: Transition {
        Anim {
            property: "x"
            from: root.edgeSide * root.width
        }
    }

    // The popup window is created on the first notification, so that first
    // card uses populate instead of add.
    populate: Transition {
        Anim {
            property: "x"
            from: root.edgeSide * root.width
        }
    }

    addDisplaced: Transition {
        Anim {
            property: "y"
        }
    }

    remove: Transition {
        Anim {
            property: "x"
            to: root.edgeSide * root.width
        }
    }

    removeDisplaced: Transition {
        Anim {
            property: "y"
        }
    }
}
