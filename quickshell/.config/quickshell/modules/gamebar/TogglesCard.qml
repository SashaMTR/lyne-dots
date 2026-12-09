import QtQuick
import qs.config
import qs.services

Flow {
    id: root

    spacing: Config.spacing

    Repeater {
        model: QuickSettingsService.tiles.filter(t => t.tileId !== "gamebar")

        Rectangle {
            id: tile
            required property var modelData

            width: 170
            height: 58
            radius: Config.radius
            color: modelData.active ? Qt.alpha(Config.accentColor, 0.16) : Config.surface1Color
            border.width: modelData.active ? 1 : 0
            border.color: Qt.alpha(Config.accentColor, 0.5)

            Row {
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    margins: Config.padding
                }
                spacing: Config.padding

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: tile.modelData.icon
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconSmall
                    color: tile.modelData.active ? Config.accentColor : Config.subtextColor
                }

                Column {
                    width: parent.width - Config.fontSizeIconSmall - Config.padding
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        width: parent.width
                        text: tile.modelData.label
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall
                        font.bold: true
                        color: Config.textColor
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        text: tile.modelData.status
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall - 1
                        color: Config.subtextColor
                        elide: Text.ElideRight
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: tile.modelData.toggle()
            }
        }
    }
}
