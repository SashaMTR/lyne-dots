pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.config
import qs.services

// Ryoku-style monitor frame: one rounded rail around every screen, above
// awww and below the desktop widgets and windows. It is purely decorative;
// clicks pass through.
Scope {
    id: root

    readonly property color ink: Config.frameTone === "accent" ? Config.accentColor : Config.frameTone === "surface" ? Config.surface2Color : Config.textColor

    IpcHandler {
        target: "frame"

        function enable(value: bool): void {
            StateService.set("frame.enabled", value);
        }

        function toggle(): void {
            StateService.set("frame.enabled", !Config.frameEnabled);
        }

        function state(): string {
            return JSON.stringify({
                enabled: Config.frameEnabled,
                width: Config.frameWidth,
                inset: Config.frameInset,
                radius: Config.frameRadius,
                opacity: Config.frameOpacity,
                tone: Config.frameTone
            });
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: Config.frameEnabled
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "qs_frame"

            Rectangle {
                anchors.fill: parent
                anchors.margins: Config.frameInset
                radius: Config.frameRadius
                color: "transparent"
                border.width: Config.frameWidth
                border.color: Qt.alpha(root.ink, Config.frameOpacity / 100)
            }
        }
    }
}
