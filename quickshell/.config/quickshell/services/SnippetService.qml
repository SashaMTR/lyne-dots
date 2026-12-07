pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Reusable clipboard snippets, kept in state.json. The launcher's # mode
// lists them; "Save clipboard as snippet" in the actions mode creates one
// from the current selection.
Singleton {
    id: root

    readonly property var snippets: StateService.get("snippets.items", [])

    function add(text: string, name: string): void {
        const value = String(text ?? "").trim();
        if (value === "")
            return;
        const firstLine = value.split("\n")[0].trim();
        const title = (name ?? "").trim() !== "" ? name.trim() : firstLine.slice(0, 48) || I18n.tr("Snippet %1", snippets.length + 1);
        const item = {
            id: "snip-" + Date.now(),
            name: title,
            text: value
        };
        StateService.set("snippets.items", [item, ...snippets]);
        _notify(I18n.tr("Snippet saved"), title);
    }

    function remove(id: string): void {
        StateService.set("snippets.items", snippets.filter(s => s.id !== id));
    }

    function copy(snippet): void {
        if (snippet?.text !== undefined)
            Quickshell.execDetached(["wl-copy", "--", snippet.text]);
    }

    function addFromClipboard(): void {
        if (clipProc.running)
            return;
        clipProc.running = true;
    }

    function _notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Snippets", "-i", "edit-copy", title, body]);
    }

    Process {
        id: clipProc
        command: ["bash", "-c", "timeout 3 wl-paste --no-newline 2>/dev/null"]
        stdout: StdioCollector {
            id: clipOut
        }
        onExited: code => {
            if (code !== 0 || clipOut.text.trim() === "") {
                root._notify(I18n.tr("Snippet"), I18n.tr("The clipboard is empty"));
                return;
            }
            root.add(clipOut.text, "");
        }
    }

    IpcHandler {
        target: "snippets"

        function add(text: string, name: string): void {
            root.add(text, name);
        }

        function addClipboard(): void {
            root.addFromClipboard();
        }

        function remove(id: string): void {
            root.remove(id);
        }

        function list(): string {
            return JSON.stringify(root.snippets);
        }
    }
}
