pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// systemd timers for the Services page: next run, previous run and target.
Singleton {
    id: root

    property var timers: []
    property bool loading: false
    property string lastError: ""

    function refresh(): void {
        if (systemProc.running || userProc.running)
            return;
        loading = true;
        lastError = "";
        systemProc.running = true;
        userProc.running = true;
    }

    function _parse(text: string, scope: string): var {
        try {
            const list = JSON.parse(text);
            return list.map(t => ({
                scope: scope,
                unit: t.unit,
                activates: t.activates,
                next: Number(t.next ?? 0) / 1000,
                last: Number(t.last ?? 0) / 1000,
                left: Number(t.left ?? 0) / 1000000,
                passed: Number(t.passed ?? 0) / 1000000
            }));
        } catch (e) {
            return [];
        }
    }

    function _apply(systemText: string, userText: string): void {
        root.timers = [...root._parse(systemText, "system"), ...root._parse(userText, "user")].sort((a, b) => a.next - b.next);
        root.loading = false;
    }

    function leftText(seconds: real): string {
        if (seconds <= 0)
            return I18n.tr("due");
        const days = Math.floor(seconds / 86400);
        const hours = Math.floor((seconds % 86400) / 3600);
        const minutes = Math.floor((seconds % 3600) / 60);
        if (days > 0)
            return days + "d " + hours + "h";
        if (hours > 0)
            return hours + "h " + minutes + "m";
        return minutes + "m";
    }

    function dateText(ms: real): string {
        return ms > 0 ? Qt.formatDateTime(new Date(ms), "yyyy-MM-dd HH:mm") : "—";
    }

    function enable(timer): void {
        action(timer, "enable");
    }

    function disable(timer): void {
        action(timer, "disable");
    }

    function start(timer): void {
        action(timer, "start");
    }

    function stop(timer): void {
        action(timer, "stop");
    }

    function action(timer, verb: string): void {
        if (actionProc.running || !timer)
            return;
        actionProc.command = timer.scope === "user" ? ["systemctl", "--user", verb, timer.unit] : ["sudo", "-n", "systemctl", verb, timer.unit];
        actionProc.running = true;
    }

    function logs(timer): void {
        if (!timer)
            return;
        const cmd = timer.scope === "user" ? "journalctl --user -u " : "journalctl -u ";
        Quickshell.execDetached(AppsService.floatingTerminalArgv(["bash", "-c", cmd + timer.activates + " -n 120; echo; read -rsn1 -p 'Appuyez sur une touche pour fermer'"]));
    }

    Process {
        id: actionProc
        stderr: StdioCollector {
            id: actionErr
        }
        onExited: code => {
            if (code !== 0) {
                root.lastError = actionErr.text.trim() || I18n.tr("Timer action failed");
                return;
            }
            root.refresh();
        }
    }

    Process {
        id: systemProc
        command: ["systemctl", "list-timers", "--all", "--no-pager", "--output=json"]
        stdout: StdioCollector {
            id: systemOut
        }
        onExited: root._apply(systemOut.text, userOut.text)
    }

    Process {
        id: userProc
        command: ["systemctl", "--user", "list-timers", "--all", "--no-pager", "--output=json"]
        stdout: StdioCollector {
            id: userOut
        }
        onExited: root._apply(systemOut.text, userOut.text)
    }

    IpcHandler {
        target: "timers"

        function refresh(): void {
            root.refresh();
        }

        function list(): string {
            return JSON.stringify(root.timers);
        }
    }
}
