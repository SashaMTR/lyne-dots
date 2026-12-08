pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.services

// Miniature of a desktop widget in one WidgetTheme style.
Item {
    id: root

    property string value: "glass"

    readonly property var style: WidgetTheme.data(value)

    implicitHeight: 58

    Rectangle {
        anchors.centerIn: parent
        width: parent.width * 0.78
        height: 44
        radius: Math.min(root.style.radius, 20)
        color: root.style.background
        border.width: root.style.borderWidth
        border.color: root.style.borderColor

        Text {
            anchors.left: parent.left
            anchors.leftMargin: Config.padding * 2
            anchors.verticalCenter: parent.verticalCenter
            text: "12:30"
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            font.bold: true
            color: Config.textColor
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: Config.padding * 2
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Repeater {
                model: 3
                Rectangle {
                    required property int index

                    width: 5
                    height: 5
                    radius: 2.5
                    color: index === 0 ? root.style.accent : Qt.alpha(Config.textColor, 0.35)
                }
            }
        }
    }
}
