import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../../components/"

// Recent screenshots and recordings, newest first.
ColumnLayout {
    id: root

    property var files: []

    spacing: Config.spacing

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.padding

        Text {
            Layout.fillWidth: true
            text: I18n.tr("Recent captures")
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            font.bold: true
            color: Config.textColor
        }

        ActionButton {
            icon: "󰑐"
            text: ""
            onClicked: root.refresh()
        }

        ActionButton {
            icon: "󰉋"
            text: I18n.tr("Folder")
            onClicked: Quickshell.execDetached(["sh", "-c", "xdg-open \"$(xdg-user-dir PICTURES 2>/dev/null || echo \"$HOME/Pictures\")/Screenshots\""])
        }
    }

    Flow {
        Layout.fillWidth: true
        spacing: Config.spacing

        Repeater {
            model: root.files

            Rectangle {
                id: shot
                required property string modelData

                width: 124
                height: 78
                radius: Config.radius
                color: Config.surface1Color
                border.width: 1
                border.color: Qt.alpha(Config.textColor, 0.12)
                clip: true

                Image {
                    anchors.fill: parent
                    source: shot.modelData.match(/\.(png|jpe?g|webp)$/i) ? "file://" + shot.modelData : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                }

                Text {
                    anchors.centerIn: parent
                    visible: !shot.modelData.match(/\.(png|jpe?g|webp)$/i)
                    text: "▶"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeLarge * 2
                    color: Config.accentColor
                }

                Rectangle {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                    }
                    height: 20
                    color: Qt.alpha(Config.surface0Color, 0.8)

                    Text {
                        anchors {
                            left: parent.left
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                            margins: 5
                        }
                        text: shot.modelData.split("/").pop()
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall - 2
                        color: Config.textColor
                        elide: Text.ElideMiddle
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["xdg-open", shot.modelData])
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: root.files.length === 0
        text: I18n.tr("No screenshots or recordings yet")
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.subtextColor
    }

    Process {
        id: scan

        command: ["sh", "-c", "p=$(xdg-user-dir PICTURES 2>/dev/null); [ -n \"$p\" ] || p=\"$HOME/Pictures\"; a=\"$p/Screenshots\"; b=\"$HOME/Vidéos/Enregistrements\"; { [ -d \"$a\" ] && find \"$a\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) -printf '%T@|%p\\n'; [ -d \"$b\" ] && find \"$b\" -maxdepth 1 -type f -iname '*.mp4' -printf '%T@|%p\\n'; } | sort -rn | head -12 | cut -d'|' -f2-"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.files = text.trim() === "" ? [] : text.trim().split("\n")
        }
    }

    function refresh() {
        scan.running = false;
        Qt.callLater(() => scan.running = true);
    }
}
