pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Full-screen window overview (titles/icons, keyboard and mouse selection).
Singleton {
    id: root

    property bool visible: false
    property string _pendingSelector: ""

    function toggle(): void {
        if (!visible)
            WindowSwitcherService.close();
        visible = !visible;
    }

    function close(): void {
        visible = false;
    }

    // Focus after the overlay has left the screen: a dispatch while the
    // layer still holds the keyboard focus is undone when it closes
    function focus(selector: string): void {
        root._pendingSelector = selector;
        root.close();
        focusTimer.restart();
    }

    function _selector(address): string {
        return "address:0x" + String(address ?? "").replace(/^0x/, "");
    }

    Timer {
        id: focusTimer
        interval: 120
        onTriggered: {
            if (root._pendingSelector !== "")
                Hyprland.dispatch('hl.dsp.focus({ window = "' + root._pendingSelector + '" })');
            root._pendingSelector = "";
        }
    }

    IpcHandler {
        target: "windowoverview"

        function toggle(): void {
            root.toggle();
        }

        function close(): void {
            root.close();
        }

        function activate(index: int): void {
            const windows = Hyprland.toplevels.values.filter(t => t.address);
            if (index >= 0 && index < windows.length)
                root.focus(root._selector(windows[index].address));
        }
    }
}
