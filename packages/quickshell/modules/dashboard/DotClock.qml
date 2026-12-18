pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.config
import qs.services
import qs.theme

Item {
    id: root

    readonly property int seconds: Time.seconds
    readonly property real diameter: Math.min(width, height)
    readonly property real ringRadius: diameter * 0.465
    readonly property int hour: Config.general.clock24h ? Time.hours : (Time.hours % 12 || 12)
    readonly property int digitSize: Math.round(diameter * 0.285)

    Accessible.role: Accessible.StaticText
    Accessible.name: Time.format(Time.timeFormat)

    Column {
        anchors.centerIn: parent
        spacing: -root.diameter * 0.015

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.hour < 10 ? "0" + root.hour : String(root.hour)
            font.pixelSize: root.digitSize
            font.weight: Font.ExtraBold
            lineHeight: 0.92
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.format("mm")
            font.pixelSize: root.digitSize
            font.weight: Font.Light
            color: Theme.color.textMuted
            lineHeight: 0.92
        }
    }

    Repeater {
        model: 60
        delegate: StyledRect {
            required property int index
            readonly property real angle: index * Math.PI / 30 - Math.PI / 2

            width: Math.max(2, root.diameter * (index % 5 === 0 ? 0.031 : 0.019))
            height: width
            radius: width / 2
            x: root.width / 2 + Math.cos(angle) * root.ringRadius - radius
            y: root.height / 2 + Math.sin(angle) * root.ringRadius - radius
            color: index <= root.seconds ? Theme.color.text : Theme.color.inactive
        }
    }
}
