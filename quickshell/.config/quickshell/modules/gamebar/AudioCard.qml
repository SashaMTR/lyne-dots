import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

ColumnLayout {
    id: root

    spacing: Config.spacing

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.padding

        Text {
            Layout.fillWidth: true
            text: AudioService.sinkReady ? AudioService.deviceName(AudioService.sink) : I18n.tr("No output device")
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            font.bold: true
            color: Config.textColor
            elide: Text.ElideRight
        }

        Text {
            text: Math.round(AudioService.volume * 100) + "%"
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }

        ActionButton {
            icon: AudioService.muted ? "󰝟" : "󰕾"
            text: ""
            enabled: AudioService.sinkReady
            onClicked: AudioService.toggleMute()
        }
    }

    QsSlider {
        Layout.fillWidth: true
        from: 0
        to: Math.max(1, AudioService.maxVolume)
        value: AudioService.volume
        onMoved: v => AudioService.setVolume(v)
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.padding

        Text {
            Layout.fillWidth: true
            text: AudioService.sourceReady ? AudioService.deviceName(AudioService.source) : I18n.tr("No input device")
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            font.bold: true
            color: Config.textColor
            elide: Text.ElideRight
        }

        Text {
            text: Math.round(AudioService.sourceVolume * 100) + "%"
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }

        ActionButton {
            icon: AudioService.sourceMuted ? "󰍭" : "󰍬"
            text: ""
            enabled: AudioService.sourceReady
            onClicked: AudioService.toggleSourceMute()
        }
    }

    QsSlider {
        Layout.fillWidth: true
        from: 0
        to: 1.5
        value: AudioService.sourceVolume
        onMoved: v => AudioService.setSourceVolume(v)
    }
}
