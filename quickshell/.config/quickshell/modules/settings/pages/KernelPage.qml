pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// Installed kernels and boot entries. Set default is the only write action.
ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    Component.onCompleted: KernelService.refresh()

    SettingsGroup {
        title: I18n.tr("Running")

        InfoRow {
            label: I18n.tr("Kernel")
            value: KernelService.running
        }

        InfoRow {
            label: I18n.tr("Secure Boot")
            value: KernelService.secureBoot
        }
    }

    SettingsGroup {
        title: I18n.tr("Installed kernels")

        Repeater {
            model: KernelService.packages

            SettingRow {
                required property var modelData

                label: modelData.name
                description: modelData.version

                leading: Text {
                    text: "󰒋"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.accentColor
                }
            }
        }

        SettingRow {
            label: KernelService.loading ? I18n.tr("Reading…") : I18n.tr("Refresh")
            description: I18n.tr("Installed kernel packages and boot entries")
            path: ""

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: KernelService.refresh()
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Boot entries")

        Repeater {
            model: KernelService.entries

            SettingRow {
                required property var modelData

                label: modelData.title + (modelData.default ? "  ✓" : "")
                description: modelData.id + (modelData.uname !== "" ? " · " + modelData.uname : "")
                descriptionColor: modelData.selected ? Config.accentColor : Config.subtextColor

                ActionButton {
                    visible: !modelData.default
                    icon: "󰄬"
                    text: I18n.tr("Set default")
                    onClicked: KernelService.setDefault(modelData)
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: KernelService.lastError !== ""
        text: KernelService.lastError
        wrapMode: Text.WordWrap
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.errorColor
    }
}
