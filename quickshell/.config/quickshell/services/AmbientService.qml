pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Full-screen now-playing view: blurred cover, spectrum ring, lyrics and
// controls. Toggled from the ambient_mode shortcut or IPC.
Singleton {
    id: root

    property bool visible: false

    function toggle(): void {
        if (!visible)
            ScreensaverService.hide();
        visible = !visible;
    }

    function close(): void {
        visible = false;
    }

    IpcHandler {
        target: "ambient"

        function toggle(): void {
            root.toggle();
        }

        function close(): void {
            root.close();
        }
    }
}
