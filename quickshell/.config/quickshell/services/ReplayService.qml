pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// ShadowPlay-style instant replay: gpu-screen-recorder keeps the last 30
// seconds in RAM; saveClip() writes only that moment to a file. The buffer is
// started at login and stopped while a normal recording runs.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/replay.sh").toString().replace("file://", "")
    readonly property string folder: StateService.get("recorder.folder", "") !== "" ? StateService.get("recorder.folder", "") : Quickshell.env("HOME") + "/Vidéos/Enregistrements"
    readonly property int seconds: StateService.get("replay.seconds", 30)

    property bool active: false
    property bool starting: false
    property bool busy: false
    property string lastPath: ""
    property string lastError: ""
    // Set while a normal recording intentionally stops the buffer
    property bool suppressNextStop: false

    function startBuffer(): void {
        if (starting)
            return;
        starting = true;
        lastError = "";
        startProc.running = true;
    }

    function stopBuffer(): void {
        if (!active && !starting) {
            StateService.set("replay.enabled", false);
            return;
        }
        StateService.set("replay.enabled", false);
        starting = false;
        stopProc.running = true;
    }

    function toggleBuffer(): void {
        if (active || starting)
            stopBuffer();
        else {
            StateService.set("replay.enabled", true);
            startBuffer();
        }
    }

    function saveClip(): void {
        if (!active) {
            // Starting the buffer now cannot recover the previous seconds
            StateService.set("replay.enabled", true);
            startBuffer();
            _notify(I18n.tr("Instant replay"), I18n.tr("The 30-second buffer is starting. Press again in a moment."));
            return;
        }
        if (busy)
            return;
        busy = true;
        lastError = "";
        saveProc.running = true;
    }

    function refresh(): void {
        if (!statusProc.running)
            statusProc.running = true;
    }

    function _parse(text: string): var {
        const values = {};
        for (const line of text.trim().split("\n")) {
            const i = line.indexOf("=");
            if (i > 0)
                values[line.slice(0, i)] = line.slice(i + 1).trim();
        }
        return values;
    }

    function _notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Instant replay", "-i", "media-record", title, body]);
    }

    Component.onCompleted: {
        refresh();
        if (StateService.get("replay.enabled", true))
            autoStart.start();
    }

    // Let the session settle before capturing the screen
    Timer {
        id: autoStart
        interval: 15000
        onTriggered: {
            if (StateService.get("replay.enabled", true))
                root.startBuffer();
        }
    }

    Timer {
        interval: 5000
        running: root.active
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: startProc
        command: ["bash", root.script, "start"]
        stdout: StdioCollector {
            id: startOut
        }
        onExited: code => {
            root.starting = false;
            const values = root._parse(startOut.text);
            root.active = values.active === "1";
            if (code !== 0 || !root.active) {
                root.lastError = values.error ?? I18n.tr("Instant replay could not start");
                root._notify(I18n.tr("Instant replay failed"), root.lastError);
            }
        }
    }

    Process {
        id: stopProc
        command: ["bash", root.script, "stop"]
        stdout: StdioCollector {
            id: stopOut
        }
        onExited: {
            const values = root._parse(stopOut.text);
            root.active = values.active === "1";
            root.starting = false;
        }
    }

    Process {
        id: saveProc
        command: ["bash", root.script, "save", String(root.seconds)]
        stdout: StdioCollector {
            id: saveOut
        }
        onExited: code => {
            root.busy = false;
            const values = root._parse(saveOut.text);
            if (code !== 0 || (values.path ?? "") === "") {
                root.lastError = values.error ?? I18n.tr("Replay could not be saved");
                root._notify(I18n.tr("Replay failed"), root.lastError);
                return;
            }
            root.lastPath = values.path;
            root._notify(I18n.tr("Replay saved"), values.path.split("/").pop());
        }
    }

    Process {
        id: statusProc
        command: ["bash", root.script, "status"]
        stdout: StdioCollector {
            id: statusOut
        }
        onExited: {
            const values = root._parse(statusOut.text);
            const wasActive = root.active;
            root.active = values.active === "1";
            if (wasActive && !root.active) {
                if (root.suppressNextStop)
                    root.suppressNextStop = false;
                else
                    root._notify(I18n.tr("Instant replay stopped"), I18n.tr("The buffer is no longer running"));
            }
        }
    }
}
