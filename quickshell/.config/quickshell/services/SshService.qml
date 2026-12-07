pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// SSH port, keys, authentication policy and recent failures.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/ssh-status.sh").toString().replace("file://", "")

    property string port: ""
    property int failed: 0
    property int keys: 0
    property string passwordAuth: ""
    property string rootLogin: ""
    property var recent: []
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
                root.lastError = err.text.trim() || I18n.tr("SSH status unavailable");
                return;
            }
            try {
                const data = JSON.parse(out.text);
                root.port = data.port ?? "";
                root.failed = Number(data.failed ?? 0);
                root.keys = Number(data.keys ?? 0);
                root.passwordAuth = data.passwordAuth ?? "";
                root.rootLogin = data.rootLogin ?? "";
                root.recent = data.recent ?? [];
            } catch (e) {
                root.lastError = I18n.tr("Bad SSH status");
            }
        }
    }

    IpcHandler {
        target: "ssh"

        function refresh(): void {
            root.refresh();
        }

        function status(): string {
            return JSON.stringify({
                port: root.port,
                failed: root.failed,
                keys: root.keys,
                passwordAuth: root.passwordAuth,
                rootLogin: root.rootLogin
            });
        }
    }
}
