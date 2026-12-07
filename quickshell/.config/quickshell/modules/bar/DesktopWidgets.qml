pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../../components/"

// Optional click-through widgets on the wallpaper: clock, weather, tasks and
// focus. Hidden behind normal windows.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: Config.desktopWidgets && !AmbientService.visible
            anchors {
                top: true
                left: true
            }
            readonly property int railSpace: Config.barVertical && Config.barVerticalSide === "left" ? Config.barHeight + Config.barMargin * 2 : 0

            margins.top: (Config.barVertical ? 0 : Config.barReservedHeight) + Config.spacing * 2
            margins.left: railSpace + Config.spacing * 2
            implicitWidth: 310
            implicitHeight: 190
            color: "transparent"
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "qs_desktop_widgets"
            mask: Region {}

            Card {
                anchors.fill: parent

                CardHeader {
                    icon: "󰥔"
                    title: TimeService.format("hh:mm")
                    subtitle: TimeService.format(I18n.trc("date format", "dddd dd MMMM"))
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Config.spacing

                    Text {
                        text: WeatherService.current ? WeatherService.icon(WeatherService.current.code, WeatherService.current.isDay) : "󰖐"
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeIcon
                        color: Config.warningColor
                    }

                    Text {
                        Layout.fillWidth: true
                        text: WeatherService.current ? WeatherService.current.temp + "° · " + WeatherService.description(WeatherService.current.code) : I18n.tr("Weather unavailable")
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall
                        color: Config.textColor
                        elide: Text.ElideRight
                    }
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
        }
    }
}
