pragma ComponentBehavior: Bound
import QtQuick
import qs.config

// Small analog clock face for the desktop clock card.
Item {
    id: root

    implicitWidth: 64
    implicitHeight: 64

    function css(color, alpha): string {
        return "rgba(" + Math.round(color.r * 255) + "," + Math.round(color.g * 255) + "," + Math.round(color.b * 255) + "," + alpha + ")";
    }

    Canvas {
        id: face

        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Component.onCompleted: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            const cx = w / 2;
            const cy = h / 2;
            const r = Math.min(w, h) / 2 - 2;
            ctx.clearRect(0, 0, w, h);

            ctx.beginPath();
            ctx.arc(cx, cy, r, 0, Math.PI * 2);
            ctx.fillStyle = root.css(Config.textColor, 0.06);
            ctx.fill();

            ctx.strokeStyle = root.css(Config.textColor, 0.22);
            ctx.lineWidth = 1;
            ctx.stroke();

            for (let i = 0; i < 12; i++) {
                const a = (i / 12) * Math.PI * 2 - Math.PI / 2;
                const inner = i % 3 === 0 ? r - 6 : r - 3;
                ctx.beginPath();
                ctx.moveTo(cx + Math.cos(a) * inner, cy + Math.sin(a) * inner);
                ctx.lineTo(cx + Math.cos(a) * (r - 1), cy + Math.sin(a) * (r - 1));
                ctx.strokeStyle = root.css(Config.textColor, i % 3 === 0 ? 0.75 : 0.35);
                ctx.lineWidth = i % 3 === 0 ? 1.5 : 1;
                ctx.stroke();
            }

            const now = new Date();
            const seconds = now.getSeconds();
            const minutes = now.getMinutes() + seconds / 60;
            const hours = (now.getHours() % 12) + minutes / 60;

            function hand(angle, length, width, color) {
                const a = angle * Math.PI / 180 - Math.PI / 2;
                ctx.beginPath();
                ctx.moveTo(cx, cy);
                ctx.lineTo(cx + Math.cos(a) * length, cy + Math.sin(a) * length);
                ctx.strokeStyle = color;
                ctx.lineWidth = width;
                ctx.lineCap = "round";
                ctx.stroke();
            }

            hand(hours * 30, r * 0.5, 3, root.css(Config.textColor, 0.95));
            hand(minutes * 6, r * 0.72, 2, root.css(Config.textColor, 0.95));
            hand(seconds * 6, r * 0.8, 1, root.css(Config.accentColor, 1));

            ctx.beginPath();
            ctx.arc(cx, cy, 2.5, 0, Math.PI * 2);
            ctx.fillStyle = root.css(Config.accentColor, 1);
            ctx.fill();
        }

        Timer {
            interval: 1000
            running: root.visible
            repeat: true
            onTriggered: face.requestPaint()
        }
    }
}
