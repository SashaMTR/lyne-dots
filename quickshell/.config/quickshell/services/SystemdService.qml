pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// systemd units for Settings › System › Services: query, restart and open the
// journal. System actions use passwordless sudo; user units stay user-scoped.
Singleton {
    id: root

    property var units: []
    property bool loading: false
    property bool busy: false
    property bool showAll: false
    property string lastError: ""

    readonly property var failed: units.filter(u => u.active === "failed" || u.sub === "failed")
    readonly property int failedCount: failed.length

    function refresh(): void {
        if (listSystem.running || listUser.running)
            return;
        loading = true;
        lastError = "";
        listSystem.running = true;
        listUser.running = true;
    }

    function _parse(text: string, scope: string): var {
        const out = [];
        for (let line of text.trim().split("\n")) {
            line = line.replace(/^[●*]\s*/, "").trim();
            if (line === "")
                continue;
            const match = line.match(/^(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s+(.*)$/);
            if (!match || match[1].startsWith("UNIT"))
                continue;
            out.push({
                scope: scope,
                unit: match[1],
                load: match[2],
                active: match[3],
                sub: match[4],
                description: match[5]
            });
        }
        return out;
    }

    function _apply(systemText: string, userText: string): void {
        const all = [..._parse(systemText, "system"), ..._parse(userText, "user")];
        all.sort((a, b) => {
            const fa = a.active === "failed" || a.sub === "failed";
            const fb = b.active === "failed" || b.sub === "failed";
            if (fa !== fb)
                return fa ? -1 : 1;
            if (a.active !== b.active)
                return a.active === "active" ? -1 : 1;
            return a.unit.localeCompare(b.unit);
        });
        units = all;
        loading = false;
    }

    function _action(unit, action: string): void {
        if (busy)
            return;
        busy = true;
        lastError = "";
        const args = action === "logs" ? [] : (unit.scope === "user" ? ["systemctl", "--user", action, unit.unit] : ["sudo", "-n", "systemctl", action, unit.unit]);
        if (args.length > 0) {
            actionProc.command = args;
            actionProc.running = true;
            return;
        }
        const journal = unit.scope === "user" ? "journalctl --user" : "journalctl";
        const cmd = journal + " -u '" + String(unit.unit).replace(/'/g, "'\\''") + "' -n 150; echo; read -rsn1 -p 'Appuyez sur une touche pour fermer'";
        Quickshell.execDetached(AppsService.floatingTerminalArgv(["bash", "-c", cmd]));
        busy = false;
    }

    function restart(unit): void {
        _action(unit, "restart");
    }

    function start(unit): void {
        _action(unit, "start");
    }

    function stop(unit): void {
        _action(unit, "stop");
    }

    function logs(unit): void {
        _action(unit, "logs");
    }

    function enable(unit): void {
        _action(unit, "enable");
    }

    function disable(unit): void {
        _action(unit, "disable");
    }

    Component.onCompleted: refresh()

    Process {
        id: listSystem
        command: ["systemctl", "list-units", "--type=service", "--all", "--no-legend", "--no-pager", "--plain"]
        stdout: StdioCollector {
            id: systemOut
        }
        onExited: root._apply(systemOut.text, userOut.text)
    }

    Process {
        id: listUser
        command: ["systemctl", "--user", "list-units", "--type=service", "--all", "--no-legend", "--no-pager", "--plain"]
        stdout: StdioCollector {
            id: userOut
        }
        onExited: root._apply(systemOut.text, userOut.text)
    }

    Process {
        id: actionProc
        stderr: StdioCollector {
            id: actionErr
        }
        onExited: code => {
            root.busy = false;
            if (code !== 0)
                root.lastError = actionErr.text.trim() || I18n.tr("systemd refused the action");
            root.refresh();
        }
    }

    IpcHandler {
        target: "services"

        function refresh(): void {
            root.refresh();
        }

        function restart(unit: string): void {
            const found = root.units.find(u => u.unit === unit);
            if (found)
                root.restart(found);
        }

        function showAll(on: bool): void {
            root.showAll = on;
        }

        function status(): string {
            return JSON.stringify({ count: root.units.length, failed: root.failedCount, loading: root.loading });
        }
    }
}
