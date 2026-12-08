pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config

// Full-height sidebar overlay: the service only tracks which screen it is
// open on; modules/sidebar/Sidebar.qml draws it on that screen.
Singleton {
    id: root

    property bool open: false
    property string screen: ""

    // The built-in toggles the sidebar offers, in order. Unavailable ones
    // (no Bluetooth adapter, no battery...) are filtered out.
    readonly property var toggleIds: ["wifi", "bluetooth", "dnd", "nightLight", "gameMode", "caffeine"]
    readonly property var availableToggleIds: QuickSettingsService.tiles.filter(t => t.tileId !== "sidebar").map(t => t.tileId)

    readonly property int width: Math.max(300, Math.min(600, Config.sidebarWidth))
    readonly property string side: {
        if (Config.sidebarSide === "left" || Config.sidebarSide === "right")
            return Config.sidebarSide;
        // Opposite the vertical rail, left otherwise
        return Config.barVertical && Config.barVerticalSide === "left" ? "right" : "left";
    }

    function focusedScreen(): string {
        return Hyprland.focusedMonitor?.name ?? (Quickshell.screens[0]?.name ?? "");
    }

    function tile(id: string): var {
        return QuickSettingsService.tiles.find(t => t.tileId === id) ?? null;
    }

    function show(screenName = ""): void {
        const target = screenName !== "" ? screenName : root.focusedScreen();
        if (!Config.sidebarEnabled || target === "" || LockService.locked || ScreensaverService.visible)
            return;
        if (root.open && root.screen === target)
            return;
        root.screen = target;
        root.open = true;
    }

    function hide(): void {
        root.open = false;
    }

    function toggle(screenName = ""): void {
        const target = screenName !== "" ? screenName : root.focusedScreen();
        if (root.open && root.screen === target)
            root.hide();
        else
            root.show(target);
    }

    IpcHandler {
        target: "sidebar"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.show();
        }

        function close(): void {
            root.hide();
        }
    }
}
