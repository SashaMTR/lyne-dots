pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Lenovo battery care: the EC's conservation_mode stops charging around 80%
// and keeps the cells out of the top range. The value lives in sysfs and
// survives reboots; writing it needs root, and sudo -n is configured for the
// desktop user on this machine.
Singleton {
    id: root

    // VPC2004 is the Lenovo ACPI device on this laptop
    readonly property string path: "/sys/devices/pci0000:00/0000:00:1f.0/PNP0C09:00/VPC2004:00/conservation_mode"
    readonly property string batteryPath: "/sys/class/power_supply/BAT0"

    property bool available: false
    property bool enabled: false
    property bool busy: false
    // "Charging", "Discharging", "Not charging", "Full", ""
    property string status: ""
    property int cycles: 0
    property int health: 0
    property int level: 0

    readonly property string stateText: {
        if (!available)
            return "";
        if (enabled)
            return status === "Full" ? I18n.tr("Full") : I18n.tr("Limited to 80%"); // i18n-ignore
        return status === "Charging" ? I18n.tr("Charging") : status === "Full" ? I18n.tr("Full") : I18n.tr("Charging to 100%"); // i18n-ignore
    }

    function refresh(): void {
        if (!readProc.running)
            readProc.running = true;
    }

    function setEnabled(on: bool): void {
        if (!available || busy || on === enabled)
            return;
        busy = true;
        // Optimistic so the switch follows the click at once; the read-back
        // below is the source of truth.
        enabled = on;
        writeProc.command = ["sudo", "-n", "sh", "-c", "printf '%s\\n' '" + (on ? "1" : "0") + "' > '" + path + "'"];
        writeProc.running = true;
    }

    function toggle(): void {
        setEnabled(!enabled);
    }

    Component.onCompleted: refresh()

    // Re-read after a resume or a plug change; cheap (one sysfs read)
    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: readProc
        command: ["bash", "-c", "p='" + root.path + "'; b='" + root.batteryPath + "'; " + "if [ ! -e \"$p\" ]; then echo available=0; exit 0; fi; " + "echo available=1; echo enabled=$(cat \"$p\" 2>/dev/null); " + "echo status=$(cat \"$b/status\" 2>/dev/null); " + "echo cycles=$(cat \"$b/cycle_count\" 2>/dev/null); " + "echo level=$(cat \"$b/capacity\" 2>/dev/null); " + "full=$(cat \"$b/energy_full\" 2>/dev/null); design=$(cat \"$b/energy_full_design\" 2>/dev/null); " + "echo health=$(awk -v f=\"$full\" -v d=\"$design\" 'BEGIN { if (d > 0) printf \"%d\", (f / d) * 100; else print 0 }')"]
        stdout: StdioCollector {
            onStreamFinished: {
                const values = {};
                for (const line of text.trim().split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0)
                        values[line.slice(0, i)] = line.slice(i + 1).trim();
                }
                root.available = values.available === "1";
                root.enabled = values.enabled === "1";
                root.status = values.status ?? "";
                root.cycles = Number(values.cycles ?? 0);
                root.level = Number(values.level ?? 0);
                root.health = Math.min(100, Number(values.health ?? 0));
            }
        }
    }

    IpcHandler {
        target: "battery"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                enabled: root.enabled,
                level: root.level,
                cycles: root.cycles,
                health: root.health,
                state: root.status
            });
        }

        function setLimit(on: bool): void {
            root.setEnabled(on);
        }

        function refresh(): void {
            root.refresh();
        }
    }

    Process {
        id: writeProc
        onExited: {
            root.busy = false;
            // The write can fail (permissions, hardware): show what the EC
            // really has instead of keeping the optimistic value.
            root.refresh();
        }
    }
}
