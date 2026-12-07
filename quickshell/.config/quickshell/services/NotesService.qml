pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Short local notes. The launcher's " mode copies one; the Settings page
// adds, copies and deletes them.
Singleton {
    id: root

    readonly property var notes: StateService.get("notes.items", [])

    function add(text: string): void {
        const value = String(text ?? "").trim();
        if (value === "")
            return;
        StateService.set("notes.items", [{
                    id: "note-" + Date.now(),
                    text: value,
                    created: Date.now()
                }, ...notes]);
        _notify(I18n.tr("Note saved"), value.slice(0, 60));
    }

    function remove(id: string): void {
        StateService.set("notes.items", notes.filter(n => n.id !== id));
    }

    function copy(note): void {
        if (note?.text !== undefined)
            Quickshell.execDetached(["wl-copy", "--", note.text]);
    }

    function addFromClipboard(): void {
        if (clipProc.running)
            return;
        clipProc.running = true;
    }

    function _notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Notes", "-i", "accessories-text-editor", title, body]);
    }

    Process {
        id: clipProc
        command: ["bash", "-c", "timeout 3 wl-paste --no-newline 2>/dev/null"]
        stdout: StdioCollector {
            id: clipOut
        }
        onExited: code => {
            if (code !== 0 || clipOut.text.trim() === "")
                return;
            root.add(clipOut.text);
        }
    }

    IpcHandler {
        target: "notes"

        function add(text: string): void {
            root.add(text);
        }

        function remove(id: string): void {
            root.remove(id);
        }

        function list(): string {
            return JSON.stringify(root.notes);
        }
    }
}
