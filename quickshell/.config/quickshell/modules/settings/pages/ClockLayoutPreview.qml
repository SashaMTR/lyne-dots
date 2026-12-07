pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.services

// Miniature of a clock widget layout.
Item {
    id: root

    property string value: "compact"

    readonly property var style: WidgetTheme.current
    readonly property bool orb: value === "orb"
    readonly property bool flip: value === "flip"
    readonly property bool hero: value === "hero"

    implicitHeight: 64

    Rectangle {
        anchors.centerIn: parent
        width: root.orb ? 48 : parent.width * 0.82
        height: root.orb ? 48 : 44
        radius: root.orb ? width / 2 : Math.min(root.style.radius, 18)
        color: root.style.background
        border.width: root.style.borderWidth
        border.color: root.style.borderColor

        // Big time / compact
        Text {
            anchors.centerIn: parent
            visible: !root.flip && root.value !== "analog"
            text: "12:30"
            font.family: Config.font
            font.pixelSize: root.hero ? Config.fontSizeIconLarge : Config.fontSizeSmall
            font.bold: true
            color: Config.textColor
        }

        // Analog
        Rectangle {
            visible: root.value === "analog"
            anchors.centerIn: parent
            width: 28
            height: 28
            radius: 14
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(Config.textColor, 0.7)

            Rectangle {
                anchors.centerIn: parent
                width: 1
                height: 10
                color: Config.accentColor
            }
        }

        Row {
            visible: root.flip
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                model: ["12", "30"]

                Rectangle {
                    width: 16
                    height: 22
                    radius: 3
                    color: Qt.alpha(Config.textColor, 0.1)

                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        font.family: Config.font
                        font.pixelSize: 8
                        font.bold: true
                        color: Config.textColor
                    }
                }
            }
        }
    }
}
