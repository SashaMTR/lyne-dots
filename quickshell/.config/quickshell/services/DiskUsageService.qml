pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Largest first-level directories, for the Storage page.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/disk-usage.sh").toString().replace("file://", "")

    property var entries: []
    property bool loading: false
    property string lastError: ""

    function refresh(): void {
        if (proc.running)
            return;
        loading = true;
        lastError = "";
        proc.running = true;
    }

    function open(entry): void {
        if ((entry?.path ?? "") !== "")
            Quickshell.execDetached(["xdg-open", entry.path]);
    }

    function format(bytes: real): string {
        const units = ["o", "Ko", "Mo", "Go", "To"];
        let value = bytes;
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        return (value >= 10 || unit === 0 ? Math.round(value) : value.toFixed(1)) + " " + units[unit];
    }

    Process {
        id: proc
        command: ["bash", root.script]
        stdout: StdioCollector {
            id: out
        }
        stderr: StdioCollector {
            id: err
        }
        onExited: code => {
            root.loading = false;
            if (code !== 0) {
                root.lastError = err.text.trim() || I18n.tr("Disk usage unavailable");
                return;
            }
            const list = [];
            for (const line of out.text.trim().split("\n")) {
                const match = line.match(/^(\d+)\s+(.+)$/);
                if (!match)
                    continue;
                list.push({
                    bytes: Number(match[1]),
                    path: match[2]
                });
            }
            root.entries = list;
        }
    }

    IpcHandler {
        target: "diskusage"

        function refresh(): void {
            root.refresh();
        }

        function list(): string {
            return JSON.stringify(root.entries);
        }
    }
}
