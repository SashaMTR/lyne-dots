pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Public IP, gateway, DNS and ping for the Network page.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/network-diagnostics.sh").toString().replace("file://", "")

    property string publicIp: ""
    property string gateway: ""
    property string dns: ""
    property string ping: ""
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
                root.lastError = err.text.trim() || I18n.tr("Network diagnostics unavailable");
                return;
            }
            try {
                const data = JSON.parse(out.text);
                root.publicIp = data.public ?? "";
                root.gateway = data.gateway ?? "";
                root.dns = (data.dns ?? "").replace(/Server:,?\s*/g, "").replace(/,?\s*$/, "");
                root.ping = data.ping ?? "";
            } catch (e) {
                root.lastError = I18n.tr("Bad diagnostics");
            }
        }
    }

    IpcHandler {
        target: "netdiag"

        function refresh(): void {
            root.refresh();
        }

        function status(): string {
            return JSON.stringify({
                public: root.publicIp,
                gateway: root.gateway,
                dns: root.dns,
                ping: root.ping
            });
        }
    }
}
