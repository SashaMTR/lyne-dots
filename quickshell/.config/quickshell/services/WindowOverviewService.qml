pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Full-screen window overview (titles/icons, keyboard and mouse selection).
Singleton {
    id: root

    property bool visible: false

    function toggle(): void {
        visible = !visible;
    }

    function close(): void {
        visible = false;
    }

    IpcHandler {
        target: "windowoverview"

        function toggle(): void {
            root.toggle();
        }

        function close(): void {
            root.close();
        }
    }
}
