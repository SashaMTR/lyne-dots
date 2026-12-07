pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// A small Pomodoro timer in the shell: 25 minutes of focus, 5 minutes of
// break, do not disturb while it runs. No settings to fill in: the shortcut
// and the Quick Settings tile start the default cycle.
Singleton {
    id: root

    readonly property int focusMinutes: 25
    readonly property int breakMinutes: 5

    // "idle" | "focus" | "break"
    property string phase: "idle"
    property int remaining: 0
    // Epoch ms when the current phase ends
    property real deadline: 0
    property bool paused: false
    property int completed: 0
    readonly property var history: StateService.get("focus.history", [])

    function _dayKey(ms: real): string {
        return Qt.formatDate(new Date(ms), "yyyy-MM-dd");
    }

    function minutesOn(day: string): int {
        return history.filter(h => _dayKey(h.at) === day).reduce((sum, h) => sum + (h.minutes ?? 0), 0);
    }

    readonly property string todayKey: _dayKey(Date.now())
    readonly property int todayMinutes: minutesOn(todayKey)
    readonly property int todaySessions: history.filter(h => _dayKey(h.at) === todayKey).length
    readonly property int weekMinutes: {
        const now = Date.now();
        return history.filter(h => now - h.at < 7 * 86400000).reduce((sum, h) => sum + (h.minutes ?? 0), 0);
    }
    readonly property int streak: {
        let count = 0;
        for (let i = 0; i < 365; i++) {
            const key = _dayKey(Date.now() - i * 86400000);
            if (minutesOn(key) > 0)
                count++;
            else if (i > 0)
                break;
        }
        return count;
    }

    readonly property bool active: phase !== "idle"
    readonly property bool isBreak: phase === "break"
    readonly property string label: isBreak ? I18n.tr("Break") : I18n.tr("Focus")
    readonly property string formatted: {
        const total = Math.max(0, remaining);
        const minutes = Math.floor(total / 60);
        const seconds = total % 60;
        return String(minutes).padStart(2, "0") + ":" + String(seconds).padStart(2, "0");
    }

    // DND state before we turned it on, restored when the cycle ends
    property bool _dndBefore: false
    property bool _dndChanged: false

    function start(): void {
        if (active) {
            stop();
            return;
        }
        _begin("focus", focusMinutes);
        _setDnd(true);
        _notify(I18n.tr("Focus started"), I18n.tr("%1 minutes without notifications", focusMinutes));
    }

    function toggle(): void {
        if (active)
            stop();
        else
            start();
    }

    function pause(): void {
        if (!active || paused)
            return;
        remaining = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        paused = true;
        tick.stop();
        _notify(I18n.tr("Focus paused"), formatted + " left");
    }

    function resume(): void {
        if (!active || !paused)
            return;
        paused = false;
        deadline = Date.now() + remaining * 1000;
        tick.start();
    }

    function togglePause(): void {
        if (paused)
            resume();
        else
            pause();
    }

    function stop(): void {
        if (!active)
            return;
        _end();
        _notify(I18n.tr("Focus stopped"), I18n.tr("Notifications are back"));
    }

    function _begin(nextPhase: string, minutes: int): void {
        phase = nextPhase;
        paused = false;
        remaining = minutes * 60;
        deadline = Date.now() + remaining * 1000;
        tick.restart();
    }

    function _end(): void {
        tick.stop();
        phase = "idle";
        paused = false;
        remaining = 0;
        deadline = 0;
        _setDnd(false);
    }

    function _finish(): void {
        if (phase === "focus") {
            completed++;
            StateService.set("focus.history", [...history, {
                    at: Date.now(),
                    minutes: focusMinutes
                }].slice(-365));
            _notify(I18n.tr("Focus complete"), I18n.tr("Take %1 minutes. The break starts now", breakMinutes));
            _begin("break", breakMinutes);
            return;
        }
        _notify(I18n.tr("Break over"), I18n.tr("Ready for another %1 minutes?", focusMinutes));
        _end();
    }

    function _setDnd(on: bool): void {
        if (!StateService.get("focus.dnd", true))
            return;
        if (on) {
            _dndBefore = NotificationService.dndEnabled;
            _dndChanged = !_dndBefore;
            if (_dndChanged)
                NotificationService.setDnd(true);
        } else if (_dndChanged) {
            NotificationService.setDnd(_dndBefore);
            _dndChanged = false;
        }
    }

    function _notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Focus", "-i", "appointment-soon", title, body]);
    }

    IpcHandler {
        target: "focus"

        function stats(): string {
            return JSON.stringify({
                today: todayMinutes,
                week: weekMinutes,
                sessions: todaySessions,
                streak: streak
            });
        }
    }

    Timer {
        id: tick

        interval: 250
        repeat: true
        onTriggered: {
            root.remaining = Math.max(0, Math.ceil((root.deadline - Date.now()) / 1000));
            if (root.remaining <= 0 && !root.paused)
                root._finish();
        }
    }
}
