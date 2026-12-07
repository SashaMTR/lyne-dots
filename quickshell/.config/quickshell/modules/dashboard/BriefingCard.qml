pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Compact daily briefing in Dashboard › Overview.
Card {
    id: root

    Layout.fillWidth: true

    readonly property var reminder: ReminderService.upcoming[0] ?? null
    readonly property var weather: WeatherService.current

    CardHeader {
        icon: "󰃭"
        title: I18n.tr("Today")
        subtitle: root.weather ? root.weather.temp + "° · " + WeatherService.description(root.weather.code) : ""
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Text {
            text: "󰄱"
            font.family: Config.font
            font.pixelSize: Config.fontSizeIconSmall
            color: Config.accentColor
        }

        Text {
            Layout.fillWidth: true
            text: TasksService.open.length > 0 ? I18n.trn("%n task open", "%n tasks open", TasksService.open.length) : I18n.tr("No task")
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.textColor
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Text {
            text: "󰃰"
            font.family: Config.font
            font.pixelSize: Config.fontSizeIconSmall
            color: Config.warningColor
        }

        Text {
            Layout.fillWidth: true
            text: root.reminder ? I18n.tr("%1 · %2", root.reminder.title, ReminderService.formatAt(root.reminder.at)) : I18n.tr("No reminder")
            elide: Text.ElideRight
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.textColor
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Text {
            text: "󰚰"
            font.family: Config.font
            font.pixelSize: Config.fontSizeIconSmall
            color: MaintenanceService.totalUpdates > 0 ? Config.warningColor : Config.successColor
        }

        Text {
            Layout.fillWidth: true
            text: MaintenanceService.totalUpdates > 0 ? I18n.trn("%n update available", "%n updates available", MaintenanceService.totalUpdates) : I18n.tr("Up to date")
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.textColor
        }

        Text {
            text: MaintenanceService.backupPath !== "" ? MaintenanceService.ageText(MaintenanceService.data.backupAge ?? 0) : "—"
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Text {
            text: "󰔛"
            font.family: Config.font
            font.pixelSize: Config.fontSizeIconSmall
            color: Config.accentColor
        }

        Text {
            Layout.fillWidth: true
            text: I18n.tr("Focus: %1 min today · %2 min / 7d · %3 d streak", FocusService.todayMinutes, FocusService.weekMinutes, FocusService.streak)
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.textColor
        }
    }
}
