pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Compact Alt+Tab switcher: hold Alt, tap Tab to cycle, release Alt to focus
// the selected window. Also usable from IPC and the arrow keys.
Singleton {
    id: root

    property bool visible: false
    property string _pendingSelector: ""

    signal cycleRequested(int delta)
    signal activateRequested

    function open(): void {
        if (visible) {
            root.cycle(1);
            return;
        }
        WindowOverviewService.close();
        visible = true;
    }

    function close(): void {
        visible = false;
    }

    function cycle(delta: int): void {
        if (visible)
            root.cycleRequested(delta);
    }

    function activate(): void {
        if (visible)
            root.activateRequested();
    }

    // Focus after the overlay has left the screen: dispatching while the
    // layer still holds the keyboard focus gets undone when it closes
    function focus(selector: string): void {
        root._pendingSelector = selector;
        root.close();
        focusTimer.restart();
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

    // Pressed: open on the first tap, cycle on the next ones
    function toggleOrCycle(): void {
        if (visible)
            root.cycle(1);
        else
            root.open();
    }

    IpcHandler {
        target: "windowswitcher"

        function toggle(): void {
            root.toggleOrCycle();
        }

        function close(): void {
            root.close();
        }

        function next(): void {
            root.cycle(1);
        }

        function previous(): void {
            root.cycle(-1);
        }

        function activate(): void {
            root.activate();
        }
    }
}
