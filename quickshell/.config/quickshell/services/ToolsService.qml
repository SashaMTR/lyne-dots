pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

// Small launcher toolbox: password generator, QR code from the clipboard and
// a curated emoji picker.
Singleton {
    id: root

    readonly property string qrScript: Qt.resolvedUrl("../scripts/tools-qr.sh").toString().replace("file://", "")

    readonly property var emojis: [
        { name: "smile", glyph: "😄" },
        { name: "laugh", glyph: "😂" },
        { name: "happy", glyph: "😊" },
        { name: "love", glyph: "😍" },
        { name: "think", glyph: "🤔" },
        { name: "sweat", glyph: "😅" },
        { name: "cry", glyph: "😭" },
        { name: "angry", glyph: "😡" },
        { name: "thumbs up", glyph: "👍" },
        { name: "thumbs down", glyph: "👎" },
        { name: "clap", glyph: "👏" },
        { name: "please", glyph: "🙏" },
        { name: "strong", glyph: "💪" },
        { name: "party", glyph: "🎉" },
        { name: "fire", glyph: "🔥" },
        { name: "heart", glyph: "❤️" },
        { name: "check", glyph: "✅" },
        { name: "cross", glyph: "❌" },
        { name: "warning", glyph: "⚠️" },
        { name: "rocket", glyph: "🚀" },
        { name: "idea", glyph: "💡" },
        { name: "pin", glyph: "📌" },
        { name: "target", glyph: "🎯" },
        { name: "coffee", glyph: "☕" },
        { name: "pizza", glyph: "🍕" },
        { name: "game", glyph: "🎮" },
        { name: "computer", glyph: "💻" },
        { name: "music", glyph: "🎵" },
        { name: "moon", glyph: "🌙" },
        { name: "sun", glyph: "☀️" }
    ]

    property string lastError: ""

    function generatePassword(): void {
        if (passwordProc.running)
            return;
        lastError = "";
        passwordProc.running = true;
    }

    function qrFromClipboard(): void {
        if (qrProc.running)
            return;
        lastError = "";
        qrProc.running = true;
    }

    function copyEmoji(emoji): void {
        if (emoji?.glyph !== undefined)
            Quickshell.execDetached(["wl-copy", "--", emoji.glyph]);
    }

    function _notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Tools", "-i", "accessories-calculator", title, body]);
    }

    Process {
        id: passwordProc
        command: ["bash", "-c", "openssl rand -base64 24 2>/dev/null | tr -d '\n'"]
        stdout: StdioCollector {
            id: passwordOut
        }
        onExited: code => {
            const value = passwordOut.text.trim();
            if (code !== 0 || value === "") {
                root.lastError = I18n.tr("Password generation failed");
                return;
            }
            Quickshell.execDetached(["wl-copy", "--", value]);
            root._notify(I18n.tr("Password copied"), I18n.tr("A 32-character password is in the clipboard"));
        }
    }

    Process {
        id: qrProc
        command: ["bash", root.qrScript]
        stdout: StdioCollector {
            id: qrOut
        }
        onExited: code => {
            const path = qrOut.text.trim();
            if (code !== 0 || path === "") {
                root.lastError = I18n.tr("QR code generation failed");
                return;
            }
            Quickshell.execDetached(["xdg-open", path]);
            root._notify(I18n.tr("QR code created"), path.split("/").pop());
        }
    }

    IpcHandler {
        target: "tools"

        function password(): void {
            root.generatePassword();
        }

        function qr(): void {
            root.qrFromClipboard();
        }

        function emoji(name: string): void {
            const item = root.emojis.find(e => e.name === name);
            if (item)
                root.copyEmoji(item);
        }
    }
}
