pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// One short daily briefing after login: tasks, next reminder, updates,
// backup and focus. Sent once per day.
Singleton {
    id: root

    readonly property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
    property bool shown: false

    function show(): void {
        if (StateService.get("briefing.last", "") === today)
            return;
        const lines = [];
        if (TasksService.open.length > 0)
            lines.push(I18n.trn("%n task open", "%n tasks open", TasksService.open.length));
        const reminder = ReminderService.upcoming[0];
        if (reminder)
            lines.push(I18n.tr("Next: %1 · %2", reminder.title, ReminderService.formatAt(reminder.at)));
        if (MaintenanceService.totalUpdates > 0)
            lines.push(I18n.trn("%n update available", "%n updates available", MaintenanceService.totalUpdates));
        if (MaintenanceService.backupPath !== "")
            lines.push(I18n.tr("Backup %1", MaintenanceService.ageText(MaintenanceService.data.backupAge ?? 0)));
        if (FocusService.todayMinutes > 0)
            lines.push(I18n.tr("Focus today: %1 min", FocusService.todayMinutes));
        if (WeatherService.current)
            lines.push(WeatherService.current.temp + "° · " + WeatherService.description(WeatherService.current.code));
        if (lines.length === 0)
            lines.push(I18n.tr("Nothing urgent today"));
        Quickshell.execDetached(["notify-send", "-a", "Briefing", "-i", "weather-clear", I18n.tr("Today"), lines.join("\n")]);
        StateService.set("briefing.last", today);
        shown = true;
    }

    Component.onCompleted: {
        WeatherService.refresh(false);
        timer.start();
    }

    Timer {
        id: timer
        interval: 75000
        onTriggered: root.show()
    }

    IpcHandler {
        target: "briefing"

        function send(): void {
            root.show();
        }
    }
}
