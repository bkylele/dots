import QtQuick
import qs.theme

// A rounded well inside a panel: the card tone with a hairline border. Use it
// for every grouped block (meters, quick actions, list sections) so cards read
// the same everywhere. `raised` steps it up one tone (a card inside a card, or
// a selected one).
StyledRect {
    property bool raised: false

    radius: Theme.radius.lg
    color: raised ? Theme.color.cardHigh : Theme.color.card
    border.width: Theme.border.width
    border.color: Theme.border.color
}
