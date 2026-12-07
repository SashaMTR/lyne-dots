pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Top processes for the dashboard system tab. Read-only except for a
// terminate action on a row.
Singleton {
    id: root

    property var processes: []
    property bool loading: false
    property string lastError: ""

    function refresh(): void {
        if (listProc.running)
            return;
        loading = true;
        lastError = "";
        listProc.running = true;
    }

    function terminate(process): void {
        if (!process || process.pid <= 1)
            return;
        Quickshell.execDetached(["bash", "-c", "kill -TERM " + Number(process.pid) + " 2>/dev/null || sudo -n kill -TERM " + Number(process.pid) + " 2>/dev/null || true"]);
    }

    function _parse(text: string): var {
        const out = [];
        for (const line of text.trim().split("\n")) {
            const match = line.match(/^\s*(\d+)\s+([0-9.]+)\s+([0-9.]+)\s+(\S+)\s+(.*)$/);
            if (!match)
                continue;
            const name = match[4];
            if (name.startsWith("[") || name === "ps")
                continue;
            out.push({
                pid: Number(match[1]),
                cpu: Number(match[2]),
                memory: Number(match[3]),
                name: name,
                command: match[5]
            });
        }
        return out;
    }

    Process {
        id: listProc
        command: ["bash", "-c", "ps -eo pid=,pcpu=,pmem=,comm=,args= --sort=-pcpu | head -n 18"]
        stdout: StdioCollector {
            id: out
        }
        stderr: StdioCollector {
            id: err
        }
        onExited: code => {
            root.loading = false;
            if (code !== 0) {
                root.lastError = err.text.trim() || I18n.tr("Process list unavailable");
                return;
            }
            root.processes = root._parse(out.text).slice(0, 8);
        }
    }
}
