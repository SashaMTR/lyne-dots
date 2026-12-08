pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Freeform desktop widgets: positions are normalized inside the usable
// desktop area, so they survive resolution and bar changes.
Singleton {
    id: root

    property bool edit: false
    // Screen showing the long-press style picker ("" = closed), and whether
    // it was opened straight from the desktop (so choosing/canceling returns
    // to it instead of staying in arrange mode)
    property string stylePickerScreen: ""
    property bool stylePickerFromDesktop: false
    // Screen showing the widget manager (add/remove cards), and whether it
    // was opened from a desktop long-press so closing returns to the desktop.
    property string widgetManagerScreen: ""
    property bool widgetManagerFromDesktop: false

    readonly property var defaultPositions: ({
            clock: {
                x: 0.02,
                y: 0.10
            },
            info: {
                x: 0.72,
                y: 0.10
            },
            media: {
                x: 0.02,
                y: 0.72
            },
            system: {
                x: 0.72,
                y: 0.38
            },
            agenda: {
                x: 0.38,
                y: 0.10
            },
            notes: {
                x: 0.38,
                y: 0.48
            },
            toggles: {
                x: 0.72,
                y: 0.65
            }
        })

    // Installed apps turned into desktop widgets, by .desktop id. They are
    // discovered from DesktopEntries, so apps installed later appear in the
    // picker without a restart.
    readonly property var appWidgets: {
        const saved = StateService.get("desktopWidgets.appWidgets", []);
        return Array.isArray(saved) ? saved.filter(id => typeof id === "string" && id !== "") : [];
    }

    function appKey(desktopId: string): string {
        return "app:" + desktopId;
    }

    function appDefaultPosition(index: int): var {
        return {
            x: Math.min(0.86, 0.04 + (index % 3) * 0.08),
            y: Math.min(0.82, 0.36 + Math.floor(index / 3) * 0.14)
        };
    }

    readonly property var positions: {
        const saved = StateService.get("desktopWidgets.positions", {});
        const out = {};
        const keys = Object.keys(defaultPositions).concat(appWidgets.map(id => appKey(id)));
        for (let i = 0; i < keys.length; i++) {
            const key = keys[i];
            const p = saved?.[key] ?? {};
            const fallback = defaultPositions[key] ?? appDefaultPosition(appWidgets.indexOf(key.slice(4)));
            out[key] = {
                x: Number.isFinite(p.x) ? p.x : fallback.x,
                y: Number.isFinite(p.y) ? p.y : fallback.y
            };
        }
        return out;
    }

    function positionFor(key: string): var {
        if (positions[key] !== undefined)
            return positions[key];
        if (defaultPositions[key] !== undefined)
            return defaultPositions[key];
        const index = appWidgets.indexOf(key.slice(4));
        return appDefaultPosition(index >= 0 ? index : appWidgets.length);
    }

    function addAppWidget(desktopId: string): void {
        if (desktopId === "" || appWidgets.includes(desktopId))
            return;
        const next = appWidgets.concat([desktopId]);
        StateService.set("desktopWidgets.appWidgets", next);
        const key = appKey(desktopId);
        const saved = Object.assign({}, StateService.get("desktopWidgets.positions", {}));
        saved[key] = appDefaultPosition(next.length - 1);
        StateService.set("desktopWidgets.positions", saved);
    }

    function removeAppWidget(desktopId: string): void {
        const next = appWidgets.filter(id => id !== desktopId);
        if (next.length === appWidgets.length)
            return;
        StateService.set("desktopWidgets.appWidgets", next);
        const key = appKey(desktopId);
        const savedPositions = Object.assign({}, StateService.get("desktopWidgets.positions", {}));
        delete savedPositions[key];
        StateService.set("desktopWidgets.positions", savedPositions);
        const savedScales = Object.assign({}, StateService.get("desktopWidgets.scales", {}));
        delete savedScales[key];
        StateService.set("desktopWidgets.scales", savedScales);
    }

    function move(key: string, x: real, y: real): void {
        const next = Object.assign({}, positions);
        next[key] = {
            x: Math.max(0, Math.min(0.92, x)),
            y: Math.max(0, Math.min(0.88, y))
        };
        StateService.set("desktopWidgets.positions", next);
    }

    // Uniform size of a widget (1 = its natural size). The desktop layers
    // scale the card around its top-left corner, so the saved position stays
    // valid when it grows or shrinks.
    readonly property var defaultScales: ({
            clock: 1,
            info: 1,
            media: 1,
            system: 1,
            agenda: 1,
            notes: 1,
            toggles: 1
        })

    readonly property var scales: {
        const saved = StateService.get("desktopWidgets.scales", {});
        const out = {};
        const keys = Object.keys(defaultScales).concat(appWidgets.map(id => appKey(id)));
        for (const key of keys) {
            const value = Number(saved?.[key]);
            out[key] = Number.isFinite(value) ? Math.max(0.65, Math.min(2, value)) : (defaultScales[key] ?? 1);
        }
        return out;
    }

    function scaleFor(key: string): real {
        return scales[key] ?? defaultScales[key] ?? 1;
    }

    function setScale(key: string, value: real): void {
        const next = Object.assign({}, scales);
        next[key] = Math.max(0.65, Math.min(2, value));
        StateService.set("desktopWidgets.scales", next);
    }

    function openStylePicker(screenName: string, fromDesktop = false): void {
        stylePickerScreen = screenName;
        stylePickerFromDesktop = fromDesktop;
    }

    function closeStylePicker(): void {
        stylePickerScreen = "";
        if (stylePickerFromDesktop)
            edit = false;
        stylePickerFromDesktop = false;
    }

    function openWidgetManager(screenName: string, fromDesktop = false): void {
        stylePickerScreen = "";
        stylePickerFromDesktop = false;
        widgetManagerScreen = screenName;
        widgetManagerFromDesktop = fromDesktop;
        edit = true;
    }

    function closeWidgetManager(): void {
        widgetManagerScreen = "";
        if (widgetManagerFromDesktop)
            edit = false;
        widgetManagerFromDesktop = false;
    }

    // Built-in desktop cards (clock, weather/tasks, now playing). Removing
    // one hides it; it stays listed in the manager so it can be added back.
    function setBuiltinWidget(key: string, enabled: bool): void {
        if (key !== "clock" && key !== "info" && key !== "media" && key !== "system" && key !== "agenda" && key !== "notes" && key !== "toggles")
            return;
        StateService.set("desktopWidgets." + key, enabled);
    }

    function style(value: string): void {
        StateService.set("desktopWidgets.style", value);
    }

    function clockLayout(value: string): void {
        StateService.set("desktopWidgets.clockLayout", value);
    }

    function reset(): void {
        StateService.set("desktopWidgets.positions", defaultPositions);
        StateService.set("desktopWidgets.scales", defaultScales);
        closeStylePicker();
    }

    IpcHandler {
        target: "desktopwidgets"

        function toggleEdit(): void {
            root.edit = !root.edit;
        }

        function closeEdit(): void {
            root.edit = false;
        }

        function reset(): void {
            root.reset();
        }

        function scale(key: string, value: real): void {
            root.setScale(key, value);
        }

        function stylePicker(screenName: string): void {
            root.openStylePicker(screenName);
        }

        function closeStylePicker(): void {
            root.closeStylePicker();
        }

        function widgetManager(screenName: string): void {
            root.openWidgetManager(screenName);
        }

        function closeWidgetManager(): void {
            root.closeWidgetManager();
        }

        function setBuiltinWidget(key: string, enabled: bool): void {
            root.setBuiltinWidget(key, enabled);
        }

        function move(key: string, x: real, y: real): void {
            root.move(key, x, y);
        }

        function style(value: string): void {
            root.style(value);
        }

        function clockLayout(value: string): void {
            root.clockLayout(value);
        }

        function addAppWidget(desktopId: string): void {
            root.addAppWidget(desktopId);
        }

        function removeAppWidget(desktopId: string): void {
            root.removeAppWidget(desktopId);
        }

        function clockFormat(value: string): void {
            StateService.set("desktopWidgets.clockFormat", value);
        }

        function clockDate(value: string): void {
            StateService.set("desktopWidgets.clockDate", value);
        }
    }
}
