pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import "../../components/"

// Small non-interactive HUD for the voice pipeline.
Scope {
    id: root

    property string state: "idle"
    property string text: ""
    property bool muted: false

    readonly property string statePath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/jarvis-state"
    readonly property string label: state === "listening" ? "Écoute…" : state === "thinking" ? "Réflexion…" : state === "speaking" ? "Jarvis" : ""
    readonly property string icon: state === "listening" ? "󰍡" : state === "thinking" ? "󰔟" : state === "speaking" ? "󰓃" : "󰍡"
    readonly property color accent: muted && state === "listening" ? Config.errorColor : Config.accentColor

    Component.onCompleted: Quickshell.execDetached(["/usr/local/bin/voice-state", "idle", ""])

    FileView {
        id: stateFile
        path: root.statePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const raw = text().trim();
            const idx = raw.indexOf("|");
            if (idx < 0)
                return;
            root.state = raw.slice(0, idx);
            root.text = raw.slice(idx + 1);
        }
    }

    Process {
        id: muteProc
        command: ["sh", "-c", "if pactl list short sources 2>/dev/null | grep -q jarvis_ec; then pactl get-source-mute jarvis_ec; else pactl get-source-mute @DEFAULT_SOURCE@; fi"]
        stdout: StdioCollector {
            onStreamFinished: root.muted = text.toLowerCase().includes("yes")
        }
    }

    Timer {
        interval: 1000
        running: root.state === "listening"
        repeat: true
        triggeredOnStart: true
        onTriggered: muteProc.running = true
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            anchors.bottom: true
            margins.bottom: Config.spacing * 3
            implicitWidth: hud.implicitWidth
            implicitHeight: hud.implicitHeight
            color: "transparent"
            visible: root.state !== "idle"

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs_voice"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            // Click-through: the HUD never takes the pointer.
            mask: Region {}

            Rectangle {
                id: hud

                implicitWidth: 560
                implicitHeight: 96
                radius: Config.radiusLarge
                color: Config.cardColor
                border.width: 1
                border.color: Qt.alpha(root.accent, 0.35)

                RowLayout {
                    id: content

                    anchors.fill: parent
                    anchors.margins: Config.padding * 2
                    spacing: Config.spacing + Config.padding / 2

                    Text {
                        text: root.icon
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeIconLarge
                        color: root.accent
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            spacing: Config.padding

                            Text {
                                text: root.label
                                font.family: Config.font
                                font.pixelSize: Config.fontSizeNormal
                                font.bold: true
                                color: Config.textColor
                            }

                            Text {
                                visible: root.muted && root.state === "listening"
                                text: "micro coupé" // i18n-ignore
                                font.family: Config.font
                                font.pixelSize: Config.fontSizeSmall
                                color: Config.errorColor
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.text
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            color: Config.subtextColor
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
