pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../../components/"

// Discord's own audio streams, with a volume and mute per stream. Discord
// does not expose its voice state without a plugin, so the card only shows
// what PipeWire sees.
ColumnLayout {
    id: root

    readonly property var streams: AudioService.appStreams.filter(n => /discord|vesktop|webcord/i.test((n.properties["application.name"] || "") + " " + n.name))
    property bool running: false

    function streamVolume(node) {
        return node.audio ? node.audio.volume : 0;
    }

    function streamMuted(node) {
        return node.audio ? node.audio.muted : false;
    }

    spacing: Config.spacing

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.padding

        Text {
            Layout.fillWidth: true
            text: root.running ? I18n.tr("Discord is running") : I18n.tr("Discord is not running")
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            font.bold: true
            color: root.running ? Config.successColor : Config.subtextColor
        }

        ActionButton {
            icon: "󰐊"
            text: I18n.tr("Open")
            onClicked: Quickshell.execDetached(["sh", "-c", "command -v discord >/dev/null 2>&1 && discord >/dev/null 2>&1 & command -v vesktop >/dev/null 2>&1 && vesktop >/dev/null 2>&1 & command -v webcord >/dev/null 2>&1 && webcord >/dev/null 2>&1 & exit 0"])
        }
    }

    Text {
        Layout.fillWidth: true
        visible: !root.running
        text: I18n.tr("Install Discord, Vesktop or WebCord to see its streams here.")
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall - 1
        color: Config.subtextColor
        wrapMode: Text.Wrap
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.running
        spacing: Config.spacing

        Repeater {
            model: root.streams

            ColumnLayout {
                id: stream
                required property var modelData

                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Config.padding

                    Text {
                        Layout.fillWidth: true
                        text: AudioService.streamName(stream.modelData)
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall
                        color: Config.textColor
                        elide: Text.ElideRight
                    }

                    Text {
                        text: Math.round(root.streamVolume(stream.modelData) * 100) + "%"
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall - 1
                        color: Config.subtextColor
                    }

                    ActionButton {
                        icon: root.streamMuted(stream.modelData) ? "󰝟" : "󰕾"
                        text: ""
                        onClicked: AudioService.toggleStreamMute(stream.modelData)
                    }
                }

                QsSlider {
                    Layout.fillWidth: true
                    from: 0
                    to: Math.max(1, AudioService.maxVolume)
                    value: root.streamVolume(stream.modelData)
                    onMoved: v => AudioService.setStreamVolume(stream.modelData, v)
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.streams.length === 0
            text: I18n.tr("No Discord voice stream yet")
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }
    }

    Process {
        id: check

        command: ["sh", "-c", "pgrep -x 'Discord|discord|vesktop|WebCord|webcord' >/dev/null 2>&1 && echo running || echo stopped"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root.running = text.trim() === "running";
                poll.restart();
            }
        }
    }

    Timer {
        id: poll

        interval: 5000
        onTriggered: check.running = true
    }
}
