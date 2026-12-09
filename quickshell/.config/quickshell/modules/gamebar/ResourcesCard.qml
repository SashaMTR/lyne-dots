import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Disks, network and the rest of the system that the Performance card
// does not show.
ColumnLayout {
    id: root

    spacing: Config.spacing

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Stat {
            label: I18n.tr("Download")
            value: SystemMonitorService.formatSpeed(SystemMonitorService.netDown)
            detail: SystemMonitorService.netInterface || I18n.tr("No link")
        }

        Stat {
            label: I18n.tr("Upload")
            value: SystemMonitorService.formatSpeed(SystemMonitorService.netUp)
            detail: I18n.tr("%1 sent", SystemMonitorService.formatBytes(SystemMonitorService.netUpTotal))
        }

        Stat {
            label: I18n.tr("Swap")
            value: SystemMonitorService.swapTotal > 0 ? Math.round(SystemMonitorService.swapUsed / SystemMonitorService.swapTotal * 100) + "%" : "—"
            detail: SystemMonitorService.formatBytes(SystemMonitorService.swapUsed) + " / " + SystemMonitorService.formatBytes(SystemMonitorService.swapTotal)
            fraction: SystemMonitorService.swapTotal > 0 ? SystemMonitorService.swapUsed / SystemMonitorService.swapTotal : 0
        }

        Stat {
            label: I18n.tr("GPU memory")
            value: SystemMonitorService.gpuMemTotal > 0 ? Math.round(SystemMonitorService.gpuMemUsed / SystemMonitorService.gpuMemTotal * 100) + "%" : "—"
            detail: SystemMonitorService.gpuPower >= 0 ? Math.round(SystemMonitorService.gpuPower) + " W" : (SystemMonitorService.gpuName || I18n.tr("Unavailable"))
            fraction: SystemMonitorService.gpuMemTotal > 0 ? SystemMonitorService.gpuMemUsed / SystemMonitorService.gpuMemTotal : 0
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.bottomMargin: Config.padding
        spacing: Config.spacing / 2

        Repeater {
            model: SystemMonitorService.disks.slice(0, 3)

            RowLayout {
                id: disk
                required property var modelData

                Layout.fillWidth: true
                spacing: Config.padding

                Text {
                    Layout.preferredWidth: 80
                    text: disk.modelData.mount
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    font.bold: true
                    color: Config.textColor
                    elide: Text.ElideRight
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 6
                    radius: 3
                    color: Config.surface2Color

                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, disk.modelData.usage / 100))
                        height: parent.height
                        radius: parent.radius
                        color: SystemMonitorService.usageColor(disk.modelData.usage)
                    }
                }

                Text {
                    Layout.preferredWidth: 150
                    horizontalAlignment: Text.AlignRight
                    text: SystemMonitorService.formatBytes(disk.modelData.used) + " / " + SystemMonitorService.formatBytes(disk.modelData.total) + " · " + Math.round(disk.modelData.usage) + "%"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall - 1
                    color: Config.subtextColor
                }
            }
        }
    }

    component Stat: ColumnLayout {
        id: stat

        property string label: ""
        property string value: ""
        property string detail: ""
        property real fraction: 0

        Layout.fillWidth: true
        spacing: 4

        Text {
            Layout.fillWidth: true
            text: stat.label
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            font.bold: true
            color: Config.subtextColor
        }

        Text {
            Layout.fillWidth: true
            text: stat.value
            font.family: Config.font
            font.pixelSize: Config.fontSizeLarge
            font.bold: true
            color: Config.textColor
            elide: Text.ElideRight
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 4
            radius: 2
            color: Config.surface2Color

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, stat.fraction))
                height: parent.height
                radius: parent.radius
                color: Config.accentColor
            }
        }

        Text {
            Layout.fillWidth: true
            text: stat.detail
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall - 1
            color: Config.subtextColor
            elide: Text.ElideRight
        }
    }
}
