pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Short colored pulse on the screen edges (Nothing OS style).
Singleton {
    id: root

    property bool active: false
    property color color: "#7aa2f7"

    function pulse(nextColor: color): void {
        color = nextColor;
        active = true;
        timer.restart();
    }

    Timer {
        id: timer
        interval: 1600
        onTriggered: root.active = false
    }

    IpcHandler {
        target: "edgeglow"

        function pulse(): void {
            root.pulse("#7aa2f7");
        }
    }
}
