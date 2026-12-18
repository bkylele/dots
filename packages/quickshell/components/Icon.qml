import QtQuick
import qs.theme

// A Nerd Font Material Design icon by name: Icon { name: "wifi" }.
// Names are in assets/icons.json; a literal glyph also works.
StyledText {
    property string name: ""
    property int size: Theme.size.icon

    text: Icons.get(name)
    font.family: Theme.font.icon
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
}
