import QtQuick
import qs.theme

// A small label above a group of controls ("Output", "Applications").
StyledText {
    font.pixelSize: Theme.font.sm
    font.weight: Font.DemiBold
    color: Theme.color.textMuted
    elide: Text.ElideRight
}
