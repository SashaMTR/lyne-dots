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
            }
        })

    readonly property var positions: {
        const saved = StateService.get("desktopWidgets.positions", {});
        const out = {};
        for (const key in defaultPositions) {
            const p = saved?.[key] ?? {};
            out[key] = {
                x: Number.isFinite(p.x) ? p.x : defaultPositions[key].x,
                y: Number.isFinite(p.y) ? p.y : defaultPositions[key].y
            };
        }
        return out;
    }

    function positionFor(key: string): var {
        return positions[key] ?? defaultPositions[key] ?? {
            x: 0.02,
            y: 0.1
        };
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
            media: 1
        })

    readonly property var scales: {
        const saved = StateService.get("desktopWidgets.scales", {});
        const out = {};
        for (const key in defaultScales) {
            const value = Number(saved?.[key]);
            out[key] = Number.isFinite(value) ? Math.max(0.65, Math.min(2, value)) : defaultScales[key];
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

        function move(key: string, x: real, y: real): void {
            root.move(key, x, y);
        }

        function style(value: string): void {
            root.style(value);
        }

        function clockLayout(value: string): void {
            root.clockLayout(value);
        }

        function clockFormat(value: string): void {
            StateService.set("desktopWidgets.clockFormat", value);
        }

        function clockDate(value: string): void {
            StateService.set("desktopWidgets.clockDate", value);
        }
    }
}
