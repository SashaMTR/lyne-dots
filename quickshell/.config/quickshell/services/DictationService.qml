pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Local Whisper dictation. The script records from the same echo-cancelled
// microphone as Jarvis, transcribes on stop and inserts the text with wtype.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/dictation.sh").toString().replace("file://", "")
    readonly property bool enabled: StateService.get("dictation.enabled", false)

    property bool recording: false
    // idle | recording | transcribing | error
    property string status: "idle"

    function toggle(): void {
        if (!root.enabled || runProc.running)
            return;
        root.runAction("toggle");
    }

    function start(): void {
        if (!root.enabled || runProc.running)
            return;
        root.runAction("start");
    }

    function stop(): void {
        if (runProc.running)
            return;
        root.runAction("stop");
    }

    function runAction(action: string): void {
        runProc.command = [root.script, action];
        runProc.running = true;
    }

    function refresh(): void {
        if (statusProc.running)
            return;
        statusProc.command = [root.script, "status"];
        statusProc.running = true;
    }

    onEnabledChanged: {
        if (!root.enabled && root.recording)
            root.runAction("stop");
        if (root.enabled)
            refresh();
    }

    Component.onCompleted: refresh()

    Process {
        id: runProc

        stdout: StdioCollector {
            id: runOutput
        }
        onExited: root.refresh()
    }

    Process {
        id: statusProc

        stdout: StdioCollector {
            id: statusOutput
        }
        onExited: {
            const values = {};
            for (const line of statusOutput.text.trim().split("\n")) {
                const i = line.indexOf("=");
                if (i > 0)
                    values[line.slice(0, i)] = line.slice(i + 1).trim();
            }
            root.recording = values.recording === "1";
            root.status = values.state ?? (root.recording ? "recording" : "idle");
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.enabled
        onTriggered: root.refresh()
    }

    IpcHandler {
        target: "dictation"

        function toggle(): void {
            root.toggle();
        }

        function start(): void {
            root.start();
        }

        function stop(): void {
            root.stop();
        }

        function enable(value: bool): void {
            StateService.set("dictation.enabled", value);
        }

        function state(): string {
            return JSON.stringify({
                enabled: root.enabled,
                recording: root.recording,
                status: root.status
            });
        }
    }
}
