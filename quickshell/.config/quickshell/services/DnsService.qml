pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Unbound query/cache stats and the DNS blocklist status.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/dns-status.sh").toString().replace("file://", "")

    property int queries: 0
    property int hits: 0
    property int miss: 0
    property int blockCount: 0
    property int blockAge: 0
    property string last: ""
    property bool loading: false
    property string lastError: ""

    readonly property int hitRate: queries > 0 ? Math.round(hits / queries * 100) : 0

    function refresh(): void {
        if (proc.running)
            return;
        loading = true;
        lastError = "";
        proc.running = true;
    }

    function ageText(seconds: real): string {
        if (seconds <= 0)
            return I18n.tr("never");
        const days = Math.floor(seconds / 86400);
        const hours = Math.floor((seconds % 86400) / 3600);
        if (days > 0)
            return days + "d " + hours + "h";
        return hours + "h";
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
                root.lastError = err.text.trim() || I18n.tr("DNS status unavailable");
                return;
            }
            try {
                const data = JSON.parse(out.text);
                root.queries = Number(data.queries ?? 0);
                root.hits = Number(data.hits ?? 0);
                root.miss = Number(data.miss ?? 0);
                root.blockCount = Number(data.blockCount ?? 0);
                root.blockAge = Number(data.blockAge ?? 0);
                root.last = data.last ?? "";
            } catch (e) {
                root.lastError = I18n.tr("Bad DNS status");
            }
        }
    }

    IpcHandler {
        target: "dns"

        function refresh(): void {
            root.refresh();
        }

        function status(): string {
            return JSON.stringify({
                queries: root.queries,
                hits: root.hits,
                miss: root.miss,
                rate: root.hitRate,
                blockCount: root.blockCount,
                blockAge: root.blockAge
            });
        }
    }
}
