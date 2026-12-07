pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// Largest first-level directories on the root filesystem.
ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    Component.onCompleted: DiskUsageService.refresh()

    SettingsGroup {
        title: I18n.tr("Largest folders")

        Repeater {
            model: DiskUsageService.entries

            SettingRow {
                required property var modelData

                label: modelData.path
                description: DiskUsageService.format(modelData.bytes)

                leading: Text {
                    text: "󰉋"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.subtextColor
                }

                ActionButton {
                    icon: "󰉋"
                    text: I18n.tr("Open")
                    onClicked: DiskUsageService.open(modelData)
                }
            }
        }

        SettingRow {
            label: DiskUsageService.loading ? I18n.tr("Measuring…") : I18n.tr("Scan again")
            description: I18n.tr("First-level folders, root filesystem only")
            path: ""

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: DiskUsageService.refresh()
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: DiskUsageService.lastError !== ""
        text: DiskUsageService.lastError
        wrapMode: Text.WordWrap
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.errorColor
    }
}
