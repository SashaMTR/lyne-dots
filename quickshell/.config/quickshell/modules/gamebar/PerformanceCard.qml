import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

ColumnLayout {
    id: root

    spacing: Config.spacing

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Stat {
            label: "CPU"
            value: SystemMonitorService.cpuUsage + "%"
            fraction: SystemMonitorService.cpuUsage / 100
            detail: SystemMonitorService.cpuTemp > 0 ? SystemMonitorService.cpuTemp + " °C · " + Number(SystemMonitorService.cpuFreq).toFixed(2) + " GHz" : Number(SystemMonitorService.cpuFreq).toFixed(2) + " GHz"
        }

        Stat {
            label: "GPU"
            value: SystemMonitorService.gpuSleeping ? I18n.tr("Sleep") : SystemMonitorService.gpuUsage + "%"
            fraction: SystemMonitorService.gpuSleeping ? 0 : SystemMonitorService.gpuUsage / 100
            detail: SystemMonitorService.gpuSleeping ? I18n.tr("Sleeping") : SystemMonitorService.gpuTemp > 0 ? SystemMonitorService.gpuTemp + " °C" : SystemMonitorService.gpuName
        }

        Stat {
            label: I18n.tr("Memory")
            value: Math.round(SystemMonitorService.memUsage) + "%"
            fraction: SystemMonitorService.memUsage / 100
            detail: (SystemMonitorService.memUsed / 1073741824).toFixed(1) + " / " + (SystemMonitorService.memTotal / 1073741824).toFixed(1) + " GB"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.padding

        Text {
            text: I18n.tr("Uptime %1", SystemMonitorService.uptime)
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }

        Item {
            Layout.fillWidth: true
        }

        Text {
            text: I18n.tr("Load %1", Number(SystemMonitorService.loadAvg).toFixed(2))
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }
    }

    component Stat: ColumnLayout {
        id: stat

        property string label: ""
        property string value: ""
        property real fraction: 0
        property string detail: ""

        Layout.fillWidth: true
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: stat.label
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                font.bold: true
                color: Config.subtextColor
            }

            Text {
                text: stat.value
                font.family: Config.font
                font.pixelSize: Config.fontSizeLarge
                font.bold: true
                color: Config.textColor
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 5
            radius: 2.5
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
