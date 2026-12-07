pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

// Rounds the four physical screen corners with a click-through black mask,
// like a phone bezel. Four quarter circles are cut out of the corner squares.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: Config.screenCorners && Config.screenCornerRadius > 0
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
            WlrLayershell.namespace: "qs_screen_corners"
            mask: Region {
                width: 0
                height: 0
            }

            Canvas {
                id: corners

                property int radius: Config.screenCornerRadius

                anchors.fill: parent
                onRadiusChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                Component.onCompleted: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    const w = width;
                    const h = height;
                    const r = Math.min(radius, w / 2, h / 2);
                    ctx.clearRect(0, 0, w, h);
                    if (r <= 0)
                        return;

                    ctx.fillStyle = "#000000";
                    ctx.fillRect(0, 0, r, r);
                    ctx.fillRect(w - r, 0, r, r);
                    ctx.fillRect(0, h - r, r, r);
                    ctx.fillRect(w - r, h - r, r, r);

                    // Cut the quarter discs that stay visible
                    ctx.globalCompositeOperation = "destination-out";
                    ctx.beginPath();
                    ctx.arc(r, r, r, Math.PI, Math.PI * 1.5, false);
                    ctx.fill();
                    ctx.beginPath();
                    ctx.arc(w - r, r, r, Math.PI * 1.5, Math.PI * 2, false);
                    ctx.fill();
                    ctx.beginPath();
                    ctx.arc(w - r, h - r, r, 0, Math.PI * 0.5, false);
                    ctx.fill();
                    ctx.beginPath();
                    ctx.arc(r, h - r, r, Math.PI * 0.5, Math.PI, false);
                    ctx.fill();
                    ctx.globalCompositeOperation = "source-over";
                }
            }
        }
    }
}
