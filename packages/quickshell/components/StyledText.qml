import QtQuick
import qs.theme

// Text in the theme's font and colour. Plain text by default, so strings from
// outside (notification bodies, window titles) can't inject markup; set
// textFormat explicitly where rich text is wanted.
Text {
    color: Theme.color.text
    font.family: Theme.font.family
    font.pixelSize: Theme.font.md
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter

    Behavior on color {
        ColorAnim {}
    }
}
