pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Small focus history card in Dashboard › Overview.
Card {
    id: root

    Layout.fillWidth: true

    CardHeader {
        icon: "󰔛"
        title: I18n.tr("Focus")
        subtitle: FocusService.todaySessions + " " + I18n.tr("sessions today")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                text: I18n.tr("Today")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }
            Text {
                text: FocusService.todayMinutes + " min"
                font.family: Config.font
                font.pixelSize: Config.fontSizeLarge
                font.bold: true
                color: Config.textColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                text: I18n.tr("7 days")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }
            Text {
                text: FocusService.weekMinutes + " min"
                font.family: Config.font
                font.pixelSize: Config.fontSizeLarge
                font.bold: true
                color: Config.textColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                text: I18n.tr("Streak")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }
            Text {
                text: FocusService.streak + " d"
                font.family: Config.font
                font.pixelSize: Config.fontSizeLarge
                font.bold: true
                color: Config.textColor
            }
        }
    }
}
