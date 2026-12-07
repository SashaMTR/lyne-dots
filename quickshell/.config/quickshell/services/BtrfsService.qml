pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// btrfs scrub status for the root filesystem.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/btrfs-status.sh").toString().replace("file://", "")

    property string status: ""
    property string started: ""
    property string duration: ""
    property string total: ""
    property string rate: ""
    property string errors: ""
    property string last: ""
    property bool loading: false
    property string lastError: ""

    function refresh(): void {
        if (proc.running)
            return;
        loading = true;
        lastError = "";
        proc.running = true;
    }

    function start(): void {
        Quickshell.execDetached(AppsService.floatingTerminalArgv(["bash", "-c", "sudo btrfs scrub start -B /; echo; read -rsn1 -p 'Appuyez sur une touche pour fermer'"]));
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
                root.lastError = err.text.trim() || I18n.tr("btrfs status unavailable");
                return;
            }
            try {
                const data = JSON.parse(out.text);
                const text = String(data.scrub ?? "");
                const get = (label) => {
                    const match = text.match(new RegExp("^\\s*" + label + ":\\s*(.*)$", "m"));
                    return match ? match[1] : "";
                };
                root.status = get("Status");
                root.started = get("Scrub started");
                root.duration = get("Duration");
                root.total = get("Total to scrub");
                root.rate = get("Rate");
                root.errors = get("Error summary");
                root.last = data.last ?? "";
            } catch (e) {
                root.lastError = I18n.tr("Bad btrfs status");
            }
        }
    }

    IpcHandler {
        target: "btrfs"

        function refresh(): void {
            root.refresh();
        }

        function status(): string {
            return JSON.stringify({
                status: root.status,
                started: root.started,
                duration: root.duration,
                total: root.total,
                rate: root.rate,
                errors: root.errors,
                last: root.last
            });
        }
    }
}
