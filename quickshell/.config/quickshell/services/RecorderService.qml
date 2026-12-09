pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Screen recording through gpu-screen-recorder (scripts/recorder.sh): full
// screen or a slurp region, system + microphone audio, 60 fps, saved as MP4 in
// ~/Vidéos/Enregistrements. A recording survives a shell reload: the state
// is re-read from the runtime files on start.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/recorder.sh").toString().replace("file://", "")
    readonly property string folder: {
        const value = StateService.get("recorder.folder", "");
        if (value === "")
            return Quickshell.env("HOME") + "/Vidéos/Enregistrements";
        return value.startsWith("~/") ? Quickshell.env("HOME") + value.slice(1) : value;
    }

    property bool recording: false
    property bool starting: false
    property string path: ""
    property real startedAt: 0
    property int elapsed: 0
    property string lastError: ""

    readonly property string formatted: {
        const total = Math.max(0, elapsed);
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor((total % 3600) / 60);
        const seconds = total % 60;
        const mm = String(minutes).padStart(2, "0");
        const ss = String(seconds).padStart(2, "0");
        return hours > 0 ? hours + ":" + mm + ":" + ss : mm + ":" + ss;
    }

    readonly property string fileName: path.split("/").pop()

    function start(mode: string, region: string): void {
        if (recording || starting)
            return;
        lastError = "";
        starting = true;
        // The recorder script stops the replay buffer; don't report that as a crash
        ReplayService.suppressNextStop = true;
        startProc.command = region !== "" ? ["bash", root.script, "start", mode, region] : ["bash", root.script, "start", mode];
        startProc.running = true;
    }

    function startRegion(): void {
        if (recording || starting)
            return;
        lastError = "";
        starting = true;
        slurpProc.running = true;
    }

    function stop(): void {
        if (!recording && !starting)
            return;
        if (starting) {
            if (slurpProc.running)
                slurpProc.running = false;
            starting = false;
            return;
        }
        stopProc.running = true;
    }

    function toggle(): void {
        if (recording || starting)
            stop();
        else
            start("screen", "");
    }

    function refresh(): void {
        if (!statusProc.running)
            statusProc.running = true;
    }

    function openFolder(): void {
        Quickshell.execDetached(["xdg-open", folder]);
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

    function _apply(values: var): void {
        recording = values.recording === "1";
        if (recording) {
            path = values.path ?? path;
            startedAt = Number(values.started ?? 0);
            elapsed = Number(values.elapsed ?? 0);
        } else {
            starting = false;
        }
    }

    function _notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Recorder", "-i", "media-record", title, body]);
    }

    Component.onCompleted: refresh()

    // A recording started by a previous shell process is picked up again
    Timer {
        interval: 1500
        running: true
        repeat: false
        onTriggered: root.refresh()
    }

    // Elapsed time while recording; the script's status is checked less often
    Timer {
        interval: 1000
        running: root.recording
        repeat: true
        onTriggered: {
            root.elapsed = Math.max(0, Math.floor((Date.now() - root.startedAt) / 1000));
        }
    }

    Timer {
        interval: 5000
        running: root.recording
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: slurpProc
        command: ["slurp"]
        stdout: StdioCollector {
            id: slurpOut
        }
        onExited: code => {
            const region = code === 0 ? slurpOut.text.trim() : "";
            if (region === "") {
                root.starting = false;
                return;
            }
            root.starting = false;
            root.start("region", region);
        }
    }

    Process {
        id: startProc
        stdout: StdioCollector {
            id: startOut
        }
        onExited: code => {
            const values = root._parse(startOut.text);
            root.starting = false;
            root._apply(values);
            if (code !== 0 && !root.recording) {
                root.lastError = values.error ?? I18n.tr("Recording could not start");
                root._notify(I18n.tr("Recording failed"), root.lastError);
            } else if (root.recording) {
                root._notify(I18n.tr("Recording started"), root.fileName);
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
            root._apply(values);
            root.starting = false;
            if (!root.recording)
                root._notify(I18n.tr("Recording saved"), root.fileName);
            root.elapsed = 0;
            if (StateService.get("replay.enabled", true))
                resumeReplay.restart();
        }
    }

    // A normal recording stops the replay buffer; bring it back once the
    // file is finalized, unless the user turned replay off.
    Timer {
        id: resumeReplay
        interval: 1800
        onTriggered: {
            if (StateService.get("replay.enabled", true))
                ReplayService.startBuffer();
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
            const wasRecording = root.recording;
            root._apply(values);
            if (wasRecording && !root.recording) {
                root.elapsed = 0;
                root._notify(I18n.tr("Recording stopped"), root.fileName);
                if (StateService.get("replay.enabled", true))
                    resumeReplay.restart();
            } else if (root.recording) {
                root.elapsed = Math.max(0, Math.floor((Date.now() - root.startedAt) / 1000));
            }
        }
    }
}
