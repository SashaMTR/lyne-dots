pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    SettingsGroup {
        title: I18n.tr("Dictation")

        ToggleRow {
            label: I18n.tr("Enable dictation")
            description: I18n.tr("The local Whisper model runs on this machine; nothing is sent to the cloud")
            path: "dictation.enabled"
        }

        SelectRow {
            label: I18n.tr("Model")
            description: I18n.tr("Larger models are more accurate but slower")
            path: "dictation.model"
            segmentWidth: Config.fontSizeNormal * 5
            options: [
                {
                    label: I18n.tr("Base"),
                    value: "base"
                },
                {
                    label: I18n.tr("Small"),
                    value: "small"
                }
            ]
        }

        SelectRow {
            label: I18n.tr("Language")
            path: "dictation.language"
            segmentWidth: Config.fontSizeNormal * 5
            options: [
                {
                    label: I18n.tr("French"),
                    value: "fr"
                },
                {
                    label: I18n.tr("English"),
                    value: "en"
                }
            ]
        }

        SelectRow {
            label: I18n.tr("Insert as")
            path: "dictation.insert"
            segmentWidth: Config.fontSizeNormal * 5
            options: [
                {
                    label: I18n.tr("Type"),
                    value: "type"
                },
                {
                    label: I18n.tr("Clipboard"),
                    value: "clipboard"
                }
            ]
        }

        SettingRow {
            label: I18n.tr("Status")
            description: {
                if (!DictationService.enabled)
                    return I18n.tr("Off");
                if (DictationService.recording)
                    return I18n.tr("Recording… press the shortcut again to stop");
                if (DictationService.status === "transcribing")
                    return I18n.tr("Transcribing…");
                if (DictationService.status === "error")
                    return I18n.tr("The microphone or Whisper model was not available");
                return I18n.tr("Ready");
            }
            path: ""

            ActionButton {
                icon: DictationService.recording ? "󰓛" : "󰍬"
                text: DictationService.recording ? I18n.tr("Stop") : I18n.tr("Start")
                enabled: DictationService.enabled
                onClicked: DictationService.toggle()
            }
        }

        SettingRow {
            label: I18n.tr("Shortcut")
            description: I18n.tr("Super + Alt + D")
            path: ""
        }
    }
}
