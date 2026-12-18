import QtQuick
import qs.theme

// Single-line text input with a placeholder. Forward focus with
// `field.input.forceActiveFocus()`.
StyledRect {
    id: root

    property alias input: input
    property alias text: input.text
    property string placeholder: ""
    property bool password: false
    // Keep the text out of input-method prediction and history. On by default
    // for passwords; set it where an answer may be shown but is still secret.
    property bool sensitive: password

    signal accepted
    signal keyPressed(KeyEvent event)

    implicitWidth: 240
    implicitHeight: Theme.size.button
    radius: Theme.radius.md
    color: Theme.color.card
    border.width: input.activeFocus ? 1 : 0
    border.color: Theme.color.accent

    TextInput {
        id: input

        anchors.fill: parent
        anchors.leftMargin: Theme.spacing.md
        anchors.rightMargin: Theme.spacing.md
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.color.text
        font.family: Theme.font.family
        font.pixelSize: Theme.font.md
        selectionColor: Theme.alpha(Theme.color.accent, 0.35)
        selectedTextColor: Theme.color.text
        clip: true
        selectByMouse: true
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        inputMethodHints: root.sensitive ? Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase : Qt.ImhNone
        onAccepted: root.accepted()
        Keys.onPressed: event => root.keyPressed(event)

        StyledText {
            anchors.fill: parent
            text: root.placeholder
            color: Theme.color.textDim
            font: input.font
            visible: input.text === ""
        }
    }
}
