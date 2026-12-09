pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Settings › System › Maintenance: one status call for updates, backup,
// SMART, failed units, reboot and disk; cleanup and backup actions run in the
// background. The shell only asks when the page opens or a button is pressed.
Singleton {
    id: root

    readonly property string script: Qt.resolvedUrl("../scripts/maintenance.sh").toString().replace("file://", "")
    readonly property string aurHelper: StateService.get("system.aurHelper", "yay")

    property var data: ({})
    property bool loaded: false
    property bool loading: false
    property bool busy: false
    property string message: ""
    property string lastError: ""

    readonly property int repoUpdates: data.repo ?? 0
    readonly property int aurUpdates: data.aur ?? 0
    readonly property int totalUpdates: repoUpdates + aurUpdates
    readonly property int failedUnits: (data.failedSystem ?? 0) + (data.failedUser ?? 0)
    readonly property bool rebootRequired: (data.reboot ?? 0) === 1
    readonly property string smart: data.smart ?? "unknown"
    readonly property string backupPath: data.backup ?? ""
    readonly property string secureBoot: data.secureBoot ?? "unknown"
    readonly property int nvmeTemp: data.nvmeTemp ?? 0
    readonly property int nvmeSpare: data.nvmeSpare ?? 0
    readonly property int nvmeUsed: data.nvmeUsed ?? 0
    readonly property string nvmeWritten: data.nvmeWritten ?? ""
    readonly property string nvmeCritical: data.nvmeCritical ?? ""
    readonly property string bootEntry: data.bootEntry ?? ""
    readonly property int pacnewCount: data.pacnew ?? 0

    // 0 = clear, 1 = attention, 2 = problem
    readonly property int healthLevel: {
        if (failedUnits > 0 || smart === "FAILED" || secureBoot.startsWith("disabled") || nvmeTemp > 80 || (nvmeSpare > 0 && nvmeSpare < 10) || nvmeUsed > 90 || (nvmeCritical !== "" && nvmeCritical !== "0x00"))
            return 2;
        if (rebootRequired || totalUpdates > 0 || (data.backupAge ?? 0) > 86400 * 7 || UsbGuardService.blockedCount > 0)
            return 1;
        return 0;
    }

    readonly property string healthText: {
        if (failedUnits > 0)
            return I18n.trn("%n failed service", "%n failed services", failedUnits);
        if (smart === "FAILED" || (nvmeCritical !== "" && nvmeCritical !== "0x00"))
            return I18n.tr("SMART failure");
        if (nvmeTemp > 80)
            return I18n.tr("NVMe is hot (%1°C)", nvmeTemp);
        if (nvmeSpare > 0 && nvmeSpare < 10)
            return I18n.tr("NVMe spare is low (%1%)", nvmeSpare);
        if (nvmeUsed > 90)
            return I18n.tr("NVMe wear is high (%1%)", nvmeUsed);
        if (secureBoot.startsWith("disabled"))
            return I18n.tr("Secure Boot is disabled");
        if (rebootRequired)
            return I18n.tr("Reboot required");
        if ((data.backupAge ?? 0) > 86400 * 7)
            return I18n.tr("Backup is older than 7 days");
        if (UsbGuardService.blockedCount > 0)
            return I18n.trn("%n USB device blocked", "%n USB devices blocked", UsbGuardService.blockedCount);
        if (totalUpdates > 0)
            return I18n.trn("%n update available", "%n updates available", totalUpdates);
        return I18n.tr("Everything is fine");
    }

    function refresh(): void {
        if (loading)
            return;
        loading = true;
        lastError = "";
        statusProc.command = ["bash", script, "status", aurHelper];
        statusProc.running = true;
    }

    function cleanup(): void {
        _run("cleanup");
    }

    function emptyTrash(): void {
        _run("empty-trash");
    }

    function cleanThumbs(): void {
        _run("clean-thumbs");
    }

    function cleanPacman(): void {
        _run("clean-pacman");
    }

    function cleanJournal(): void {
        _run("clean-journal");
    }

    function backup(): void {
        _run("backup");
    }

    function verify(): void {
        _run("verify");
    }

    function updateSystem(): void {
        const helper = aurHelper === "paru" ? "paru" : "yay";
        Quickshell.execDetached(AppsService.floatingTerminalArgv(["bash", "-c", helper + " -Syu; echo; read -rsn1 -p \"Appuyez sur une touche pour fermer\""]));
    }

    function openBackupFolder(): void {
        Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/linux-migration/backups/auto"]);
    }

    function formatBytes(bytes: real): string {
        if (!bytes || bytes <= 0)
            return "0";
        const units = ["o", "Ko", "Mo", "Go", "To"];
        let value = bytes;
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        return (value >= 10 || unit === 0 ? Math.round(value) : value.toFixed(1)) + " " + units[unit];
    }

    function ageText(seconds: real): string {
        if (!seconds || seconds < 0)
            return I18n.tr("never");
        if (seconds < 60)
            return I18n.tr("just now");
        if (seconds < 3600)
            return I18n.tr("%1 min ago", Math.floor(seconds / 60));
        if (seconds < 86400)
            return I18n.tr("%1 h ago", Math.floor(seconds / 3600));
        return I18n.tr("%1 d ago", Math.floor(seconds / 86400));
    }

    function _run(action: string): void {
        if (busy)
            return;
        busy = true;
        message = "";
        lastError = "";
        actionProc.command = ["bash", script, action];
        actionProc.running = true;
    }

    // Keeps the bar badge and the page current without polling fast
    Timer {
        interval: 45000
        running: true
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        interval: 1800000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: statusProc
        stdout: StdioCollector {
            id: statusOut
        }
        stderr: StdioCollector {
            id: statusErr
        }
        onExited: code => {
            root.loading = false;
            if (code !== 0) {
                root.lastError = statusErr.text.trim() || I18n.tr("Status check failed");
                return;
            }
            try {
                root.data = JSON.parse(statusOut.text);
                root.loaded = true;
                root.lastError = "";
            } catch (e) {
                root.lastError = I18n.tr("Bad status output: %1", e);
            }
        }
    }

    Process {
        id: actionProc
        stdout: StdioCollector {
            id: actionOut
        }
        stderr: StdioCollector {
            id: actionErr
        }
        onExited: code => {
            root.busy = false;
            const output = actionOut.text.trim();
            if (code !== 0) {
                root.lastError = actionErr.text.trim() || output || I18n.tr("Action failed");
                Quickshell.execDetached(["notify-send", "-a", "Maintenance", "-i", "dialog-error", I18n.tr("Maintenance"), root.lastError]);
                return;
            }
            root.message = output !== "" ? output : I18n.tr("Done");
            Quickshell.execDetached(["notify-send", "-a", "Maintenance", "-i", "emblem-default", I18n.tr("Maintenance"), root.message.split("\n").pop()]);
            root.refresh();
        }
    }

    IpcHandler {
        target: "maintenance"

        function refresh(): void {
            root.refresh();
        }

        function cleanup(): void {
            root.cleanup();
        }

        function backup(): void {
            root.backup();
        }

        function verify(): void {
            root.verify();
        }

        function status(): string {
            return JSON.stringify({
                level: root.healthLevel,
                text: root.healthText,
                data: root.data,
                blockedUsb: UsbGuardService.blockedCount,
                message: root.message,
                busy: root.busy
            });
        }
    }
}
