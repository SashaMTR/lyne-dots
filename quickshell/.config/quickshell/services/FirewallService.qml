pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// ufw rules and listening TCP/UDP ports for the Network page.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/firewall-status.sh").toString().replace("file://", "")

    property bool active: false
    property var rules: []
    property var ports: []
    property bool loading: false
    property string lastError: ""

    function refresh(): void {
        if (proc.running)
            return;
        loading = true;
        lastError = "";
        proc.running = true;
    }

    function _parse(text: string): void {
        let raw = {};
        try {
            raw = JSON.parse(text);
        } catch (e) {
            lastError = I18n.tr("Firewall status unavailable");
            return;
        }
        const ufw = String(raw.ufw ?? "");
        active = /Status:\s*active/i.test(ufw);
        const nextRules = [];
        for (const line of ufw.split("\n")) {
            const match = line.match(/^\[\s*\d+\]\s+(\S+)\s+(\S+(?:\s+\S+)?)\s+(\S+)(?:\s+#\s*(.*))?$/);
            if (!match)
                continue;
            nextRules.push({
                to: match[1],
                action: match[2].trim(),
                from: match[3],
                comment: match[4] ?? ""
            });
        }
        const nextPorts = [];
        for (const line of String(raw.ports ?? "").split("\n")) {
            const match = line.match(/^(tcp|udp)\s+\S+\s+\d+\s+\d+\s+(\S+)\s+\S+\s*(.*)$/);
            if (!match)
                continue;
            const address = match[2];
            const port = address.slice(address.lastIndexOf(":") + 1);
            const process = (match[3].match(/users:\(\("([^"]+)/) ?? [])[1] ?? "";
            if (port === "" || port === "*")
                continue;
            nextPorts.push({
                proto: match[1].toUpperCase(),
                port: port,
                address: address,
                process: process
            });
        }
        nextPorts.sort((a, b) => Number(a.port) - Number(b.port));
        rules = nextRules;
        ports = nextPorts;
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
                root.lastError = err.text.trim() || I18n.tr("Firewall status unavailable");
                return;
            }
            root._parse(out.text);
        }
    }

    IpcHandler {
        target: "firewall"

        function refresh(): void {
            root.refresh();
        }

        function status(): string {
            return JSON.stringify({ active: root.active, rules: root.rules, ports: root.ports });
        }
    }
}
