pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Installed kernels and systemd-boot entries, read-only except for Set default.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/kernel-status.sh").toString().replace("file://", "")

    property string running: ""
    property string secureBoot: ""
    property var packages: []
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

    function setDefault(entry): void {
        if ((entry?.id ?? "") === "" || actionProc.running)
            return;
        actionProc.command = ["sudo", "-n", "bootctl", "set-default", entry.id];
        actionProc.running = true;
    }

    function _parse(text: string): void {
        let data = {};
        try {
            data = JSON.parse(text);
        } catch (e) {
            lastError = I18n.tr("Kernel status unavailable");
            return;
        }
        running = data.running ?? "";
        secureBoot = data.secure ?? "";
        packages = String(data.packages ?? "").split("\n").filter(l => l !== "").map(line => {
            const [name, version] = line.split("=");
            return { name: name, version: version ?? "" };
        });
        const list = [];
        for (const block of String(data.boot ?? "").split("\n\n")) {
            const title = (block.match(/^\s*title:\s*(.*)$/m) ?? [])[1] ?? "";
            const id = (block.match(/^\s*id:\s*(.*)$/m) ?? [])[1] ?? "";
            const uname = (block.match(/^\s*uname:\s*(.*)$/m) ?? [])[1] ?? "";
            if (id === "")
                continue;
            list.push({
                title: title,
                id: id,
                uname: uname,
                default: /\(default\)/.test(title),
                selected: /\(selected\)/.test(title)
            });
        }
        entries = list;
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
                root.lastError = err.text.trim() || I18n.tr("Kernel status unavailable");
                return;
            }
            root._parse(out.text);
        }
    }

    Process {
        id: actionProc
        stderr: StdioCollector {
            id: actionErr
        }
        onExited: code => {
            if (code !== 0) {
                root.lastError = actionErr.text.trim() || I18n.tr("Could not change the default entry");
                return;
            }
            root.refresh();
        }
    }

    IpcHandler {
        target: "kernel"

        function refresh(): void {
            root.refresh();
        }
    }
}
