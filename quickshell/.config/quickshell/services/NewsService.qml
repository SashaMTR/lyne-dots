pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Arch/CachyOS news for Maintenance. Read-only: links open in the browser.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/news.py").toString().replace("file://", "")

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

    function open(item): void {
        if ((item?.link ?? "") !== "")
            Quickshell.execDetached(["xdg-open", item.link]);
    }

    function isCritical(item): bool {
        return /manual|intervention|required|security|attack|CVE|breaks|incompatible|php|ca-cert/i.test(item?.title ?? "");
    }

    Process {
        id: proc
        command: ["python3", root.script]
        stdout: StdioCollector {
            id: out
        }
        stderr: StdioCollector {
            id: err
        }
        onExited: code => {
            root.loading = false;
            if (code !== 0) {
                root.lastError = err.text.trim() || I18n.tr("News unavailable");
                return;
            }
            try {
                root.items = JSON.parse(out.text);
            } catch (e) {
                root.lastError = I18n.tr("Bad news feed");
            }
        }
    }

    IpcHandler {
        target: "news"

        function refresh(): void {
            root.refresh();
        }

        function list(): string {
            return JSON.stringify(root.items);
        }
    }
}
