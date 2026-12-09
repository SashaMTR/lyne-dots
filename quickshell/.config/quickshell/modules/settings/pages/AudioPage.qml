pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// Outputs, inputs and the volume of each application. The shell's audio
// service already owns the PipeWire nodes; this page only exposes them.
ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    SettingsGroup {
        title: I18n.tr("Output")

        SettingRow {
            label: AudioService.sinkReady ? AudioService.deviceName(AudioService.sink) : I18n.tr("No output device")
            description: I18n.tr("Default output")
            belowVisible: AudioService.sinkReady

            leading: Text {
                text: AudioService.deviceIcon(AudioService.sink, true)
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: Config.textColor
            }

            Text {
                text: Math.round(AudioService.volume * 100) + "%"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                font.bold: true
                color: Config.subtextColor
            }

            ActionButton {
                icon: AudioService.muted ? "\u{f0581}" : "\u{f057e}"
                text: AudioService.muted ? I18n.tr("Unmute") : I18n.tr("Mute")
                enabled: AudioService.sinkReady
                onClicked: AudioService.toggleMute()
            }

            below: QsSlider {
                width: parent.width
                icon: ""
                showPercentage: false
                wheelEnabled: false
                from: 0
                to: Math.max(1, AudioService.maxVolume)
                value: AudioService.volume
                onMoved: v => AudioService.setVolume(v)
            }
        }

        Repeater {
            model: AudioService.sinks

            SettingRow {
                id: sinkRow

                required property var modelData

                visible: sinkRow.modelData !== AudioService.sink
                label: AudioService.deviceName(sinkRow.modelData)
                description: I18n.tr("Available output")

                leading: Text {
                    text: AudioService.deviceIcon(sinkRow.modelData, true)
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.subtextColor
                }

                ActionButton {
                    visible: sinkRow.modelData !== AudioService.sink
                    icon: "\u{f0140}"
                    text: I18n.tr("Use")
                    onClicked: AudioService.setDefaultSink(sinkRow.modelData)
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Input")

        SettingRow {
            label: AudioService.sourceReady ? AudioService.deviceName(AudioService.source) : I18n.tr("No input device")
            description: I18n.tr("Default input")
            belowVisible: AudioService.sourceReady

            leading: Text {
                text: AudioService.deviceIcon(AudioService.source, false)
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: Config.textColor
            }

            Text {
                text: Math.round(AudioService.sourceVolume * 100) + "%"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                font.bold: true
                color: Config.subtextColor
            }

            ActionButton {
                icon: AudioService.sourceMuted ? "\u{f036d}" : "\u{f036c}"
                text: AudioService.sourceMuted ? I18n.tr("Unmute") : I18n.tr("Mute")
                enabled: AudioService.sourceReady
                onClicked: AudioService.toggleSourceMute()
            }

            below: QsSlider {
                width: parent.width
                icon: ""
                showPercentage: false
                wheelEnabled: false
                from: 0
                to: 1.5
                value: AudioService.sourceVolume
                onMoved: v => AudioService.setSourceVolume(v)
            }
        }

        Repeater {
            model: AudioService.sources

            SettingRow {
                id: sourceRow

                required property var modelData

                visible: sourceRow.modelData !== AudioService.source
                label: AudioService.deviceName(sourceRow.modelData)
                description: I18n.tr("Available input")

                leading: Text {
                    text: AudioService.deviceIcon(sourceRow.modelData, false)
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.subtextColor
                }

                ActionButton {
                    visible: sourceRow.modelData !== AudioService.source
                    icon: "\u{f0140}"
                    text: I18n.tr("Use")
                    onClicked: AudioService.setDefaultSource(sourceRow.modelData)
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Equalizer")

        ToggleRow {
            label: I18n.tr("Output equalizer")
            description: I18n.tr("Play the output through a Lyne filter; the hardware volume stays as it is")
            path: "audio.fx.eq"
        }

        SliderRow {
            enabled: AudioFxService.eq
            label: I18n.tr("Bass")
            description: I18n.tr("80 Hz shelf")
            path: "audio.fx.eqLow"
            from: -12
            to: 12
            stepSize: 0.5
            format: v => (v > 0 ? "+" : "") + v + " dB"
        }

        SliderRow {
            enabled: AudioFxService.eq
            label: I18n.tr("Low mids")
            description: I18n.tr("250 Hz")
            path: "audio.fx.eqLowMid"
            from: -12
            to: 12
            stepSize: 0.5
            format: v => (v > 0 ? "+" : "") + v + " dB"
        }

        SliderRow {
            enabled: AudioFxService.eq
            label: I18n.tr("Mids")
            description: I18n.tr("1 kHz")
            path: "audio.fx.eqMid"
            from: -12
            to: 12
            stepSize: 0.5
            format: v => (v > 0 ? "+" : "") + v + " dB"
        }

        SliderRow {
            enabled: AudioFxService.eq
            label: I18n.tr("High mids")
            description: I18n.tr("4 kHz")
            path: "audio.fx.eqHighMid"
            from: -12
            to: 12
            stepSize: 0.5
            format: v => (v > 0 ? "+" : "") + v + " dB"
        }

        SliderRow {
            enabled: AudioFxService.eq
            label: I18n.tr("Treble")
            description: I18n.tr("12 kHz shelf")
            path: "audio.fx.eqHigh"
            from: -12
            to: 12
            stepSize: 0.5
            format: v => (v > 0 ? "+" : "") + v + " dB"
        }

        SettingRow {
            visible: AudioFxService.lastError !== ""
            label: I18n.tr("Filter error")
            description: AudioFxService.lastError
        }
    }

    SettingsGroup {
        title: I18n.tr("Microphone EQ")

        ToggleRow {
            label: I18n.tr("Microphone filter")
            description: I18n.tr("Make a Lyne microphone the default input; Jarvis keeps its echo-cancelled source")
            path: "audio.fx.mic"
        }

        ToggleRow {
            enabled: AudioFxService.mic
            label: I18n.tr("Noise suppression")
            description: AudioFxService.noiseAvailable ? I18n.tr("RNNoise removes steady background noise") : I18n.tr("Install noise-suppression-for-voice to enable RNNoise")
            path: "audio.fx.noise"
        }

        SliderRow {
            enabled: AudioFxService.mic
            label: I18n.tr("High-pass")
            description: I18n.tr("Cuts rumble and handling noise")
            path: "audio.fx.micHighpass"
            from: 40
            to: 200
            stepSize: 5
            format: v => v + " Hz"
        }

        SliderRow {
            enabled: AudioFxService.mic
            label: I18n.tr("Warmth")
            description: I18n.tr("200 Hz")
            path: "audio.fx.micLow"
            from: -12
            to: 12
            stepSize: 0.5
            format: v => (v > 0 ? "+" : "") + v + " dB"
        }

        SliderRow {
            enabled: AudioFxService.mic
            label: I18n.tr("Presence")
            description: I18n.tr("1.2 kHz")
            path: "audio.fx.micMid"
            from: -12
            to: 12
            stepSize: 0.5
            format: v => (v > 0 ? "+" : "") + v + " dB"
        }

        SliderRow {
            enabled: AudioFxService.mic
            label: I18n.tr("Clarity")
            description: I18n.tr("4 kHz")
            path: "audio.fx.micHigh"
            from: -12
            to: 12
            stepSize: 0.5
            format: v => (v > 0 ? "+" : "") + v + " dB"
        }
    }

    SettingsGroup {
        title: I18n.tr("Applications")

        Repeater {
            model: AudioService.appStreams

            SettingRow {
                id: appRow

                required property var modelData

                label: AudioService.streamName(appRow.modelData)
                description: (appRow.modelData.properties && appRow.modelData.properties["application.process.binary"]) || I18n.tr("Playing now")
                belowVisible: !!appRow.modelData.audio

                leading: Text {
                    text: AudioService.streamIcon(appRow.modelData)
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.subtextColor
                }

                ActionButton {
                    icon: appRow.modelData.audio && appRow.modelData.audio.muted ? "\u{f0581}" : "\u{f057e}"
                    text: appRow.modelData.audio && appRow.modelData.audio.muted ? I18n.tr("Unmute") : I18n.tr("Mute")
                    onClicked: AudioService.toggleStreamMute(appRow.modelData)
                }

                below: QsSlider {
                    width: parent.width
                    icon: ""
                    showPercentage: false
                    wheelEnabled: false
                    from: 0
                    to: 1.5
                    value: appRow.modelData.audio ? appRow.modelData.audio.volume : 0
                    onMoved: v => AudioService.setStreamVolume(appRow.modelData, v)
                }
            }
        }

        SettingRow {
            visible: AudioService.appStreams.length === 0
            label: I18n.tr("No application is playing")
            description: I18n.tr("Start some audio and it shows up here")
        }
    }
}
