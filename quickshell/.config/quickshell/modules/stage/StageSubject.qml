pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// The transparent cut-out of the wallpaper's character. It is above the
// desktop widgets and below windows, and drifts slowly for the parallax.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: StageService.active && !DesktopWidgetsService.edit && !AmbientService.visible
            color: "transparent"
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "qs_stage_subject"

            Item {
                id: drift

                width: parent.width
                height: parent.height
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
        }
    }
}
