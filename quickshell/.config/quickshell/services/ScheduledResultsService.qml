pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Last result of the important built-in maintenance services.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/scheduled-results.sh").toString().replace("file://", "")

    property var items: []
    property bool loading: false
    property string lastError: ""

    function refresh(): void {
        if (proc.running)
            return;
        loading = true;
        lastError = "";
        proc.running = true;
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
                root.lastError = err.text.trim() || I18n.tr("Scheduled results unavailable");
                return;
            }
            const list = [];
            for (const line of out.text.trim().split("\n")) {
                const [unit, result, last] = line.split("|");
                if (!unit)
                    continue;
                list.push({
                    unit: unit,
                    result: result || "unknown",
                    last: last || I18n.tr("not run yet")
                });
            }
            root.items = list;
        }
    }

    IpcHandler {
        target: "scheduled"

        function refresh(): void {
            root.refresh();
        }

        function list(): string {
            return JSON.stringify(root.items);
        }
    }
}
