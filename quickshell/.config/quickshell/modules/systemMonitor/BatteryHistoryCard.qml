pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

Card {
    id: root

    Layout.fillWidth: true
    visible: BatteryService.hasBattery

    CardHeader {
        icon: BatteryService.getBatteryIcon()
        title: I18n.tr("Battery history")
        subtitle: I18n.tr("24 hours")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Sparkline {
            Layout.fillWidth: true
            Layout.preferredHeight: Config.fontSizeIconLarge * 1.6
            values: BatteryHistoryService.values
            capacity: 1440
            maxValue: 100
            gridLines: 3
            color: BatteryService.percentage <= 15 ? Config.errorColor : Config.accentColor
        }

        ColumnLayout {
            spacing: 0
            Text {
                text: BatteryService.percentage + "%"
                font.family: Config.font
                font.pixelSize: Config.fontSizeLarge
                font.bold: true
                color: Config.textColor
            }
            Text {
                text: BatteryHistoryService.minimum + "–" + BatteryHistoryService.maximum + "%"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }
        }
    }
}
