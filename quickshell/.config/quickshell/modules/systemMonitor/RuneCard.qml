pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import "../../components/"

// Local and AUR versions of the OpenCode Rune packages. Polls only while the
// dashboard's System tab is open.
Card {
    id: root

    property var info: ({})
    property bool active: false

    readonly property string localSrc: info.local_src ?? "?"
    readonly property string localBin: info.local_bin ?? "?"
    readonly property string aurSrc: info.aur_src ?? "?"
    readonly property string aurBin: info.aur_bin ?? "?"

    // The source package is optional on this machine; the -bin package is not.
    readonly property bool srcCurrent: localSrc === "?" || (aurSrc !== "?" && localSrc === aurSrc)
    readonly property bool binCurrent: localBin !== "?" && aurBin !== "?" && localBin === aurBin
    readonly property bool current: srcCurrent && binCurrent
    readonly property color stateColor: current ? Config.successColor : Config.warningColor

    function short(value) {
        return String(value).replace(/^0\.0\.0\.dev\./, "").replace(/-[0-9]+$/, "");
    }

    function shown(value) {
        return value === "?" ? "—" : short(value);
    }

    CardHeader {
        icon: "󰚩"
        title: "OpenCode Rune" // i18n-ignore
        subtitle: "AUR"
        iconColor: root.stateColor

        StatChip {
            icon: root.current ? "󰄬" : "󰚰"
            text: root.current ? "à jour" : "mise à jour" // i18n-ignore
            accent: root.stateColor
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Text {
            text: "source"
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }

        Item {
            Layout.fillWidth: true
        }

        Text {
            text: root.shown(root.localSrc)
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.textColor
        }

        Text {
            text: "→"
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.mutedColor
        }

        Text {
            text: root.short(root.aurSrc)
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: root.srcCurrent ? Config.successColor : Config.warningColor
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Text {
            text: "bin"
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }

        Item {
            Layout.fillWidth: true
        }

        Text {
            text: root.short(root.localBin)
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.textColor
        }

        Text {
            text: "→"
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.mutedColor
        }

        Text {
            text: root.short(root.aurBin)
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: root.binCurrent ? Config.successColor : Config.warningColor
        }
    }

    Process {
        id: status
        command: ["/usr/local/bin/rune-status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.info = JSON.parse(text);
                } catch (e) {
                    root.info = ({});
                }
            }
        }
    }

    Timer {
        interval: 300000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: status.running = true
    }
}
