pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Desktop system monitor: CPU, memory, GPU (or battery/disk) and network in
// two columns. Sampled only while the card exists.
Card {
    id: root

    readonly property var rootDisk: SystemMonitorService.disks.find(d => d.mount === "/") ?? null
    readonly property bool hasGpu: SystemMonitorService.gpuType !== "unknown"

    implicitWidth: Config.fontSizeNormal * 23
    color: WidgetTheme.current.background
    border.width: WidgetTheme.current.borderWidth
    border.color: WidgetTheme.current.borderColor
    radius: WidgetTheme.current.radius

    Watcher {
        service: SystemMonitorService
        hold: "watch"
        active: root.visible
    }

    CardHeader {
        icon: "󰻠"
        title: I18n.tr("System")
        subtitle: SystemMonitorService.hostname
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Config.spacing
        rowSpacing: Config.spacing

        Stat {
            label: "CPU"
            value: SystemMonitorService.cpuUsage
            detail: SystemMonitorService.cpuTemp > 0 ? SystemMonitorService.cpuTemp + "°C" : SystemMonitorService.cpuFreq + " GHz"
        }

        Stat {
            label: I18n.tr("Memory")
            value: SystemMonitorService.memUsage
            detail: SystemMonitorService.formatGiB(SystemMonitorService.memUsed) + " GiB"
        }

        Stat {
            visible: root.hasGpu
            label: "GPU"
            value: SystemMonitorService.gpuSleeping ? 0 : SystemMonitorService.gpuUsage
            detail: SystemMonitorService.gpuSleeping ? I18n.tr("Asleep") : SystemMonitorService.gpuTemp > 0 ? SystemMonitorService.gpuTemp + "°C" : ""
        }

        Stat {
            visible: !root.hasGpu && BatteryService.hasBattery
            label: I18n.tr("Battery")
            value: BatteryService.percentage
            detail: BatteryService.timeText
        }

        Stat {
            visible: !root.hasGpu && !BatteryService.hasBattery && root.rootDisk !== null
            label: I18n.tr("Disk")
            value: root.rootDisk?.usage ?? 0
            detail: root.rootDisk ? SystemMonitorService.formatGiB(root.rootDisk.total - root.rootDisk.used) + " GiB" : ""
        }

        Stat {
            label: I18n.tr("Network")
            icon: "󰛳"
            detail: "↓ " + SystemMonitorService.formatSpeed(SystemMonitorService.netDown) + "  ↑ " + SystemMonitorService.formatSpeed(SystemMonitorService.netUp)
        }
    }

    component Stat: RowLayout {
        id: stat

        property string label: ""
        property real value: 0
        property string detail: ""
        property string icon: ""

        Layout.fillWidth: true
        spacing: Config.padding + 2

        ProgressRing {
            visible: stat.icon === ""
            implicitWidth: Config.fontSizeIconLarge * 1.3
            implicitHeight: implicitWidth
            value: stat.value
            strokeWidth: 4
            color: SystemMonitorService.usageColor(stat.value)

            Text {
                anchors.centerIn: parent
                text: Math.round(stat.value) + "%"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall - 2
                font.bold: true
                color: Config.textColor
            }
        }

        Rectangle {
            visible: stat.icon !== ""
            implicitWidth: Config.fontSizeIconLarge * 1.3
            implicitHeight: implicitWidth
            radius: width / 2
            color: Qt.alpha(Config.accentColor, 0.15)

            Text {
                anchors.centerIn: parent
                text: stat.icon
                font.family: Config.font
                font.pixelSize: Config.fontSizeIconSmall
                color: Config.accentColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: stat.label
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                font.bold: true
                color: Config.textColor
            }

            Text {
                Layout.fillWidth: true
                text: stat.detail
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall - 2
                color: Config.subtextColor
                elide: Text.ElideRight
            }
        }
    }
}
