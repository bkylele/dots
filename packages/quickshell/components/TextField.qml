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
    border.width: input.activeFocus ? Theme.border.focus : Theme.border.width
    border.color: input.activeFocus ? Theme.color.accent : Theme.border.color

    Behavior on border.color {
        ColorAnim {
            duration: Theme.anim.fast
        }
    }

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
        // A slim accent caret; TextInput blinks it.
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.color.accent
        }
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
            opacity: input.text === "" ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                Anim {
                    duration: Theme.anim.fast
                }
            }
        }
    }
}
