pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../lock/"

// Idle clock screensaver: blurred wallpaper, big time, date, weather and
// battery. It takes no input; any activity is caught by the IdleMonitor.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: ScreensaverService.visible
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "#08080c"
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "qs_screensaver"

            onVisibleChanged: {
                if (visible)
                    keyCatcher.forceActiveFocus();
            }

            Item {
                id: keyCatcher

                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    ScreensaverService.hide();
                    event.accepted = true;
                }
            }

            LockBackground {
                anchors.fill: parent
                revealed: true
                blurred: true
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.42)
            }

            Column {
                anchors.centerIn: parent
                spacing: Config.spacing * 2

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: TimeService.format("HH:mm")
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconLarge * 4
                    font.bold: true
                    color: "#f5f5f7"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: TimeService.format(I18n.trc("date format", "dddd dd MMMM"))
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeLarge
                    color: Qt.rgba(1, 1, 1, 0.62)
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Config.spacing * 2
                    topPadding: Config.spacing * 2

                    Text {
                        text: WeatherService.current ? WeatherService.icon(WeatherService.current.code, WeatherService.current.isDay) + "  " + WeatherService.current.temp + "° · " + WeatherService.description(WeatherService.current.code) : ""
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeNormal
                        color: Qt.rgba(1, 1, 1, 0.72)
                    }

                    Text {
                        visible: BatteryService.hasBattery
                        text: "󰁹  " + BatteryService.percentage + "%" + (BatteryService.isCharging ? " · " + I18n.tr("Charging") : "")
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeNormal
                        color: Qt.rgba(1, 1, 1, 0.72)
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: I18n.tr("Move the mouse or press a key to wake")
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Qt.rgba(1, 1, 1, 0.38)
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: ScreensaverService.hide()
                onWheel: ScreensaverService.hide()
            }
        }
    }
}
