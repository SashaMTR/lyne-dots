pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Weather, open tasks and focus time on the desktop.
Card {
    id: root

    implicitWidth: Config.fontSizeNormal * 23
    color: WidgetTheme.current.background
    border.width: WidgetTheme.current.borderWidth
    border.color: WidgetTheme.current.borderColor
    radius: WidgetTheme.current.radius

    CardHeader {
        icon: WeatherService.current ? WeatherService.icon(WeatherService.current.code, WeatherService.current.isDay) : "󰖐"
        title: WeatherService.current ? WeatherService.current.temp + "°" : I18n.tr("Weather")
        subtitle: WeatherService.current ? WeatherService.description(WeatherService.current.code) : I18n.tr("Unavailable")
        iconColor: Config.warningColor
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Text {
            text: "󰄱"
            font.family: Config.font
            font.pixelSize: Config.fontSizeIconSmall
            color: WidgetTheme.current.accent
        }

        Text {
            Layout.fillWidth: true
            text: TasksService.open.length + " " + I18n.tr("tasks") + " · " + FocusService.todayMinutes + " min"
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.textColor
        }
    }

    Text {
        Layout.fillWidth: true
        visible: ReminderService.upcoming.length > 0
        text: ReminderService.upcoming.length > 0 ? I18n.tr("Next: %1", ReminderService.upcoming[0].title) : ""
        elide: Text.ElideRight
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.subtextColor
    }
}
