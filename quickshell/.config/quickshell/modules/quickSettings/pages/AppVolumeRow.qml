pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../../components/"

// One playback stream in the per-app mixer: icon, app name, mute and volume.
Item {
    id: root

    required property var stream
    readonly property var audio: stream?.audio ?? null

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + Config.padding * 2

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -Config.padding
        anchors.rightMargin: -Config.padding
        radius: Config.radiusLarge
        color: Config.surface1Color
        opacity: hover.hovered ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Config.animDurationShort
            }
        }
    }

    HoverHandler {
        id: hover
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        spacing: Math.round(Config.padding / 2)

        RowLayout {
            Layout.fillWidth: true
            spacing: Config.spacing

            Rectangle {
                implicitWidth: Config.fontSizeIconSmall * 2
                implicitHeight: implicitWidth
                radius: Config.radiusLarge
                color: root.audio?.muted ? Config.surface2Color : Config.accentColor

                Text {
                    anchors.centerIn: parent
                    text: AudioService.streamIcon(root.stream)
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconSmall
                    color: root.audio?.muted ? Config.subtextColor : Config.textReverseColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: AudioService.streamName(root.stream)
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeNormal
                    font.bold: true
                    color: Config.textColor
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.stream?.properties["media.name"] !== undefined && root.stream.properties["media.name"] !== AudioService.streamName(root.stream)
                    text: root.stream?.properties["media.name"] ?? ""
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                    elide: Text.ElideRight
                }
            }

            ActionButton {
                size: Config.fontSizeIconSmall * 1.8
                icon: root.audio?.muted ? "󰝟" : "󰕾"
                textColor: root.audio?.muted ? Config.errorColor : Config.subtextColor
                hoverTextColor: Config.textColor
                onClicked: AudioService.toggleStreamMute(root.stream)
            }
        }

        QsSlider {
            icon: root.audio?.muted ? "󰝟" : "󰕾"
            value: root.audio?.volume ?? 0
            to: 1.5
            stepSize: 0.05
            fillColor: root.audio?.muted ? Config.surface3Color : Config.accentColor
            onMoved: val => AudioService.setStreamVolume(root.stream, val)
            onIconClicked: AudioService.toggleStreamMute(root.stream)
        }
    }
}
