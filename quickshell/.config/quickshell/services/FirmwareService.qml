pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// fwupd devices and available firmware updates.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/firmware-status.sh").toString().replace("file://", "")

    property var devices: []
    property var updates: []
    property bool loading: false
    property string lastError: ""

    function refresh(): void {
        if (proc.running)
            return;
        loading = true;
        lastError = "";
        proc.running = true;
    }

    function update(): void {
        Quickshell.execDetached(AppsService.floatingTerminalArgv(["bash", "-c", "sudo fwupdmgr update; echo; read -rsn1 -p 'Appuyez sur une touche pour fermer'"]));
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
                root.lastError = err.text.trim() || I18n.tr("Firmware status unavailable");
                return;
            }
            try {
                const data = JSON.parse(out.text);
                root.devices = data.devices?.Devices ?? [];
                root.updates = data.updates?.Devices ?? [];
            } catch (e) {
                root.lastError = I18n.tr("Bad firmware status");
            }
        }
    }

    IpcHandler {
        target: "firmware"

        function refresh(): void {
            root.refresh();
        }

        function status(): string {
            return JSON.stringify({ devices: root.devices.length, updates: root.updates.length });
        }
    }
}
