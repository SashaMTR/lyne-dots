pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Local todo list with an optional due date and a notification.
Singleton {
    id: root

    readonly property var tasks: StateService.get("tasks.items", [])
    readonly property var open: tasks.filter(t => !t.done)
    readonly property var done: tasks.filter(t => t.done)
    property string lastError: ""

    function add(title: string, due: string): bool {
        lastError = "";
        const value = String(title ?? "").trim();
        if (value === "") {
            lastError = I18n.tr("Give the task a title");
            return false;
        }
        const at = due.trim() === "" ? 0 : parseAt(due);
        if (due.trim() !== "" && at === 0) {
            lastError = I18n.tr("Use YYYY-MM-DD HH:MM");
            return false;
        }
        StateService.set("tasks.items", [{
                    id: "task-" + Date.now(),
                    title: value,
                    at: at,
                    done: false,
                    notified: false
                }, ...tasks]);
        return true;
    }

    function toggle(id: string): void {
        StateService.set("tasks.items", tasks.map(t => t.id === id ? Object.assign({}, t, {
                done: !t.done
            }) : t));
    }

    function remove(id: string): void {
        StateService.set("tasks.items", tasks.filter(t => t.id !== id));
    }

    function parseAt(value: string): real {
        const match = String(value ?? "").trim().match(/^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})$/);
        if (!match)
            return 0;
        const date = new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3]), Number(match[4]), Number(match[5]));
        const time = date.getTime();
        return isNaN(time) ? 0 : time;
    }

    function formatAt(ms: real): string {
        return ms > 0 ? Qt.formatDateTime(new Date(ms), "yyyy-MM-dd HH:mm") : "";
    }

    function check(): void {
        const now = Date.now();
        let changed = false;
        const list = tasks.map(task => {
            if (task.done || task.notified || task.at <= 0 || task.at > now)
                return task;
            changed = true;
            Quickshell.execDetached(["notify-send", "-a", "Tasks", "-i", "task-due", I18n.tr("Task due: %1", task.title), formatAt(task.at)]);
            return Object.assign({}, task, {
                notified: true
            });
        });
        if (changed)
            StateService.set("tasks.items", list);
    }

    Component.onCompleted: check()

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: root.check()
    }

    IpcHandler {
        target: "tasks"

        function add(title: string, due: string): bool {
            return root.add(title, due);
        }

        function toggle(id: string): void {
            root.toggle(id);
        }

        function remove(id: string): void {
            root.remove(id);
        }

        function list(): string {
            return JSON.stringify(root.tasks);
        }
    }
}
