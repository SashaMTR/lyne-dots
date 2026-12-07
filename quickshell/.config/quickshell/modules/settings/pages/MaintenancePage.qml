pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// Settings › System › Maintenance: one place for the state of the machine,
// the updates, the critical backup, SMART and USBGuard.
ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    Component.onCompleted: {
        MaintenanceService.refresh();
        UsbGuardService.refresh();
        SnapshotService.refresh();
        NewsService.refresh();
        FirmwareService.refresh();
    }

    readonly property var status: MaintenanceService.data
    readonly property real diskPercent: (status.diskTotal ?? 0) > 0 ? (status.diskUsed / status.diskTotal) * 100 : 0

    // ================= UPDATES =================
    SettingsGroup {
        title: I18n.tr("Updates")

        SettingRow {
            label: I18n.tr("System packages")
            description: MaintenanceService.loading ? I18n.tr("Checking the repositories…") : MaintenanceService.totalUpdates === 0 ? I18n.tr("Everything is up to date") : I18n.tr("%1 repository and %2 AUR updates", MaintenanceService.repoUpdates, MaintenanceService.aurUpdates)
            descriptionColor: MaintenanceService.totalUpdates > 0 ? Config.warningColor : Config.subtextColor
            path: ""

            leading: Text {
                text: MaintenanceService.totalUpdates > 0 ? "󰚰" : "󰄬"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: MaintenanceService.totalUpdates > 0 ? Config.warningColor : Config.successColor
            }

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Check")
                opacity: MaintenanceService.loading ? 0.6 : 1
                onClicked: MaintenanceService.refresh()
            }

            ActionButton {
                visible: MaintenanceService.totalUpdates > 0
                icon: "󰚰"
                text: I18n.tr("Update")
                baseColor: Config.accentColor
                hoverColor: Qt.lighter(Config.accentColor, 1.1)
                textColor: Config.textReverseColor
                onClicked: MaintenanceService.updateSystem()
            }
        }

        InfoRow {
            label: I18n.tr("Repositories")
            value: MaintenanceService.repoUpdates + " " + I18n.trn("package", "packages", MaintenanceService.repoUpdates)
        }

        InfoRow {
            label: "AUR"
            value: MaintenanceService.aurUpdates + " " + I18n.trn("package", "packages", MaintenanceService.aurUpdates)
        }
    }

    // ================= NEWS =================
    SettingsGroup {
        title: I18n.tr("News")
        visible: NewsService.items.length > 0

        Repeater {
            model: NewsService.items.slice(0, 4)

            SettingRow {
                required property var modelData

                label: modelData.title
                description: modelData.source + " · " + modelData.date
                descriptionColor: NewsService.isCritical(modelData) ? Config.warningColor : Config.subtextColor

                leading: Text {
                    text: NewsService.isCritical(modelData) ? "󰅚" : "󰎆"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: NewsService.isCritical(modelData) ? Config.warningColor : Config.subtextColor
                }

                ActionButton {
                    icon: "󰏌"
                    text: I18n.tr("Open")
                    onClicked: NewsService.open(modelData)
                }
            }
        }

        SettingRow {
            label: NewsService.loading ? I18n.tr("Reading news…") : I18n.tr("Arch and CachyOS news")
            description: NewsService.lastError !== "" ? NewsService.lastError : I18n.tr("Read before a major update")
            path: ""

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: NewsService.refresh()
            }
        }
    }

    // ================= FIRMWARE =================
    SettingsGroup {
        title: I18n.tr("Firmware")
        visible: FirmwareService.devices.length > 0

        SettingRow {
            label: I18n.tr("Devices")
            description: FirmwareService.loading ? I18n.tr("Checking…") : FirmwareService.devices.length + " " + I18n.tr("devices") + " · " + FirmwareService.updates.length + " " + I18n.tr("updates")

            leading: Text {
                text: FirmwareService.updates.length > 0 ? "󰚰" : "󰄬"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: FirmwareService.updates.length > 0 ? Config.warningColor : Config.successColor
            }

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Check")
                onClicked: FirmwareService.refresh()
            }

            ActionButton {
                visible: FirmwareService.updates.length > 0
                icon: "󰚰"
                text: I18n.tr("Update")
                onClicked: FirmwareService.update()
            }
        }

        Repeater {
            model: FirmwareService.updates

            SettingRow {
                required property var modelData

                label: modelData.Name
                description: modelData.Version + " · " + (modelData.Releases?.length ?? 0) + " " + I18n.tr("releases")
                path: ""
            }
        }
    }

    // ================= BACKUP =================
    SettingsGroup {
        title: I18n.tr("Critical backup")

        SettingRow {
            label: I18n.tr("Last backup")
            description: MaintenanceService.backupPath === "" ? I18n.tr("No backup found") : MaintenanceService.ageText(status.backupAge ?? 0) + " · " + MaintenanceService.formatBytes(status.backupSize ?? 0)
            descriptionColor: (status.backupAge ?? 0) > 86400 * 7 ? Config.warningColor : Config.subtextColor

            leading: Text {
                text: "󰁯"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: (status.backupAge ?? 0) > 86400 * 7 ? Config.warningColor : Config.accentColor
            }

            ActionButton {
                icon: "󰆓"
                text: I18n.tr("Back up now")
                opacity: MaintenanceService.busy ? 0.6 : 1
                onClicked: MaintenanceService.backup()
            }

            ActionButton {
                icon: "󰄬"
                text: I18n.tr("Verify")
                opacity: MaintenanceService.busy ? 0.6 : 1
                onClicked: MaintenanceService.verify()
            }

            ActionButton {
                icon: "󰉋"
                text: I18n.tr("Open")
                onClicked: MaintenanceService.openBackupFolder()
            }
        }

        InfoRow {
            label: I18n.tr("Archive")
            value: MaintenanceService.backupPath !== "" ? MaintenanceService.backupPath.split("/").pop() : ""
        }
    }

    // ================= DISK =================
    SettingsGroup {
        title: I18n.tr("Disk and health")

        InfoRow {
            label: I18n.tr("SMART")
            value: MaintenanceService.smart
        }

        InfoRow {
            label: I18n.tr("Disk")
            value: MaintenanceService.formatBytes(status.diskUsed ?? 0) + " / " + MaintenanceService.formatBytes(status.diskTotal ?? 0) + " (" + Math.round(root.diskPercent) + "%)"
        }

        InfoRow {
            label: I18n.tr("NVMe temperature")
            value: MaintenanceService.nvmeTemp + " °C"
        }

        InfoRow {
            label: I18n.tr("NVMe wear")
            value: MaintenanceService.nvmeUsed + " %"
        }

        InfoRow {
            label: I18n.tr("NVMe spare")
            value: MaintenanceService.nvmeSpare + " %"
        }

        InfoRow {
            label: I18n.tr("NVMe written")
            value: MaintenanceService.nvmeWritten
        }

        SettingRow {
            label: I18n.tr("Package cache")
            description: I18n.tr("Old downloaded packages kept by pacman")

            leading: Text {
                text: "󰋊"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: Config.subtextColor
            }

            ActionButton {
                icon: "󰃢"
                text: I18n.tr("Clean")
                onClicked: MaintenanceService.cleanup()
            }

            Text {
                text: MaintenanceService.formatBytes(status.pkgCache ?? 0)
                font.family: Config.font
                font.pixelSize: Config.fontSizeNormal
                color: Config.subtextColor
            }
        }

        SettingRow {
            label: I18n.tr("Trash")
            description: I18n.trn("%n item", "%n items", status.trashCount ?? 0)

            leading: Text {
                text: "󰩹"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: Config.subtextColor
            }

            ActionButton {
                icon: "󰃢"
                text: I18n.tr("Empty")
                onClicked: MaintenanceService.emptyTrash()
            }

            Text {
                text: MaintenanceService.formatBytes(status.trashSize ?? 0)
                font.family: Config.font
                font.pixelSize: Config.fontSizeNormal
                color: Config.subtextColor
            }
        }
    }

    // ================= SYSTEM =================
    SettingsGroup {
        title: I18n.tr("System")

        InfoRow {
            label: I18n.tr("Failed services")
            value: MaintenanceService.failedUnits === 0 ? I18n.tr("None") : String(MaintenanceService.failedUnits)
        }

        InfoRow {
            label: I18n.tr("Reboot required")
            value: MaintenanceService.rebootRequired ? I18n.tr("Yes") : I18n.tr("No")
        }

        InfoRow {
            label: I18n.tr("Kernel")
            value: status.kernel ?? ""
        }
    }

    // ================= USB STORAGE =================
    SettingsGroup {
        title: I18n.tr("USB storage")
        visible: UsbStorageService.count > 0

        Repeater {
            model: UsbStorageService.devices

            SettingRow {
                required property var modelData

                label: modelData.label || modelData.name
                description: modelData.path + " · " + modelData.size + (modelData.fstype !== "" ? " · " + modelData.fstype.toUpperCase() : "") + (modelData.mountpoint !== "" ? " · " + modelData.mountpoint : "")

                leading: Text {
                    text: "󰋊"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: modelData.mountpoint !== "" ? Config.successColor : Config.subtextColor
                }

                ActionButton {
                    visible: modelData.mountpoint === ""
                    icon: "󰋊"
                    text: I18n.tr("Mount")
                    onClicked: UsbStorageService.mount(modelData)
                }

                ActionButton {
                    visible: modelData.mountpoint !== ""
                    icon: "󰉋"
                    text: I18n.tr("Open")
                    onClicked: UsbStorageService.open(modelData)
                }

                ActionButton {
                    icon: "󰚕"
                    text: I18n.tr("Eject")
                    onClicked: UsbStorageService.eject(modelData)
                }
            }
        }
    }

    // ================= SNAPSHOTS =================
    SettingsGroup {
        title: I18n.tr("Snapshots")
        visible: SnapshotService.count > 0

        SettingRow {
            label: I18n.tr("Root snapshots")
            description: SnapshotService.count + " · " + I18n.tr("read-only, rollback command copied")

            leading: Text {
                text: "󰃢"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: Config.subtextColor
            }

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: SnapshotService.refresh()
            }
        }

        Repeater {
            model: SnapshotService.snapshots.slice(0, 8)

            SettingRow {
                required property var modelData

                label: "#" + modelData.number + " · " + modelData.type
                description: modelData.date + " · " + (modelData.description.length > 70 ? modelData.description.slice(0, 70) + "…" : modelData.description)

                ActionButton {
                    icon: "󰆏"
                    text: I18n.tr("Copy rollback")
                    onClicked: SnapshotService.copyRollback(modelData)
                }
            }
        }
    }

    // ================= BOOT =================
    SettingsGroup {
        title: I18n.tr("Boot & Secure Boot")

        InfoRow {
            label: I18n.tr("Secure Boot")
            value: MaintenanceService.secureBoot
        }

        InfoRow {
            label: I18n.tr("Boot entry")
            value: MaintenanceService.bootEntry
        }

        InfoRow {
            label: I18n.tr("Pacnew files")
            value: String(MaintenanceService.pacnewCount)
        }
    }

    // ================= USBGUARD =================
    SettingsGroup {
        title: I18n.tr("USBGuard")
        visible: UsbGuardService.available

        InfoRow {
            label: I18n.tr("Guard")
            value: UsbGuardService.active ? I18n.tr("Active") : I18n.tr("Stopped")
        }

        InfoRow {
            label: I18n.tr("Blocked devices")
            value: String(UsbGuardService.blockedCount)
        }

        Repeater {
            model: UsbGuardService.blocked

            SettingRow {
                required property var modelData

                label: modelData.name
                description: modelData.vendorProduct + (modelData.port !== "" ? " · " + modelData.port : "")

                leading: Text {
                    text: "󰕓"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.warningColor
                }

                ActionButton {
                    icon: "󰄬"
                    text: I18n.tr("Allow")
                    baseColor: Config.accentColor
                    hoverColor: Qt.lighter(Config.accentColor, 1.1)
                    textColor: Config.textReverseColor
                    onClicked: UsbGuardService.allow(modelData.id)
                }
            }
        }

        SettingRow {
            visible: UsbGuardService.blockedCount === 0
            label: I18n.tr("No blocked device")
            description: I18n.tr("A popup appears when a new USB device is blocked by the guard")
            path: ""
        }
    }

    // ================= FEEDBACK =================
    Text {
        Layout.fillWidth: true
        visible: MaintenanceService.lastError !== "" || MaintenanceService.message !== ""
        text: MaintenanceService.lastError !== "" ? MaintenanceService.lastError : MaintenanceService.message
        wrapMode: Text.WordWrap
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: MaintenanceService.lastError !== "" ? Config.errorColor : Config.successColor
    }
}
