pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Removable USB storage: list, mount, open and eject through udisks2. A new
// device gets a notification with a Mount action; the Maintenance page keeps
// the full list and its controls.
Singleton {
    id: root

    property var devices: []
    property bool available: true
    property bool busy: false
    property string lastError: ""
    property bool _loaded: false
    property var _seen: ({})
    property string _pendingPath: ""

    readonly property var mounted: devices.filter(d => d.mountpoint !== "")
    readonly property int count: devices.length

    function refresh(): void {
        if (!listProc.running)
            listProc.running = true;
    }

    function mount(device): void {
        const path = device?.path ?? device ?? "";
        if (path === "" || busy)
            return;
        busy = true;
        lastError = "";
        mountProc.command = ["udisksctl", "mount", "-b", path];
        mountProc.running = true;
    }

    function unmount(device): void {
        const path = device?.path ?? device ?? "";
        if (path === "" || busy)
            return;
        busy = true;
        lastError = "";
        unmountProc.command = ["udisksctl", "unmount", "-b", path];
        unmountProc.running = true;
    }

    function eject(device): void {
        const path = device?.parent || device?.path || device || "";
        if (path === "" || busy)
            return;
        busy = true;
        lastError = "";
        ejectProc.command = ["bash", "-c", "udisksctl unmount -b " + shellQuote(device?.path ?? path) + " >/dev/null 2>&1 || true; udisksctl power-off -b " + shellQuote(path)];
        ejectProc.running = true;
    }

    function open(device): void {
        if ((device?.mountpoint ?? "") !== "")
            Quickshell.execDetached(["xdg-open", device.mountpoint]);
    }

    function shellQuote(value: string): string {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function _parse(text: string): var {
        let raw = {};
        try {
            raw = JSON.parse(text);
        } catch (e) {
            return [];
        }
        const out = [];
        const visit = (node, parent) => {
            if (!node || !node.path)
                return;
            const usb = String(node.tran ?? "").toLowerCase() === "usb" || node.rm === true || node.rm === "1";
            if (usb && node.type === "disk") {
                const children = node.children ?? [];
                if (children.length === 0) {
                    out.push({
                        path: node.path,
                        parent: node.path,
                        name: node.name,
                        label: node.label ?? "",
                        size: node.size ?? "",
                        fstype: node.fstype ?? "",
                        mountpoint: node.mountpoint ?? ""
                    });
                } else {
                    for (const child of children) {
                        if (!child.path || child.type !== "part")
                            continue;
                        out.push({
                            path: child.path,
                            parent: node.path,
                            name: child.name,
                            label: child.label ?? "",
                            size: child.size ?? "",
                            fstype: child.fstype ?? "",
                            mountpoint: child.mountpoint ?? ""
                        });
                    }
                }
            }
        };
        for (const node of raw.blockdevices ?? [])
            visit(node, null);
        return out;
    }

    function _notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "USB storage", "-i", "drive-removable-media", title, body]);
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 5000
        running: root.available
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: listProc
        command: ["lsblk", "-J", "-o", "NAME,PATH,TYPE,RM,SIZE,TRAN,LABEL,MOUNTPOINT,FSTYPE"]
        stdout: StdioCollector {
            id: listOut
        }
        onExited: code => {
            if (code !== 0)
                return;
            const next = root._parse(listOut.text);
            const seen = {};
            for (const d of next)
                seen[d.path] = true;
            if (root._loaded) {
                for (const d of next) {
                    if (!root._seen[d.path])
                        root._announce(d);
                }
            }
            root._seen = seen;
            root.devices = next;
            root._loaded = true;
        }
    }

    function _announce(device): void {
        if (root._pendingPath !== "")
            return;
        root._pendingPath = device.path;
        const label = device.label || device.name;
        const title = I18n.tr("USB storage detected");
        const body = label + " · " + device.size + (device.fstype !== "" ? " · " + device.fstype.toUpperCase() : "");
        announceProc.command = ["notify-send", "-a", "USB storage", "-i", "drive-removable-media", "-A", "mount=" + I18n.tr("Mount"), "-A", "ignore=" + I18n.tr("Ignore"), "--wait", title, body];
        announceProc.running = true;
    }

    Process {
        id: announceProc
        stdout: StdioCollector {
            id: announceOut
        }
        onExited: {
            const action = announceOut.text.trim();
            const path = root._pendingPath;
            root._pendingPath = "";
            if (action === "mount" && path !== "") {
                const device = root.devices.find(d => d.path === path);
                if (device)
                    root.mount(device);
            }
        }
    }

    Process {
        id: mountProc
        stdout: StdioCollector {
            id: mountOut
        }
        stderr: StdioCollector {
            id: mountErr
        }
        onExited: code => {
            root.busy = false;
            if (code !== 0) {
                root.lastError = mountErr.text.trim() || I18n.tr("Mount failed");
                root._notify(I18n.tr("USB storage"), root.lastError);
            } else {
                const match = mountOut.text.match(/at (.+)\.?$/m);
                root._notify(I18n.tr("USB storage mounted"), match ? match[1].trim() : mountOut.text.trim());
            }
            root.refresh();
        }
    }

    Process {
        id: unmountProc
        stderr: StdioCollector {
            id: unmountErr
        }
        onExited: code => {
            root.busy = false;
            if (code !== 0) {
                root.lastError = unmountErr.text.trim() || I18n.tr("Unmount failed");
                root._notify(I18n.tr("USB storage"), root.lastError);
            } else {
                root._notify(I18n.tr("USB storage"), I18n.tr("Unmounted"));
            }
            root.refresh();
        }
    }

    Process {
        id: ejectProc
        stderr: StdioCollector {
            id: ejectErr
        }
        onExited: code => {
            root.busy = false;
            if (code !== 0) {
                root.lastError = ejectErr.text.trim() || I18n.tr("Eject failed");
                root._notify(I18n.tr("USB storage"), root.lastError);
            } else {
                root._notify(I18n.tr("USB storage"), I18n.tr("Ejected"));
            }
            root.refresh();
        }
    }

    IpcHandler {
        target: "usbstorage"

        function status(): string {
            return JSON.stringify(root.devices);
        }

        function refresh(): void {
            root.refresh();
        }

        function mount(path: string): void {
            const device = root.devices.find(d => d.path === path);
            root.mount(device ?? path);
        }

        function unmount(path: string): void {
            const device = root.devices.find(d => d.path === path);
            root.unmount(device ?? path);
        }

        function eject(path: string): void {
            const device = root.devices.find(d => d.path === path);
            root.eject(device ?? path);
        }
    }
}
