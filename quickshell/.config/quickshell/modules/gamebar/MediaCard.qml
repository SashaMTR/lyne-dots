import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

RowLayout {
    id: root

    spacing: Config.padding

    Rectangle {
        Layout.preferredWidth: 72
        Layout.preferredHeight: 72
        radius: Config.radius
        color: Config.surface1Color
        clip: true

        Image {
            anchors.fill: parent
            source: MprisService.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            visible: MprisService.artUrl !== ""
        }

        Text {
            anchors.centerIn: parent
            visible: MprisService.artUrl === ""
            text: "󰎆"
            font.family: Config.font
            font.pixelSize: Config.fontSizeIcon
            color: Config.accentColor
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        Text {
            Layout.fillWidth: true
            text: MprisService.hasPlayer ? MprisService.title : I18n.tr("Nothing playing")
            font.family: Config.font
            font.pixelSize: Config.fontSizeNormal
            font.bold: true
            color: Config.textColor
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: MprisService.hasPlayer ? MprisService.artist : ""
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
            elide: Text.ElideRight
        }

        RowLayout {
            spacing: Config.spacing

            ActionButton {
                icon: "󰒮"
                text: ""
                enabled: MprisService.hasPlayer && MprisService.canPrevious
                onClicked: MprisService.previous()
            }

            ActionButton {
                icon: MprisService.isPlaying ? "󰏤" : "󰐊"
                text: ""
                enabled: MprisService.hasPlayer && MprisService.canToggle
                onClicked: MprisService.playPause()
            }

            ActionButton {
                icon: "󰒭"
                text: ""
                enabled: MprisService.hasPlayer && MprisService.canNext
                onClicked: MprisService.next()
            }
        }
    }
}
