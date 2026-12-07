pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Four soft edges that flash for volume/brightness and notifications.
Scope {
    id: root

    Connections {
        target: OsdService
        function onShownChanged(): void {
            if (OsdService.shown && Config.edgeGlow)
                EdgeGlowService.pulse(Config.accentColor);
        }
    }

    Connections {
        target: NotificationService
        function onCountChanged(): void {
            if (NotificationService.count > 0 && Config.edgeGlow)
                EdgeGlowService.pulse(Config.warningColor);
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: EdgeGlowService.active
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "qs_edge_glow"
            mask: Region {}

            Rectangle {
                anchors.top: parent.top
                width: parent.width
                height: 4
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.5; color: EdgeGlowService.color }
                    GradientStop { position: 1; color: "transparent" }
                }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 4
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.5; color: EdgeGlowService.color }
                    GradientStop { position: 1; color: "transparent" }
                }
            }

            Rectangle {
                anchors.left: parent.left
                height: parent.height
                width: 4
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.5; color: EdgeGlowService.color }
                    GradientStop { position: 1; color: "transparent" }
                }
            }

            Rectangle {
                anchors.right: parent.right
                height: parent.height
                width: 4
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.5; color: EdgeGlowService.color }
                    GradientStop { position: 1; color: "transparent" }
                }
            }
        }
    }
}
