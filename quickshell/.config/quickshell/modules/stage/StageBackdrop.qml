pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// The wallpaper with its subject filled in. It sits above awww and below the
// desktop widgets, so the widgets can be behind the cut-out.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: StageService.active
            color: "transparent"
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "qs_stage_backdrop"

            Image {
                anchors.fill: parent
                source: StageService.backgroundPath ? "file://" + StageService.backgroundPath : ""
                sourceSize: Qt.size(width, height)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                smooth: true
                // The backdrop moves a little against the subject in depth mode
                scale: StageService.spatial ? 1 + StageService.depth / 100 * 0.04 : 1
                transformOrigin: Item.Center
                x: StageService.spatial && StageService.parallax ? -Math.sin(StageService.phase) * StageService.amplitude * StageService.depth / 100 * 0.35 : 0
                y: StageService.spatial && StageService.parallax ? -Math.cos(StageService.phase * 0.73) * StageService.amplitude * StageService.depth / 100 * 0.2 : 0
            }
        }
    }
}
