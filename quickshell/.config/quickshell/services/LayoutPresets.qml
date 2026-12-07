pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Local layout presets (the Rice Cooker idea, without external downloads).
Singleton {
    id: root

    readonly property var presets: [
        {
            id: "minimal",
            name: I18n.tr("Minimal"),
            description: I18n.tr("Docked bar, clock, no dock or widgets"),
            values: {
                "bar.style": "docked-corners",
                "bar.centerStyle": "clock",
                "bar.background": "theme",
                "bar.vertical": false,
                "bar.autoHide": false,
                "bar.launcher.style": "spotlight",
                "dock.enabled": false,
                "desktopWidgets.enabled": false,
                "effects.edgeGlow": true
            }
        },
        {
            id: "island",
            name: I18n.tr("Island"),
            description: I18n.tr("Floating islands, contextual island, glass and dock"),
            values: {
                "bar.style": "islands",
                "bar.centerStyle": "island",
                "bar.background": "glass",
                "bar.vertical": false,
                "bar.autoHide": false,
                "bar.launcher.style": "spotlight",
                "dock.enabled": true,
                "dock.autoHide": true,
                "desktopWidgets.enabled": false,
                "effects.edgeGlow": true
            }
        },
        {
            id: "dock",
            name: I18n.tr("Dock"),
            description: I18n.tr("Floating bar, buttons, dock and desktop widgets"),
            values: {
                "bar.style": "floating",
                "bar.centerStyle": "buttons",
                "bar.background": "glass",
                "bar.vertical": false,
                "bar.autoHide": false,
                "bar.launcher.style": "sidebar",
                "dock.enabled": true,
                "dock.autoHide": true,
                "desktopWidgets.enabled": true,
                "effects.edgeGlow": true
            }
        },
        {
            id: "amoled",
            name: I18n.tr("AMOLED"),
            description: I18n.tr("Pure black bar, clock, no shadows or dock"),
            values: {
                "bar.style": "docked-corners",
                "bar.centerStyle": "clock",
                "bar.background": "amoled",
                "bar.vertical": false,
                "bar.autoHide": false,
                "bar.launcher.style": "spotlight",
                "dock.enabled": false,
                "desktopWidgets.enabled": false,
                "shadow.enabled": false,
                "effects.edgeGlow": false
            }
        },
        {
            id: "work",
            name: I18n.tr("Work"),
            description: I18n.tr("Glass bar, buttons, sidebar launcher, dock and widgets"),
            values: {
                "bar.style": "docked-corners",
                "bar.centerStyle": "buttons",
                "bar.background": "glass",
                "bar.vertical": false,
                "bar.autoHide": false,
                "bar.launcher.style": "sidebar",
                "dock.enabled": true,
                "dock.autoHide": true,
                "desktopWidgets.enabled": true,
                "effects.edgeGlow": true
            }
        },
        {
            id: "rail",
            name: I18n.tr("Rail"),
            description: I18n.tr("Slim left rail, glass, desktop widgets; no dock"),
            values: {
                "bar.vertical": true,
                "bar.verticalSide": "left",
                "bar.background": "glass",
                "bar.autoHide": false,
                "bar.launcher.style": "spotlight",
                "dock.enabled": false,
                "desktopWidgets.enabled": true,
                "effects.edgeGlow": true
            }
        }
    ]

    function apply(preset): void {
        if (!preset)
            return;
        for (const key in preset.values)
            StateService.set(key, preset.values[key]);
    }

    IpcHandler {
        target: "layouts"

        function apply(id: string): void {
            root.apply(root.presets.find(p => p.id === id));
        }

        function list(): string {
            return JSON.stringify(root.presets.map(p => ({ id: p.id, name: p.name })));
        }
    }
}
