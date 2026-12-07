pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// Network security and diagnostics: ufw, listening ports, public IP, DNS,
// gateway and ping. Read-only.
ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    Component.onCompleted: {
        FirewallService.refresh();
        NetworkDiagnosticsService.refresh();
    }

    SettingsGroup {
        title: I18n.tr("Firewall")

        SettingRow {
            label: I18n.tr("ufw")
            description: FirewallService.active ? I18n.tr("Active") : I18n.tr("Inactive or not installed")

            leading: Text {
                text: FirewallService.active ? "󰒃" : "󰅚"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: FirewallService.active ? Config.successColor : Config.warningColor
            }

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: FirewallService.refresh()
            }
        }

        Repeater {
            model: FirewallService.rules

            SettingRow {
                required property var modelData

                label: modelData.to
                description: modelData.action + " · " + modelData.from + (modelData.comment !== "" ? " · " + modelData.comment : "")
                path: ""
            }
        }

        InfoRow {
            label: I18n.tr("Rules")
            value: FirewallService.rules.length
        }
    }

    SettingsGroup {
        title: I18n.tr("Listening ports")
        visible: FirewallService.ports.length > 0

        Repeater {
            model: FirewallService.ports

            SettingRow {
                required property var modelData

                label: modelData.proto + " " + modelData.port
                description: modelData.address + (modelData.process !== "" ? " · " + modelData.process : "")
                path: ""
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Diagnostics")

        InfoRow {
            label: I18n.tr("Public IP")
            value: NetworkDiagnosticsService.publicIp
        }

        InfoRow {
            label: I18n.tr("Gateway")
            value: NetworkDiagnosticsService.gateway
        }

        InfoRow {
            label: "DNS"
            value: NetworkDiagnosticsService.dns
        }

        InfoRow {
            label: I18n.tr("Ping 1.1.1.1")
            value: NetworkDiagnosticsService.ping
        }

        SettingRow {
            label: NetworkDiagnosticsService.loading ? I18n.tr("Checking…") : I18n.tr("Run diagnostics")
            description: I18n.tr("Public IP, gateway, DNS and four pings")
            path: ""

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Run")
                onClicked: NetworkDiagnosticsService.refresh()
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: FirewallService.lastError !== "" || NetworkDiagnosticsService.lastError !== ""
        text: FirewallService.lastError !== "" ? FirewallService.lastError : NetworkDiagnosticsService.lastError
        wrapMode: Text.WordWrap
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.errorColor
    }
}
