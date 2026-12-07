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

    function reset(): void {
        StateService.set("desktopWidgets.positions", defaultPositions);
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

        function move(key: string, x: real, y: real): void {
            root.move(key, x, y);
        }

        function style(value: string): void {
            StateService.set("desktopWidgets.style", value);
        }

        function clockLayout(value: string): void {
            StateService.set("desktopWidgets.clockLayout", value);
        }

        function clockFormat(value: string): void {
            StateService.set("desktopWidgets.clockFormat", value);
        }

        function clockDate(value: string): void {
            StateService.set("desktopWidgets.clockDate", value);
        }
    }
}
