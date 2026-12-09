pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services

// The compact Ryoku-style Game Bar: an overlay strip on the focused output
// with performance, capture, media, audio and quick toggles. It never takes
// keyboard focus, so a game keeps playing underneath.
Singleton {
    id: root

    readonly property bool enabled: StateService.get("gamebar.enabled", true)
    readonly property int width: StateService.get("gamebar.width", 760)
    readonly property int offsetX: StateService.get("gamebar.offsetX", 0)
    property bool open: false
    property string screen: ""
    property string card: StateService.get("gamebar.card", "performance")

    function setWidth(value: real): void {
        StateService.set("gamebar.width", Math.max(480, Math.min(1400, Math.round(value))));
    }

    function setOffsetX(value: real): void {
        StateService.set("gamebar.offsetX", Math.round(value));
    }

    function focusedScreen(): string {
        return Hyprland.focusedMonitor?.name ?? (Quickshell.screens[0]?.name ?? "");
    }

    function show(screenName = ""): void {
        if (!root.enabled || LockService.locked || ScreensaverService.visible)
            return;
        const target = screenName !== "" ? screenName : root.focusedScreen();
        if (target === "")
            return;
        root.screen = target;
        root.open = true;
    }

    function hide(): void {
        root.open = false;
    }

    function toggle(): void {
        if (root.open)
            root.hide();
        else
            root.show();
    }

    function setCard(id: string): void {
        if (["performance", "resources", "tasks", "capture", "media", "audio", "toggles", "gallery", "discord"].indexOf(id) >= 0) {
            root.card = id;
            StateService.set("gamebar.card", id);
        }
    }

    onOpenChanged: {
        if (root.open) {
            SystemMonitorService.acquire();
            SystemMonitorService.watch();
        } else {
            SystemMonitorService.release();
            SystemMonitorService.unwatch();
        }
    }

    onEnabledChanged: {
        if (!root.enabled)
            root.hide();
    }

    Connections {
        target: LockService

        function onLockedChanged() {
            if (LockService.locked)
                root.hide();
        }
    }

    Connections {
        target: ScreensaverService

        function onVisibleChanged() {
            if (ScreensaverService.visible)
                root.hide();
        }
    }

    IpcHandler {
        target: "gamebar"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.show();
        }

        function close(): void {
            root.hide();
        }

        function card(id: string): void {
            root.setCard(id);
        }

        function state(): string {
            return JSON.stringify({
                enabled: root.enabled,
                open: root.open,
                screen: root.screen,
                card: root.card,
                width: root.width,
                offsetX: root.offsetX
            });
        }
    }
}
