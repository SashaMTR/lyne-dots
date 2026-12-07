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

    Component.onCompleted: {
        DiskUsageService.refresh();
        BtrfsService.refresh();
    }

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

    SettingsGroup {
        title: I18n.tr("Btrfs scrub")

        InfoRow {
            label: I18n.tr("Status")
            value: BtrfsService.status
        }

        InfoRow {
            label: I18n.tr("Started")
            value: BtrfsService.started
        }

        InfoRow {
            label: I18n.tr("Duration")
            value: BtrfsService.duration
        }

        InfoRow {
            label: I18n.tr("Total")
            value: BtrfsService.total
        }

        InfoRow {
            label: I18n.tr("Rate")
            value: BtrfsService.rate
        }

        InfoRow {
            label: I18n.tr("Errors")
            value: BtrfsService.errors
        }

        SettingRow {
            label: I18n.tr("Last scheduled scrub")
            description: BtrfsService.last !== "" ? BtrfsService.last : I18n.tr("No timer result")
            path: ""

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: BtrfsService.refresh()
            }

            ActionButton {
                icon: "󰐕"
                text: I18n.tr("Start")
                onClicked: BtrfsService.start()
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
