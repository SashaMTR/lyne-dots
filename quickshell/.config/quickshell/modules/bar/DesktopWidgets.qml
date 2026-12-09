pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../../components/"

// Freeform desktop widgets on the wallpaper: clock, weather/tasks and
// now-playing. Long-press one for the style picker; Arrange mode moves and
// resizes them.
Scope {
    id: root

    readonly property var widgets: {
        const list = [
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
            },
            {
                key: "system",
                on: Config.desktopWidgetSystem
            },
            {
                key: "agenda",
                on: Config.desktopWidgetAgenda
            },
            {
                key: "notes",
                on: Config.desktopWidgetNotes
            },
            {
                key: "toggles",
                on: Config.desktopWidgetToggles
            }
        ];
        for (const desktop of DesktopWidgetsService.appWidgets)
            list.push({
                key: DesktopWidgetsService.appKey(desktop),
                on: true
            });
        return list;
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: desktop

            required property var modelData

            screen: modelData
            visible: (Config.desktopWidgets || StageService.active) && !DesktopWidgetsService.edit && !AmbientService.visible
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
            // The widgets are the only thing on this layer: take input so a
            // long press can open the style picker. Windows and the bar are
            // above this bottom layer and keep their own input.
            mask: Region {
                width: desktop.width
                height: desktop.height
            }

            readonly property int railSpace: Config.barVertical && Config.barVerticalSide === "left" ? Config.barHeight + Config.barMargin * 2 : 0
            readonly property real originX: railSpace + Config.spacing * 2
            readonly property real originY: (Config.barVertical ? 0 : Config.barReservedHeight) + Config.spacing * 2
            readonly property real availW: Math.max(1, width - originX - Config.spacing * 2)
            readonly property real availH: Math.max(1, height - originY - Config.spacing * 2)

            // Empty desktop long-press: open Arrange, which has the Style and
            // Widgets buttons. The cards are later siblings, so they keep
            // their own long-press for the style picker.
            MouseArea {
                width: desktop.width
                height: desktop.height
                acceptedButtons: Qt.LeftButton

                onPressed: backgroundHold.restart()
                onReleased: backgroundHold.stop()
                onPressAndHold: {
                    backgroundHold.stop();
                    DesktopWidgetsService.edit = true;
                }

                Timer {
                    id: backgroundHold

                    interval: 600
                    onTriggered: {
                        DesktopWidgetsService.edit = true;
                    }
                }
            }

            // Stage's character lives in this same layer, between the
            // widgets that stay behind it and the ones marked "in front".
            Item {
                id: stageSubject

                width: desktop.width
                height: desktop.height
                z: 1
                visible: StageService.active
                property real phase: 0
                x: StageService.parallax ? Math.sin(phase) * StageService.amplitude : 0
                y: StageService.parallax ? Math.cos(phase * 0.73) * StageService.amplitude * 0.55 : 0

                NumberAnimation on phase {
                    running: StageService.active && StageService.parallax && !DesktopWidgetsService.edit
                    from: 0
                    to: Math.PI * 2
                    duration: 18000
                    loops: Animation.Infinite
                }

                Image {
                    anchors.fill: parent
                    source: StageService.subjectPath ? "file://" + StageService.subjectPath : ""
                    sourceSize: Qt.size(width, height)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    smooth: true
                }
            }

            Repeater {
                model: root.widgets

                Item {
                    id: slot

                    required property var modelData

                    visible: Config.desktopWidgets && modelData.on
                    z: StageService.active && StageService.isFront(modelData.key) ? 2 : 0
                    readonly property real widgetScale: DesktopWidgetsService.scaleFor(modelData.key)
                    width: card.implicitWidth * widgetScale
                    height: card.implicitHeight * widgetScale
                    x: Math.max(desktop.originX, Math.min(desktop.originX + DesktopWidgetsService.positionFor(modelData.key).x * desktop.availW, desktop.width - width - Config.spacing))
                    y: Math.max(desktop.originY, Math.min(desktop.originY + DesktopWidgetsService.positionFor(modelData.key).y * desktop.availH, desktop.height - height - Config.spacing))

                    DesktopWidgetCard {
                        id: card
                        width: implicitWidth
                        height: implicitHeight
                        widgetKey: slot.modelData.key
                        widgetScale: slot.widgetScale
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        property bool held: false

                        onPressed: held = false
                        onPressAndHold: {
                            held = true;
                            DesktopWidgetsService.edit = true;
                            DesktopWidgetsService.openStylePicker(desktop.screen.name, true);
                        }
                        onClicked: {
                            if (held) {
                                held = false;
                                return;
                            }
                            card.activate();
                        }
                    }
                }
            }
        }
    }
}
