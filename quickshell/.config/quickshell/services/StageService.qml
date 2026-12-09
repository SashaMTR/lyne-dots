pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Ryoku-style Stage: the character is cut out of the wallpaper, the hole is
// filled, and the character is drawn above the desktop widgets with a slow
// drift. The two images are made once per wallpaper by scripts/wallfx.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/wallfx").toString().replace("file://", "")
    readonly property bool enabled: StateService.get("stage.enabled", false)
    readonly property bool parallax: StateService.get("stage.parallax", true)
    readonly property real amplitude: StateService.get("stage.amplitude", 5)
    readonly property bool spatial: StateService.get("stage.spatial", false)
    readonly property real depth: StateService.get("stage.depth", 30)
    // Shared by the backdrop and the subject, so the two layers move together
    property real phase: 0
    // Desktop widget keys drawn above the character
    readonly property var front: StateService.get("stage.front", [])

    function isFront(key: string): bool {
        return Array.from(root.front).indexOf(key) >= 0;
    }

    function toggleFront(key: string): void {
        const list = Array.from(root.front);
        const index = list.indexOf(key);
        if (index >= 0)
            list.splice(index, 1);
        else
            list.push(key);
        StateService.set("stage.front", list);
    }

    NumberAnimation on phase {
        running: root.active && root.parallax
        from: 0
        to: Math.PI * 2
        duration: 18000
        loops: Animation.Infinite
    }

    property string subjectPath: ""
    property string backgroundPath: ""
    property string preparedFor: ""
    // idle | preparing | ready | none
    property string status: "idle"

    readonly property string current: WallpaperService.currentWallpaper
    readonly property bool active: enabled && !WallpaperService.fxActive
        && preparedFor === current && subjectPath !== "" && backgroundPath !== ""

    function refresh(): void {
        subjectPath = "";
        backgroundPath = "";
        preparedFor = "";
        if (!enabled || current === "" || WallpaperService.isVideo(current)) {
            status = "idle";
            return;
        }
        status = "preparing";
        prepareProc.run([root.script, "stage", current], current);
    }

    function prepare(): void {
        refresh();
    }

    onEnabledChanged: refresh()

    Connections {
        target: WallpaperService

        function onCurrentWallpaperChanged() {
            root.refresh();
        }
    }

    Component.onCompleted: refresh()

    QueuedProcess {
        id: prepareProc

        stdout: StdioCollector {
            id: output
        }
        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            if (prepareProc.superseded || !root.enabled)
                return;
            const path = prepareProc.request;
            if (path !== root.current)
                return;
            const parts = output.text.trim().split(/\s+/).filter(l => l !== "");
            if (code === 0 && parts.length >= 2) {
                root.subjectPath = parts[0];
                root.backgroundPath = parts[1];
                root.preparedFor = path;
                root.status = "ready";
            } else {
                root.subjectPath = "";
                root.backgroundPath = "";
                root.preparedFor = path;
                root.status = "none";
            }
        }
    }

    IpcHandler {
        target: "stage"

        function enable(value: bool): void {
            StateService.set("stage.enabled", value);
        }

        function toggle(): void {
            StateService.set("stage.enabled", !root.enabled);
        }

        function prepare(): void {
            root.prepare();
        }

        function spatial(value: bool): void {
            StateService.set("stage.spatial", value);
        }

        function depth(value: int): void {
            StateService.set("stage.depth", value);
        }

        function state(): string {
            return JSON.stringify({
                enabled: root.enabled,
                active: root.active,
                status: root.status,
                subject: root.subjectPath,
                background: root.backgroundPath,
                spatial: root.spatial,
                depth: root.depth,
                front: root.front
            });
        }

        function front(key: string): void {
            root.toggleFront(key);
        }
    }
}
