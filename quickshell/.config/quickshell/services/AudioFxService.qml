pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Output equalizer and microphone EQ through scripts/audiofx.sh. The script
// turns the state into a PipeWire filter-chain and makes the virtual sink
// and source the defaults; the hardware volume is never changed and the old
// defaults come back when the effect is turned off.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/audiofx.sh").toString().replace("file://", "")

    readonly property bool eq: StateService.get("audio.fx.eq", false)
    readonly property real eqLow: StateService.get("audio.fx.eqLow", 0)
    readonly property real eqLowMid: StateService.get("audio.fx.eqLowMid", 0)
    readonly property real eqMid: StateService.get("audio.fx.eqMid", 0)
    readonly property real eqHighMid: StateService.get("audio.fx.eqHighMid", 0)
    readonly property real eqHigh: StateService.get("audio.fx.eqHigh", 0)

    readonly property bool mic: StateService.get("audio.fx.mic", false)
    readonly property bool noise: StateService.get("audio.fx.noise", false)
    readonly property real micHighpass: StateService.get("audio.fx.micHighpass", 100)
    readonly property real micLow: StateService.get("audio.fx.micLow", 0)
    readonly property real micMid: StateService.get("audio.fx.micMid", 0)
    readonly property real micHigh: StateService.get("audio.fx.micHigh", 0)

    property bool applying: false
    property string lastError: ""
    property bool noiseAvailable: false
    property bool _pending: false

    function schedule(): void {
        applyDelay.restart();
    }

    function apply(): void {
        if (applyProc.running) {
            root._pending = true;
            return;
        }
        root.applying = true;
        applyProc.running = true;
    }

    onEqChanged: schedule()
    onEqLowChanged: schedule()
    onEqLowMidChanged: schedule()
    onEqMidChanged: schedule()
    onEqHighMidChanged: schedule()
    onEqHighChanged: schedule()
    onMicChanged: schedule()
    onNoiseChanged: schedule()
    onMicHighpassChanged: schedule()
    onMicLowChanged: schedule()
    onMicMidChanged: schedule()
    onMicHighChanged: schedule()

    Component.onCompleted: schedule()

    Timer {
        id: applyDelay

        interval: 350
        onTriggered: root.apply()
    }

    Process {
        id: noiseCheck

        command: ["sh", "-c", "for p in /usr/lib/ladspa/librnnoise_ladspa.so /usr/lib64/ladspa/librnnoise_ladspa.so; do [ -f \"$p\" ] && exit 0; done; exit 1"]
        running: true

        onExited: code => root.noiseAvailable = code === 0
    }

    Process {
        id: applyProc

        command: ["sh", root.script, "apply"]
        stderr: StdioCollector {
            id: applyError
        }
        stdout: StdioCollector {}

        onExited: code => {
            root.applying = false;
            root.lastError = code === 0 ? "" : (applyError.text.trim() || I18n.tr("The audio filter chain could not be started"));
            if (root._pending) {
                root._pending = false;
                root.apply();
            }
        }
    }

    IpcHandler {
        target: "audiofx"

        function apply(): void {
            root.schedule();
        }

        function eq(value: bool): void {
            StateService.set("audio.fx.eq", value);
        }

        function mic(value: bool): void {
            StateService.set("audio.fx.mic", value);
        }

        function state(): string {
            return JSON.stringify({
                eq: root.eq,
                mic: root.mic,
                noise: root.noise,
                noiseAvailable: root.noiseAvailable,
                applying: root.applying,
                error: root.lastError
            });
        }
    }
}
