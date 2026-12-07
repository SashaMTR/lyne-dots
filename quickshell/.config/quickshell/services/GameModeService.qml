pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// One-click game mode: performance profile, do not disturb, no blur and no
// animations. The previous profile, DND and visual options are restored when
// it is turned off.
Singleton {
    id: root

    property bool active: false
    property bool busy: false
    property string lastError: ""

    property string _profileBefore: ""
    property bool _dndBefore: false
    property bool _blurBefore: true
    property bool _animBefore: true

    function toggle(): void {
        if (busy)
            return;
        if (active)
            stop();
        else
            start();
    }

    function start(): void {
        if (active || busy)
            return;
        busy = true;
        lastError = "";
        _profileBefore = PowerProfileService.profile;
        _dndBefore = NotificationService.dndEnabled;
        optionsProc.running = true;
    }

    function stop(): void {
        if (!active || busy)
            return;
        busy = true;
        _setVisual(_blurBefore, _animBefore);
        if (_profileBefore !== "")
            PowerProfileService.setProfile(_profileBefore);
        NotificationService.setDnd(_dndBefore);
        active = false;
        busy = false;
        _notify(I18n.tr("Game mode off"), I18n.tr("Profile and DND restored"));
    }

    function _setVisual(blur: bool, animations: bool): void {
        Quickshell.execDetached(["hyprctl", "eval", "hl.config({ decoration = { blur = { enabled = " + (blur ? "true" : "false") + " } } })"]);
        Quickshell.execDetached(["hyprctl", "eval", "hl.config({ animations = { enabled = " + (animations ? "true" : "false") + " } })"]);
    }

    function _notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Game mode", "-i", "applications-games", title, body]);
    }

    Process {
        id: optionsProc
        command: ["bash", "-c", "hyprctl getoption -j decoration:blur:enabled 2>/dev/null; hyprctl getoption -j animations:enabled 2>/dev/null"]
        stdout: StdioCollector {
            id: optionsOut
        }
        onExited: {
            const lines = optionsOut.text.trim().split("\n").filter(l => l.trim() !== "");
            const read = (line, fallback) => {
                try {
                    const value = JSON.parse(line);
                    if (value.bool !== undefined)
                        return value.bool;
                    return value.int !== undefined ? value.int !== 0 : fallback;
                } catch (e) {
                    return fallback;
                }
            };
            root._blurBefore = read(lines[0] ?? "", true);
            root._animBefore = read(lines[1] ?? "", true);
            root._setVisual(false, false);
            if (PowerProfileService.profiles.includes("performance"))
                PowerProfileService.setProfile("performance");
            NotificationService.setDnd(true);
            root.active = true;
            root.busy = false;
            root._notify(I18n.tr("Game mode on"), I18n.tr("Performance, DND, no blur or animations"));
        }
    }

    IpcHandler {
        target: "gamemode"

        function toggle(): void {
            root.toggle();
        }

        function status(): string {
            return JSON.stringify({ active: root.active });
        }
    }
}
