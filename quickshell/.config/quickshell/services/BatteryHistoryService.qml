pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Battery percentage history, one sample a minute, kept for 24 hours.
Singleton {
    id: root

    readonly property var samples: StateService.get("battery.history", [])
    readonly property var last24: samples.filter(s => Date.now() - s.at < 86400000)
    readonly property var values: last24.map(s => s.level)
    readonly property int minimum: last24.length > 0 ? Math.min(...values) : BatteryService.percentage
    readonly property int maximum: last24.length > 0 ? Math.max(...values) : BatteryService.percentage

    function sample(): void {
        if (!BatteryService.hasBattery)
            return;
        const now = Date.now();
        const list = [...samples.filter(s => now - s.at < 86400000), {
                at: now,
                level: BatteryService.percentage,
                charging: BatteryService.isCharging
            }];
        StateService.set("battery.history", list.slice(-1440));
    }

    Component.onCompleted: sample()

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.sample()
    }

    IpcHandler {
        target: "batteryhistory"

        function sample(): void {
            root.sample();
        }

        function status(): string {
            return JSON.stringify({
                samples: root.last24.length,
                minimum: root.minimum,
                maximum: root.maximum,
                current: BatteryService.percentage
            });
        }
    }
}
