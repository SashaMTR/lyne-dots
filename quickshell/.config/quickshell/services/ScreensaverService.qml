pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Clock screensaver shown after a shorter idle timeout than the lock. Any
// input wakes it; IdleService hides it before locking.
Singleton {
    id: root

    property bool visible: false

    function show(): void {
        if (!root.visible)
            root.visible = true;
    }

    function hide(): void {
        if (root.visible)
            root.visible = false;
    }

    function toggle(): void {
        root.visible = !root.visible;
    }

    IpcHandler {
        target: "screensaver"

        function open(): void {
            root.show();
        }

        function close(): void {
            root.hide();
        }

        function toggle(): void {
            root.toggle();
        }
    }
}
