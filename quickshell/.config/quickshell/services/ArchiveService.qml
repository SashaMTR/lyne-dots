pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Compress a folder / extract an archive. The launcher opens zenity; IPC
// accepts explicit paths for tests and scripts.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/archive.sh").toString().replace("file://", "")

    function compressFolder(): void {
        Quickshell.execDetached(["bash", script, "compress"]);
    }

    function extractArchive(): void {
        Quickshell.execDetached(["bash", script, "extract"]);
    }

    function compressPath(path: string): void {
        run("compress", path);
    }

    function extractPath(path: string): void {
        run("extract", path);
    }

    function run(action: string, path: string): void {
        proc.command = ["bash", script, action, path];
        proc.running = true;
    }

    Process {
        id: proc
        stdout: StdioCollector {
            id: out
        }
        onExited: code => {
            const path = out.text.trim();
            if (code === 0 && path !== "")
                Quickshell.execDetached(["notify-send", "-a", "Archives", "-i", "package-x-generic", I18n.tr("Archive ready"), path]);
        }
    }

    IpcHandler {
        target: "archive"

        function compress(path: string): void {
            root.compressPath(path);
        }

        function extract(path: string): void {
            root.extractPath(path);
        }
    }
}
