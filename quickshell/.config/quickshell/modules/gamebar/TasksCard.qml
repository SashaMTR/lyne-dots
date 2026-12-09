import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../../components/"

// The busiest processes, refreshed while the card is open.
ColumnLayout {
    id: root

    property var rows: []

    spacing: Config.spacing

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.padding

        Text {
            Layout.fillWidth: true
            text: I18n.tr("Top processes")
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            font.bold: true
            color: Config.textColor
        }

        Text {
            text: I18n.tr("%1 processes", root.rows.length)
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall - 1
            color: Config.subtextColor
        }

        ActionButton {
            icon: "󰆍"
            text: I18n.tr("Monitor")
            onClicked: {
                GameBarService.hide();
                Quickshell.execDetached(["kitty", "--class", "lyne-btop", "-e", "btop"]);
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Config.spacing / 2

        Repeater {
            model: root.rows

            RowLayout {
                id: row
                required property var modelData

                Layout.fillWidth: true
                spacing: Config.padding

                Text {
                    Layout.fillWidth: true
                    text: row.modelData.name
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.textColor
                    elide: Text.ElideRight
                }

                Text {
                    Layout.preferredWidth: 70
                    horizontalAlignment: Text.AlignRight
                    text: row.modelData.pid
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall - 1
                    color: Config.subtextColor
                }

                Text {
                    Layout.preferredWidth: 62
                    horizontalAlignment: Text.AlignRight
                    text: row.modelData.cpu.toFixed(1) + "%"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    font.bold: true
                    color: row.modelData.cpu >= 50 ? Config.errorColor : row.modelData.cpu >= 20 ? Config.warningColor : Config.accentColor
                }

                Text {
                    Layout.preferredWidth: 58
                    horizontalAlignment: Text.AlignRight
                    text: row.modelData.mem.toFixed(1) + "%"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall - 1
                    color: Config.subtextColor
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: root.rows.length === 0
        text: I18n.tr("Reading processes…")
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.subtextColor
    }

    Process {
        id: proc

        command: ["sh", "-c", "ps -eo pid=,comm=,%cpu=,%mem= --sort=-%cpu | head -n 8"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root.rows = text.trim().split("\n").filter(line => line.trim() !== "").slice(0, 7).map(line => {
                    const parts = line.trim().split(/\s+/);
                    const name = parts.slice(1, parts.length - 2).join(" ");
                    return {
                        pid: parts[0],
                        name: name !== "" ? name : parts[1],
                        cpu: Number(parts[parts.length - 2]) || 0,
                        mem: Number(parts[parts.length - 1]) || 0
                    };
                });
                refresh.restart();
            }
        }
    }

    Timer {
        id: refresh

        interval: 4000
        onTriggered: proc.running = true
    }
}
