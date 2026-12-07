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
        DnsService.refresh();
        SshService.refresh();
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
        title: "SSH" // i18n-ignore

        InfoRow {
            label: I18n.tr("Port")
            value: SshService.port
        }

        InfoRow {
            label: I18n.tr("Authorized keys")
            value: SshService.keys
        }

        InfoRow {
            label: I18n.tr("Password auth")
            value: SshService.passwordAuth !== "" ? SshService.passwordAuth : "—"
        }

        InfoRow {
            label: I18n.tr("Root login")
            value: SshService.rootLogin !== "" ? SshService.rootLogin : "—"
        }

        InfoRow {
            label: I18n.tr("Failed logins (boot)")
            value: SshService.failed
        }

        Repeater {
            model: SshService.recent

            Text {
                required property string modelData

                Layout.fillWidth: true
                text: modelData
                elide: Text.ElideRight
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.errorColor
            }
        }

        SettingRow {
            label: I18n.tr("Refresh")
            description: I18n.tr("SSH policy, keys and authentication failures")
            path: ""

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: SshService.refresh()
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("DNS (Unbound)")

        InfoRow {
            label: I18n.tr("Queries")
            value: DnsService.queries
        }

        InfoRow {
            label: I18n.tr("Cache hit rate")
            value: DnsService.hitRate + " %"
        }

        InfoRow {
            label: I18n.tr("Blocklist entries")
            value: DnsService.blockCount
        }

        InfoRow {
            label: I18n.tr("Blocklist age")
            value: DnsService.ageText(DnsService.blockAge)
        }

        SettingRow {
            label: DnsService.loading ? I18n.tr("Reading…") : I18n.tr("Refresh")
            description: I18n.tr("Unbound stats and dns-blocklist age")
            path: ""

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: DnsService.refresh()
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
