pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Xray VLESS server card in Dashboard › System.
Card {
    id: root

    property bool active: false

    Layout.fillWidth: true

    function refreshIfActive(): void {
        if (active)
            XrayService.refresh();
    }

    Component.onCompleted: refreshIfActive()
    onActiveChanged: refreshIfActive()

    Timer {
        interval: 10000
        running: root.active
        repeat: true
        onTriggered: XrayService.refresh()
    }

    CardHeader {
        icon: "󰖂"
        title: "Xray" // i18n-ignore
        subtitle: XrayService.running ? XrayService.state + " · " + XrayService.uptimeText : XrayService.state

        ActionButton {
            icon: "󰑐"
            size: Config.fontSizeNormal * 2
            iconSize: Config.fontSizeNormal
            textColor: Config.subtextColor
            hoverTextColor: Config.accentColor
            onClicked: XrayService.refresh()
        }

        ActionButton {
            icon: "󰑮"
            text: I18n.tr("Restart")
            size: Config.fontSizeNormal * 2
            iconSize: Config.fontSizeNormal
            textColor: Config.subtextColor
            hoverTextColor: Config.warningColor
            onClicked: XrayService.restart()
        }

        ActionButton {
            icon: "󰒓"
            size: Config.fontSizeNormal * 2
            iconSize: Config.fontSizeNormal
            textColor: Config.subtextColor
            hoverTextColor: Config.accentColor
            onClicked: XrayService.logs()
        }

        ActionButton {
            icon: "󰐲"
            size: Config.fontSizeNormal * 2
            iconSize: Config.fontSizeNormal
            textColor: Config.subtextColor
            hoverTextColor: Config.accentColor
            onClicked: XrayService.share()
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 3
        columnSpacing: Config.spacing
        rowSpacing: Config.spacing

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                text: I18n.tr("Connections")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }

            Text {
                text: XrayService.connections
                font.family: Config.font
                font.pixelSize: Config.fontSizeLarge
                font.bold: true
                color: Config.textColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                text: I18n.tr("Memory")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }

            Text {
                text: XrayService.memoryText
                font.family: Config.font
                font.pixelSize: Config.fontSizeLarge
                font.bold: true
                color: Config.textColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                text: I18n.tr("Version")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }

            Text {
                Layout.fillWidth: true
                text: XrayService.version.replace(/^Xray\s+/, "").split(" ")[0] || "—"
                font.family: Config.font
                font.pixelSize: Config.fontSizeNormal
                color: Config.textColor
                elide: Text.ElideRight
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: XrayService.clients.length > 0
        text: I18n.tr("Clients") + ": " + XrayService.clients.map(c => c.ip.replace(/^\[::ffff:/, "").replace(/\]$/, "") + " × " + c.count).join(" · ")
        elide: Text.ElideRight
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.subtextColor
    }

    Text {
        Layout.fillWidth: true
        visible: XrayService.lastError !== ""
        text: XrayService.lastError
        wrapMode: Text.WordWrap
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.errorColor
    }
}
