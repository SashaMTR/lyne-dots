pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Browser remote desktop (lyne remote desktop): starts wayvnc and the token
// proxy, follows the URL they write, and stops them again. The Quick Settings
// tile and its details page drive this singleton.
Singleton {
    id: root

    readonly property string cli: Quickshell.env("HOME") + "/.local/bin/lyne"
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") ?? "/tmp"

    property bool active: false
    property bool busy: false
    property string url: ""
    property string error: ""
    property bool _startAfterStop: false

    readonly property string host: {
        if (url === "")
            return "";
        const parts = url.split("//");
        if (parts.length < 2)
            return "";
        return parts[1].split(":")[0];
    }

    function _applyStatus(link: string): void {
        if (busy)
            return;
        active = link !== "";
        url = link;
    }

    function refresh(): void {
        if (busy || statusProc.running)
            return;
        statusProc.running = true;
    }

    function start(): void {
        if (busy || active)
            return;
        restartTimer.stop();
        busy = true;
        error = "";
        startProc.running = true;
    }

    function stop(): void {
        if (busy)
            return;
        restartTimer.stop();
        busy = true;
        error = "";
        stopProc.running = true;
    }

    function toggle(): void {
        if (busy)
            return;
        if (active)
            stop();
        else
            start();
    }

    // Stops and starts again with a fresh token, invalidating the old link.
    function rotate(): void {
        if (busy)
            return;
        if (!active) {
            start();
            return;
        }
        _startAfterStop = true;
        stop();
    }

    function clearError(): void {
        error = "";
    }

    Process {
        id: statusProc
        command: ["sh", "-c", "pidfile=\"$XDG_RUNTIME_DIR/lyne-remote-desktop.pid\"; wpidfile=\"$XDG_RUNTIME_DIR/lyne-remote-wayvnc.pid\"; urlfile=\"$XDG_RUNTIME_DIR/lyne-remote-desktop.url\"; pid=$(cat \"$pidfile\" 2>/dev/null) || exit 1; wpid=$(cat \"$wpidfile\" 2>/dev/null) || exit 1; [ -n \"$pid\" ] || exit 1; [ -n \"$wpid\" ] || exit 1; kill -0 \"$pid\" 2>/dev/null || exit 1; kill -0 \"$wpid\" 2>/dev/null || exit 1; cat \"$urlfile\" 2>/dev/null"]
        stdout: StdioCollector {
            id: statusOut
            onStreamFinished: root._applyStatus(text.trim())
        }
        onExited: code => {
            if (code !== 0)
                root._applyStatus("");
        }
    }

    Process {
        id: startProc
        command: [root.cli, "remote", "desktop"]
        stdout: StdioCollector {
            id: startOut
        }
        stderr: StdioCollector {
            id: startErr
        }
        onExited: code => {
            root.busy = false;
            if (code !== 0) {
                const message = startErr.text.trim();
                root.error = message !== "" ? message : startOut.text.trim();
                root.active = false;
                root.url = "";
                return;
            }
            root.refresh();
        }
    }

    Process {
        id: stopProc
        command: [root.cli, "remote", "desktop-stop"]
        stderr: StdioCollector {
            id: stopErr
        }
        onExited: code => {
            root.busy = false;
            root.active = false;
            root.url = "";
            if (code !== 0) {
                const message = stopErr.text.trim();
                if (message !== "")
                    root.error = message;
            }
            if (root._startAfterStop) {
                root._startAfterStop = false;
                restartTimer.start();
            } else {
                root.refresh();
            }
        }
    }

    Timer {
        id: restartTimer
        interval: 900
        onTriggered: root.start()
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    IpcHandler {
        target: "remoteDesktop"

        function start(): void {
            root.start();
        }

        function stop(): void {
            root.stop();
        }

        function toggle(): void {
            root.toggle();
        }

        function rotate(): void {
            root.rotate();
        }

        function refresh(): void {
            root.refresh();
        }

        function link(): string {
            return root.url;
        }
    }

    Component.onCompleted: refresh()
}
