pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../../components/"

// Freeform click-through desktop widgets on the wallpaper: clock, weather/
// tasks and now-playing. Positions are edited from Settings › Bar › Desktop.
Scope {
    id: root

    readonly property var widgets: [
        {
            key: "clock",
            on: Config.desktopWidgetClock
        },
        {
            key: "info",
            on: Config.desktopWidgetInfo
        },
        {
            key: "media",
            on: Config.desktopWidgetMedia && MprisService.hasPlayer
        }
    ]

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: desktop

            required property var modelData

            screen: modelData
            visible: Config.desktopWidgets && !DesktopWidgetsService.edit && !AmbientService.visible
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "qs_desktop_widgets"
            mask: Region {
                width: 0
                height: 0
            }

            readonly property int railSpace: Config.barVertical && Config.barVerticalSide === "left" ? Config.barHeight + Config.barMargin * 2 : 0
            readonly property real originX: railSpace + Config.spacing * 2
            readonly property real originY: (Config.barVertical ? 0 : Config.barReservedHeight) + Config.spacing * 2
            readonly property real availW: Math.max(1, width - originX - Config.spacing * 2)
            readonly property real availH: Math.max(1, height - originY - Config.spacing * 2)

            Repeater {
                model: root.widgets

                Item {
                    id: slot

                    required property var modelData

                    visible: modelData.on
                    width: card.implicitWidth
                    height: card.implicitHeight
                    x: Math.max(desktop.originX, Math.min(desktop.originX + DesktopWidgetsService.positionFor(modelData.key).x * desktop.availW, desktop.width - width - Config.spacing))
                    y: Math.max(desktop.originY, Math.min(desktop.originY + DesktopWidgetsService.positionFor(modelData.key).y * desktop.availH, desktop.height - height - Config.spacing))

                    DesktopWidgetCard {
                        id: card
                        widgetKey: slot.modelData.key
                    }
                }
            }
        }
    }
}
