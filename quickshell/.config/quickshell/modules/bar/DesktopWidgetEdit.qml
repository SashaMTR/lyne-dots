pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../../components/"

// Top-layer editing pass for the desktop widgets. The normal click-through
// layer hides while this is open, so the cards can be dragged.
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
            id: edit

            required property var modelData

            screen: modelData
            visible: DesktopWidgetsService.edit
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: Qt.rgba(0, 0, 0, 0.42)
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            WlrLayershell.namespace: "qs_desktop_widget_edit"

            readonly property int railSpace: Config.barVertical && Config.barVerticalSide === "left" ? Config.barHeight + Config.barMargin * 2 : 0
            readonly property real originX: railSpace + Config.spacing * 2
            readonly property real originY: (Config.barVertical ? 0 : Config.barReservedHeight) + Config.spacing * 2
            readonly property real availW: Math.max(1, width - originX - Config.spacing * 2)
            readonly property real availH: Math.max(1, height - originY - Config.spacing * 2)

            onVisibleChanged: {
                if (visible)
                    keyCatcher.forceActiveFocus();
            }

            Item {
                id: keyCatcher

                anchors.fill: parent
                focus: true

                Keys.onEscapePressed: DesktopWidgetsService.edit = false
            }

            Repeater {
                model: root.widgets

                Item {
                    id: slot

                    required property var modelData

                    visible: modelData.on
                    width: card.implicitWidth
                    height: card.implicitHeight
                    z: drag.active ? 100 : 0

                    Binding {
                        target: slot
                        property: "x"
                        value: edit.originX + DesktopWidgetsService.positionFor(slot.modelData.key).x * edit.availW
                        when: !drag.active
                    }

                    Binding {
                        target: slot
                        property: "y"
                        value: edit.originY + DesktopWidgetsService.positionFor(slot.modelData.key).y * edit.availH
                        when: !drag.active
                    }

                    DesktopWidgetCard {
                        id: card
                        anchors.fill: parent
                        widgetKey: slot.modelData.key
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Config.radiusLarge
                        color: Qt.alpha(Config.accentColor, drag.active ? 0.14 : 0.08)
                        border.width: 2
                        border.color: Qt.alpha(Config.accentColor, drag.active ? 0.95 : 0.7)
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: Config.padding
                        width: Config.fontSizeIconSmall * 2
                        height: width
                        radius: width / 2
                        color: Config.accentColor

                        Text {
                            anchors.centerIn: parent
                            text: "≡"
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeNormal
                            font.bold: true
                            color: Config.textReverseColor
                        }
                    }

                    HoverHandler {
                        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    }

                    DragHandler {
                        id: drag
                        target: slot
                        xAxis.enabled: true
                        yAxis.enabled: true

                        onActiveChanged: {
                            if (active)
                                return;
                            DesktopWidgetsService.move(slot.modelData.key, (slot.x - edit.originX) / edit.availW, (slot.y - edit.originY) / edit.availH);
                        }
                    }
                }
            }

            Text {
                anchors.top: parent.top
                anchors.topMargin: Config.spacing * 2
                anchors.horizontalCenter: parent.horizontalCenter
                text: I18n.tr("Drag the desktop widgets · Done when finished")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Qt.rgba(1, 1, 1, 0.75)
            }

            ActionButton {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Config.spacing * 2
                icon: "✓"
                text: I18n.tr("Done")
                baseColor: Config.accentColor
                hoverColor: Qt.lighter(Config.accentColor, 1.1)
                textColor: Config.textReverseColor
                hoverTextColor: Config.textReverseColor
                onClicked: DesktopWidgetsService.edit = false
            }
        }
    }
}
