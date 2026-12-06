pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Manual VPN keep-awake: the user service holds a low-level lid inhibitor so
// the Xray server stays reachable while the lid is closed.
Singleton {
    id: root

    property bool active: false

    Process {
        id: statusProc
        command: ["systemctl", "--user", "is-active", "vpn-keepawake.service"]
        stdout: StdioCollector {
            onStreamFinished: root.active = text.trim() === "active"
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Timer {
        id: afterToggle
        interval: 700
        onTriggered: root.refresh()
    }

    function refresh(): void {
        statusProc.running = true;
    }

    function toggle(): void {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/vpn-keepawake", active ? "off" : "on"]);
        afterToggle.start();
    }

    IpcHandler {
        target: "vpnKeepAwake"

        function toggle(): void {
            root.toggle();
        }

        function refreshState(): void {
            root.refresh();
        }
    }

    Component.onCompleted: refresh()
}
