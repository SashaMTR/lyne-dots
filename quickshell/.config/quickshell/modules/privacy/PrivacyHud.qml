pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import "../../components/"

// Small camera/microphone activity HUD.
Scope {
    id: root

    property bool camera: false
    property bool mic: false
    property string cameraApp: ""
    property string micApp: ""

    readonly property string statePath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/privacy-state"
    readonly property color accent: camera ? Config.errorColor : Config.accentColor

    FileView {
        id: stateFile
        path: root.statePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const lines = text().trim().split("\n");
            for (const line of lines) {
                const parts = line.split("|");
                if (parts[0] === "camera") {
                    root.camera = parts[1] === "1";
                    root.cameraApp = parts[2] ?? "";
                } else if (parts[0] === "mic") {
                    root.mic = parts[1] === "1";
                    root.micApp = parts[2] ?? "";
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            anchors.top: true
            anchors.right: true
            margins.top: Config.barReservedHeight + Config.spacing * 2
            margins.right: Config.spacing * 2
            implicitWidth: 420
            implicitHeight: 88
            color: "transparent"
            visible: root.camera || root.mic

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs_privacy"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            mask: Region {}

            Rectangle {
                id: card
                anchors.fill: parent
                radius: Config.radiusLarge
                color: Config.cardColor
                border.width: 1
                border.color: Qt.alpha(root.accent, 0.4)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Config.padding * 2
                    spacing: Config.spacing

                    RowLayout {
                        visible: root.camera
                        spacing: Config.spacing

                        Text {
                            text: "\u{f0107}"
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeLarge
                            color: Config.errorColor
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "Caméra · " + (root.cameraApp !== "" ? root.cameraApp : "inconnue") // i18n-ignore
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            font.bold: true
                            color: Config.textColor
                            elide: Text.ElideRight
                        }
                    }

                    RowLayout {
                        visible: root.mic
                        spacing: Config.spacing

                        Text {
                            text: "\u{f036c}"
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeLarge
                            color: Config.accentColor
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "Micro · " + (root.micApp !== "" ? root.micApp : "inconnu") // i18n-ignore
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            font.bold: true
                            color: Config.textColor
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
