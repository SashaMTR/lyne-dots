pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// systemd units: failed first, all services behind a switch, search, restart
// and journal. A service is never changed without an explicit button.
ColumnLayout {
    id: root

    property string query: ""

    readonly property var shown: {
        const list = SystemdService.showAll ? SystemdService.units : SystemdService.failed;
        const term = query.trim().toLowerCase();
        if (term === "")
            return list;
        return list.filter(u => u.unit.toLowerCase().includes(term) || (u.description ?? "").toLowerCase().includes(term));
    }

    spacing: Config.spacing * 3

    QsSearchField {
        Layout.fillWidth: true
        placeholder: I18n.tr("Filter services…")
        onTextChanged: root.query = text
    }

    SettingsGroup {
        title: I18n.tr("View")

        SettingRow {
            label: I18n.tr("Show all services")
            description: I18n.tr("Failed services are shown first; this lists every loaded unit")
            path: ""

            QsSwitch {
                checked: SystemdService.showAll
                onToggled: {
                    SystemdService.showAll = checked;
                    checked = Qt.binding(() => SystemdService.showAll);
                }
            }
        }
    }

    // ================= FAILED =================
    SettingsGroup {
        title: I18n.tr("Failed")
        visible: !SystemdService.showAll && SystemdService.failedCount > 0

        Repeater {
            model: root.shown

            SettingRow {
                required property var modelData

                label: modelData.unit
                description: modelData.description + " · " + modelData.scope

                leading: Text {
                    text: "󰅚"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.errorColor
                }

                ActionButton {
                    icon: "󰑮"
                    text: I18n.tr("Restart")
                    onClicked: SystemdService.restart(modelData)
                }

                ActionButton {
                    icon: "󰒓"
                    text: I18n.tr("Logs")
                    onClicked: SystemdService.logs(modelData)
                }

                ActionButton {
                    id: menuButton
                    icon: ""
                    onClicked: menu.openAt(menuButton, modelData)
                }

                ContextMenu {
                    id: menu
                    items: [
                        { label: I18n.tr("Start"), icon: "󰐕", action: "start" },
                        { label: I18n.tr("Stop"), icon: "󰓛", action: "stop" },
                        { label: I18n.tr("Restart"), icon: "󰑮", action: "restart" },
                        { label: I18n.tr("Enable at boot"), icon: "󰄬", action: "enable" },
                        { label: I18n.tr("Disable at boot"), icon: "󰅖", action: "disable", danger: true }
                    ]
                    onTriggered: (action, unit) => {
                        if (action === "start")
                            SystemdService.start(unit);
                        else if (action === "stop")
                            SystemdService.stop(unit);
                        else if (action === "restart")
                            SystemdService.restart(unit);
                        else if (action === "enable")
                            SystemdService.enable(unit);
                        else if (action === "disable")
                            SystemdService.disable(unit);
                    }
                }
            }
        }
    }

    // ================= ALL =================
    SettingsGroup {
        title: I18n.tr("Services")
        visible: SystemdService.showAll

        Repeater {
            model: root.shown

            SettingRow {
                required property var modelData

                label: modelData.unit
                description: modelData.description + " · " + modelData.scope + " · " + modelData.active + "/" + modelData.sub
                descriptionColor: modelData.active === "failed" || modelData.sub === "failed" ? Config.errorColor : Config.subtextColor

                leading: Text {
                    text: modelData.active === "failed" || modelData.sub === "failed" ? "󰅚" : "󰄬"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: modelData.active === "failed" || modelData.sub === "failed" ? Config.errorColor : Config.successColor
                }

                ActionButton {
                    icon: "󰑮"
                    text: I18n.tr("Restart")
                    onClicked: SystemdService.restart(modelData)
                }

                ActionButton {
                    icon: "󰒓"
                    text: I18n.tr("Logs")
                    onClicked: SystemdService.logs(modelData)
                }

                ActionButton {
                    id: menuButtonAll
                    icon: ""
                    onClicked: menuAll.openAt(menuButtonAll, modelData)
                }

                ContextMenu {
                    id: menuAll
                    items: [
                        { label: I18n.tr("Start"), icon: "󰐕", action: "start" },
                        { label: I18n.tr("Stop"), icon: "󰓛", action: "stop" },
                        { label: I18n.tr("Restart"), icon: "󰑮", action: "restart" },
                        { label: I18n.tr("Enable at boot"), icon: "󰄬", action: "enable" },
                        { label: I18n.tr("Disable at boot"), icon: "󰅖", action: "disable", danger: true }
                    ]
                    onTriggered: (action, unit) => {
                        if (action === "start")
                            SystemdService.start(unit);
                        else if (action === "stop")
                            SystemdService.stop(unit);
                        else if (action === "restart")
                            SystemdService.restart(unit);
                        else if (action === "enable")
                            SystemdService.enable(unit);
                        else if (action === "disable")
                            SystemdService.disable(unit);
                    }
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: SystemdService.lastError !== ""
        text: SystemdService.lastError
        wrapMode: Text.WordWrap
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.errorColor
    }

    Text {
        Layout.fillWidth: true
        visible: root.shown.length === 0
        horizontalAlignment: Text.AlignHCenter
        text: SystemdService.loading ? I18n.tr("Reading services…") : SystemdService.showAll ? I18n.tr("No service matches") : I18n.tr("No failed service")
        font.family: Config.font
        font.pixelSize: Config.fontSizeNormal
        color: Config.subtextColor
    }
}
