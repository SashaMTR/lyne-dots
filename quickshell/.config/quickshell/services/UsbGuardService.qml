pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// USBGuard's blocked devices: when a new one appears, a notification offers
// to allow it. The allow command is the only way a new keyboard, headset or
// drive gets through; everything else stays blocked.
Singleton {
    id: root

    property bool available: false
    property bool active: false
    property var devices: []
    property var blocked: []
    property int blockedCount: blocked.length
    property bool busy: false
    property string lastError: ""

    // Devices already notified, so a poll doesn't repeat the popup
    property bool _loaded: false
    property var _seen: ({})
    property var _queue: []
    property string _pendingId: ""

    function refresh(): void {
        if (!listProc.running)
            listProc.running = true;
    }

    function allow(id: string): void {
        _run("allow-device", id);
    }

    function block(id: string): void {
        _run("block-device", id);
    }

    function _run(action: string, id: string): void {
        if (!available || busy || id === "")
            return;
        busy = true;
        lastError = "";
        actionProc.command = ["sudo", "-n", "usbguard", action, id];
        actionProc.running = true;
    }

    function _parse(text: string): var {
        const list = [];
        for (const line of text.trim().split("\n")) {
            const match = line.match(/^(\d+):\s+(allow|block)\s+id\s+([0-9a-f:]+)\s+serial\s+"([^"]*)"\s+name\s+"([^"]*)"/i);
            if (!match)
                continue;
            const port = line.match(/via-port\s+"([^"]*)"/i);
            list.push({
                id: match[1],
                rule: match[2],
                vendorProduct: match[3],
                serial: match[4],
                name: match[5] || match[3],
                port: port ? port[1] : ""
            });
        }
        return list;
    }

    function _apply(list: var): void {
        const current = {};
        const nextBlocked = [];
        for (const device of list) {
            if (device.rule === "block") {
                current[device.id] = true;
                nextBlocked.push(device);
            }
        }
        blocked = nextBlocked;
        devices = list;

        const first = !_loaded;
        const fresh = [];
        for (const device of nextBlocked) {
            if (!_seen[device.id] && !first)
                fresh.push(device);
        }
        _seen = current;
        _loaded = true;
        if (fresh.length > 0) {
            _queue = _queue.concat(fresh);
            _showNext();
        }
    }

    function _showNext(): void {
        if (_pendingId !== "" || _queue.length === 0)
            return;
        const device = _queue.shift();
        _pendingId = device.id;
        const title = I18n.tr("USB device blocked");
        const body = I18n.tr("%1 (%2) wants to connect. Allow it?", device.name, device.vendorProduct);
        notifyProc.command = ["notify-send", "-a", "USBGuard", "-i", "security-high", "-u", "critical", "-A", "allow=" + I18n.tr("Allow"), "-A", "block=" + I18n.tr("Keep blocked"), "--wait", title, body];
        notifyProc.running = true;
    }

    function _notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "USBGuard", "-i", "security-high", title, body]);
    }

    Component.onCompleted: {
        checkProc.running = true;
        refresh();
    }

    Timer {
        interval: 5000
        running: root.available
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: checkProc
        command: ["bash", "-c", "command -v usbguard >/dev/null 2>&1 || exit 127; systemctl is-active usbguard 2>/dev/null"]
        stdout: StdioCollector {
            id: checkOut
        }
        onExited: code => {
            root.available = code !== 127;
            root.active = checkOut.text.trim() === "active";
        }
    }

    Process {
        id: listProc
        command: ["sudo", "-n", "usbguard", "list-devices"]
        stdout: StdioCollector {
            id: listOut
        }
        onExited: code => {
            if (code !== 0)
                return;
            root._apply(root._parse(listOut.text));
        }
    }

    Process {
        id: actionProc
        stderr: StdioCollector {
            id: actionErr
        }
        onExited: code => {
            root.busy = false;
            if (code !== 0) {
                root.lastError = actionErr.text.trim() || I18n.tr("USBGuard refused the change");
                root._notify(I18n.tr("USBGuard"), root.lastError);
            }
            root.refresh();
        }
    }

    Process {
        id: notifyProc
        stdout: StdioCollector {
            id: notifyOut
        }
        onExited: {
            const action = notifyOut.text.trim();
            const id = root._pendingId;
            root._pendingId = "";
            if (action === "allow" && id !== "")
                root.allow(id);
            root._showNext();
        }
    }

    IpcHandler {
        target: "usbguard"

        function refresh(): void {
            root.refresh();
        }

        function allow(id: string): void {
            root.allow(id);
        }

        function block(id: string): void {
            root.block(id);
        }

        function status(): string {
            return JSON.stringify({
                available: root.available,
                active: root.active,
                blocked: root.blockedCount,
                pending: root._pendingId,
                queue: root._queue.length
            });
        }
    }
}
