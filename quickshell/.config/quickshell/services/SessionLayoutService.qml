pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Session layouts: save the class and workspace of the current windows, then
// put them back later. Missing apps are relaunched from their desktop entry
// and moved on the right workspace a moment later. No geometry is stored, so
// the tiling layout stays in charge.
Singleton {
    id: root

    readonly property var layouts: StateService.get("sessions.layouts", [])
    property bool busy: false
    property string lastMessage: ""
    property string lastError: ""
    property string _saveName: ""
    property string _restoreId: ""
    property var _restoring: null

    function save(name: string): void {
        if (busy)
            return;
        busy = true;
        lastError = "";
        lastMessage = "";
        _saveName = name;
        saveProc.running = true;
    }

    function restore(id: string): void {
        const layout = layouts.find(l => l.id === id);
        if (!layout || busy)
            return;
        busy = true;
        lastError = "";
        lastMessage = "";
        _restoreId = id;
        _restoring = layout;
        restoreProc.running = true;
    }

    function restoreLast(): void {
        if (layouts.length > 0)
            restore(layouts[0].id);
    }

    function remove(id: string): void {
        StateService.set("sessions.layouts", layouts.filter(l => l.id !== id));
    }

    function _parseClients(text: string): var {
        try {
            return JSON.parse(text);
        } catch (e) {
            return [];
        }
    }

    function _launch(appClass: string): bool {
        const entry = DesktopEntries.heuristicLookup(appClass);
        if (!entry)
            return false;
        let command = (entry.execString || "").replace(/%[uUfFdDnNickvm]/g, "").replace(/\s+/g, " ").trim();
        if (command === "")
            return false;
        const argv = entry.runInTerminal ? AppsService.terminalArgv(["sh", "-c", command]) : ["sh", "-c", command];
        Quickshell.execDetached(argv);
        return true;
    }

    function _apply(layout, clients, launchMissing: bool): void {
        const used = {};
        let moved = 0;
        let launched = 0;
        for (const saved of layout.windows ?? []) {
            let client = clients.find(c => !used[c.address] && c.class === saved.class && c.title === saved.title);
            if (!client)
                client = clients.find(c => !used[c.address] && c.class === saved.class);
            if (client) {
                used[client.address] = true;
                Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + saved.workspace + ', window = "address:' + client.address + '" })');
                moved++;
            } else if (launchMissing && _launch(saved.class)) {
                launched++;
            }
        }
        root.lastMessage = I18n.tr("%1 windows moved, %2 apps launched", moved, launched);
    }

    Timer {
        interval: 8000
        running: root.lastMessage !== "" || root.lastError !== ""
        onTriggered: {
            root.lastMessage = "";
            root.lastError = "";
        }
    }

    Process {
        id: saveProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            id: saveOut
        }
        onExited: code => {
            root.busy = false;
            if (code !== 0) {
                root.lastError = I18n.tr("Could not read the windows");
                return;
            }
            const clients = root._parseClients(saveOut.text);
            const windows = clients.filter(c => c.class && c.workspace?.id > 0 && !String(c.class).toLowerCase().includes("quickshell")).map(c => ({
                class: c.class,
                title: c.title ?? "",
                workspace: c.workspace.id
            }));
            if (windows.length === 0) {
                root.lastError = I18n.tr("No window to save");
                return;
            }
            const name = root._saveName.trim() !== "" ? root._saveName.trim() : I18n.tr("Session %1", root.layouts.length + 1);
            const item = {
                id: "layout-" + Date.now(),
                name: name,
                created: Date.now(),
                windows: windows
            };
            StateService.set("sessions.layouts", [item, ...root.layouts]);
            root.lastMessage = I18n.tr("%1 saved (%2 windows)", name, windows.length);
            Quickshell.execDetached(["notify-send", "-a", "Sessions", "-i", "view-grid", I18n.tr("Session saved"), name]);
        }
    }

    Process {
        id: restoreProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            id: restoreOut
        }
        onExited: code => {
            if (code !== 0) {
                root.busy = false;
                root.lastError = I18n.tr("Could not read the windows");
                return;
            }
            root._apply(root._restoring, root._parseClients(restoreOut.text), true);
            restoreTimer.restart();
        }
    }

    Timer {
        id: restoreTimer
        interval: 2500
        onTriggered: {
            if (root._restoring)
                secondProc.running = true;
        }
    }

    Process {
        id: secondProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            id: secondOut
        }
        onExited: {
            root.busy = false;
            root._apply(root._restoring, root._parseClients(secondOut.text), false);
            Quickshell.execDetached(["notify-send", "-a", "Sessions", "-i", "view-grid", I18n.tr("Session restored"), root.lastMessage]);
            root._restoring = null;
        }
    }

    IpcHandler {
        target: "sessions"

        function save(name: string): void {
            root.save(name);
        }

        function restore(id: string): void {
            root.restore(id);
        }

        function restoreLast(): void {
            root.restoreLast();
        }

        function remove(id: string): void {
            root.remove(id);
        }

        function list(): string {
            return JSON.stringify(root.layouts);
        }
    }
}
