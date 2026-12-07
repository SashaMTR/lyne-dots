pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Bar arrangement mode: the right-side widgets can be dragged to reorder
// them. The order is kept in state.json and survives restarts.
Singleton {
    id: root

    property bool active: false

    readonly property var available: ["tray", "health", "focus", "recorder", "quickSettings", "notifications", "tiling"]

    function normalized(order): var {
        const list = Array.isArray(order) ? order.filter(k => root.available.includes(k)) : [];
        for (const key of root.available) {
            if (!list.includes(key))
                list.push(key);
        }
        return list;
    }

    function move(from: int, to: int): void {
        const order = root.normalized(Config.barRightOrder);
        if (from < 0 || from >= order.length || to < 0 || to >= order.length || from === to)
            return;
        const [item] = order.splice(from, 1);
        order.splice(to, 0, item);
        StateService.set("bar.rightOrder", order);
    }

    function reset(): void {
        StateService.reset("bar.rightOrder");
    }

    IpcHandler {
        target: "baredit"

        function toggle(): void {
            root.active = !root.active;
        }

        function close(): void {
            root.active = false;
        }

        function reset(): void {
            root.reset();
        }

        function move(from: int, to: int): void {
            root.move(from, to);
        }
    }
}
