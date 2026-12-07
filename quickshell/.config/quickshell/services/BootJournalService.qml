pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Errors and warnings from the current boot, with the previous boot's count.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/boot-journal.sh").toString().replace("file://", "")

    property int count: 0
    property int previous: 0
    property var lines: []
    property bool loading: false
    property string lastError: ""

    function refresh(): void {
        if (proc.running)
            return;
        loading = true;
        lastError = "";
        proc.running = true;
    }

    function open(): void {
        Quickshell.execDetached(AppsService.floatingTerminalArgv(["bash", "-c", "journalctl -b -p 3 -xe; echo; read -rsn1 -p 'Appuyez sur une touche pour fermer'"]));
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
                root.lastError = err.text.trim() || I18n.tr("Boot journal unavailable");
                return;
            }
            try {
                const data = JSON.parse(out.text);
                root.count = Number(data.count ?? 0);
                root.previous = Number(data.previous ?? 0);
                root.lines = data.lines ?? [];
            } catch (e) {
                root.lastError = I18n.tr("Bad boot journal");
            }
        }
    }

    IpcHandler {
        target: "bootjournal"

        function refresh(): void {
            root.refresh();
        }
    }
}
