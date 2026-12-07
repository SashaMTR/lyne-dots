pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Local reminders, stored in state.json. A reminder is { id, title, at,
// notified }; at is an epoch in ms. The page adds them, the timer turns due
// ones into notifications.
Singleton {
    id: root

    readonly property var reminders: StateService.get("reminders.items", [])
    property real now: Date.now()
    readonly property var upcoming: reminders.filter(r => (r.at ?? 0) > now && !r.notified).sort((a, b) => a.at - b.at)
    readonly property var past: reminders.filter(r => (r.at ?? 0) <= now || r.notified).sort((a, b) => b.at - a.at)
    property string lastError: ""

    function add(title: string, when: string): bool {
        lastError = "";
        const name = String(title ?? "").trim();
        if (name === "") {
            lastError = I18n.tr("Give the reminder a title");
            return false;
        }
        const at = parseAt(when);
        if (at === 0) {
            lastError = I18n.tr("Use YYYY-MM-DD HH:MM");
            return false;
        }
        const item = {
            id: "rem-" + Date.now(),
            title: name,
            at: at,
            notified: false
        };
        StateService.set("reminders.items", [...reminders, item]);
        check();
        return true;
    }

    function remove(id: string): void {
        StateService.set("reminders.items", reminders.filter(r => r.id !== id));
    }

    function parseAt(value: string): real {
        const match = String(value ?? "").trim().match(/^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})$/);
        if (!match)
            return 0;
        const date = new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3]), Number(match[4]), Number(match[5]), 0, 0);
        const time = date.getTime();
        return isNaN(time) ? 0 : time;
    }

    function formatAt(ms: real): string {
        return Qt.formatDateTime(new Date(ms), "yyyy-MM-dd HH:mm");
    }

    function check(): void {
        const now = Date.now();
        let changed = false;
        const next = reminders.map(reminder => {
            if (reminder.notified || (reminder.at ?? 0) > now)
                return reminder;
            changed = true;
            Quickshell.execDetached(["notify-send", "-a", "Reminders", "-i", "appointment-soon", I18n.tr("Reminder: %1", reminder.title), formatAt(reminder.at)]);
            return Object.assign({}, reminder, {
                notified: true
            });
        });
        if (changed)
            StateService.set("reminders.items", next);
    }

    Component.onCompleted: check()

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: {
            root.now = Date.now();
            root.check();
        }
    }

    IpcHandler {
        target: "reminders"

        function add(title: string, when: string): bool {
            return root.add(title, when);
        }

        function remove(id: string): void {
            root.remove(id);
        }

        function check(): void {
            root.check();
        }

        function list(): string {
            return JSON.stringify(root.reminders);
        }
    }
}
