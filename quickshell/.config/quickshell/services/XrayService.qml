pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Xray VLESS server: state, uptime, memory and established connections on
// its inbound ports. Read-only except for Restart and the journal.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/xray-status.sh").toString().replace("file://", "")

    property bool running: false
    property string state: "unknown"
    property string version: ""
    property int uptimeSeconds: 0
    property int memoryBytes: 0
    property int connections: 0
    property bool loading: false
    property string lastError: ""

    readonly property string uptimeText: {
        if (uptimeSeconds <= 0)
            return "—";
        const days = Math.floor(uptimeSeconds / 86400);
        const hours = Math.floor((uptimeSeconds % 86400) / 3600);
        const minutes = Math.floor((uptimeSeconds % 3600) / 60);
        if (days > 0)
            return days + "d " + hours + "h";
        if (hours > 0)
            return hours + "h " + minutes + "m";
        return minutes + "m";
    }

    readonly property string memoryText: {
        if (memoryBytes <= 0)
            return "—";
        return (memoryBytes / 1048576).toFixed(1) + " Mo";
    }

    function refresh(): void {
        if (statusProc.running)
            return;
        loading = true;
        lastError = "";
        statusProc.running = true;
    }

    function restart(): void {
        if (restartProc.running)
            return;
        lastError = "";
        restartProc.running = true;
    }

    function logs(): void {
        Quickshell.execDetached(AppsService.floatingTerminalArgv(["bash", "-c", "journalctl -u xray -n 150; echo; read -rsn1 -p 'Appuyez sur une touche pour fermer'"]));
    }

    function _parse(text: string): var {
        const values = {};
        for (const line of text.trim().split("\n")) {
            const i = line.indexOf("=");
            if (i > 0)
                values[line.slice(0, i)] = line.slice(i + 1).trim();
        }
        return values;
    }

    Process {
        id: statusProc
        command: ["bash", root.script]
        stdout: StdioCollector {
            id: statusOut
        }
        stderr: StdioCollector {
            id: statusErr
        }
        onExited: code => {
            root.loading = false;
            if (code !== 0) {
                root.lastError = statusErr.text.trim() || I18n.tr("Xray status unavailable");
                return;
            }
            const v = root._parse(statusOut.text);
            root.state = v.state ?? "unknown";
            root.running = v.state === "active" && (v.pid ?? "") !== "";
            root.uptimeSeconds = Number(v.etimes ?? 0);
            root.memoryBytes = Number(v.rss ?? 0) * 1024;
            root.connections = Number(v.connections ?? 0);
            root.version = v.version ?? "";
        }
    }

    Process {
        id: restartProc
        stderr: StdioCollector {
            id: restartErr
        }
        onExited: code => {
            if (code !== 0) {
                root.lastError = restartErr.text.trim() || I18n.tr("Xray restart failed");
                Quickshell.execDetached(["notify-send", "-a", "Xray", "-i", "dialog-error", I18n.tr("Xray"), root.lastError]);
                return;
            }
            Quickshell.execDetached(["notify-send", "-a", "Xray", "-i", "network-server", I18n.tr("Xray restarted")]);
            root.refresh();
        }
    }

    IpcHandler {
        target: "xray"

        function refresh(): void {
            root.refresh();
        }

        function restart(): void {
            root.restart();
        }

        function status(): string {
            return JSON.stringify({
                state: root.state,
                running: root.running,
                uptime: root.uptimeSeconds,
                memory: root.memoryBytes,
                connections: root.connections,
                version: root.version
            });
        }
    }
}
