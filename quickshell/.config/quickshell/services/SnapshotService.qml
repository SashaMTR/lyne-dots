pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Read-only snapper snapshots for Maintenance. No rollback button: the
// command is copied, so a destructive operation is never one click away.
Singleton {
    id: root

    property var snapshots: []
    property bool loading: false
    property string lastError: ""

    readonly property int count: snapshots.length

    function refresh(): void {
        if (listProc.running)
            return;
        loading = true;
        lastError = "";
        listProc.running = true;
    }

    function copyRollback(snapshot): void {
        const number = snapshot?.number ?? "";
        if (number === "")
            return;
        Quickshell.execDetached(["wl-copy", "--", "sudo snapper -c root rollback " + number]);
    }

    Component.onCompleted: refresh()

    Process {
        id: listProc
        command: ["sudo", "-n", "snapper", "-c", "root", "--csvout", "--no-headers", "list", "--columns", "number,type,pre-number,date,user,cleanup,description"]
        stdout: StdioCollector {
            id: out
        }
        stderr: StdioCollector {
            id: err
        }
        onExited: code => {
            root.loading = false;
            if (code !== 0) {
                root.lastError = err.text.trim() || I18n.tr("Snapshots unavailable");
                return;
            }
            const list = [];
            for (const line of out.text.trim().split("\n")) {
                if (line.trim() === "")
                    continue;
                const parts = line.split(",");
                const number = parts[0] ?? "";
                if (number === "")
                    continue;
                list.push({
                    number: number,
                    type: parts[1] ?? "",
                    pre: parts[2] ?? "",
                    date: parts[3] ?? "",
                    user: parts[4] ?? "",
                    cleanup: parts[5] ?? "",
                    description: parts.slice(6).join(",")
                });
            }
            root.snapshots = list.reverse();
        }
    }

    IpcHandler {
        target: "snapshots"

        function refresh(): void {
            root.refresh();
        }

        function list(): string {
            return JSON.stringify(root.snapshots);
        }
    }
}
