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

    Component.onCompleted: {
        SystemdService.refresh();
        TimerService.refresh();
        BootJournalService.refresh();
        ScheduledResultsService.refresh();
    }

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

    // ================= TIMERS =================
    SettingsGroup {
        title: I18n.tr("Timers")
        visible: TimerService.timers.length > 0

        Repeater {
            model: TimerService.timers.slice(0, 12)

            SettingRow {
                required property var modelData

                label: modelData.unit
                description: modelData.activates + " · " + TimerService.dateText(modelData.next) + " · " + TimerService.leftText(modelData.left) + " · " + modelData.scope

                leading: Text {
                    text: "󰔛"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.accentColor
                }

                ActionButton {
                    id: timerMenuButton
                    icon: ""
                    onClicked: timerMenu.openAt(timerMenuButton, modelData)
                }

                ContextMenu {
                    id: timerMenu
                    items: [
                        { label: I18n.tr("Start"), icon: "󰐕", action: "start" },
                        { label: I18n.tr("Stop"), icon: "󰓛", action: "stop" },
                        { label: I18n.tr("Enable at boot"), icon: "󰄬", action: "enable" },
                        { label: I18n.tr("Disable at boot"), icon: "󰅖", action: "disable", danger: true },
                        { label: I18n.tr("Logs"), icon: "󰒓", action: "logs" }
                    ]
                    onTriggered: (action, timer) => {
                        if (action === "start")
                            TimerService.start(timer);
                        else if (action === "stop")
                            TimerService.stop(timer);
                        else if (action === "enable")
                            TimerService.enable(timer);
                        else if (action === "disable")
                            TimerService.disable(timer);
                        else if (action === "logs")
                            TimerService.logs(timer);
                    }
                }
            }
        }

        SettingRow {
            label: I18n.tr("All timers")
            description: TimerService.loading ? I18n.tr("Reading timers…") : I18n.tr("Next runs for system and user timers")
            path: ""

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: TimerService.refresh()
            }
        }
    }

    // ================= SCHEDULED RESULTS =================
    SettingsGroup {
        title: I18n.tr("Scheduled results")
        visible: ScheduledResultsService.items.length > 0

        Repeater {
            model: ScheduledResultsService.items

            SettingRow {
                required property var modelData

                label: modelData.unit
                description: modelData.result + " · " + modelData.last
                descriptionColor: modelData.result === "success" ? Config.subtextColor : Config.warningColor

                leading: Text {
                    text: modelData.result === "success" ? "󰄬" : "󰅚"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: modelData.result === "success" ? Config.successColor : Config.warningColor
                }
            }
        }

        SettingRow {
            label: I18n.tr("Refresh results")
            description: I18n.tr("Firmware, DNS blocklist, security audit, SMART, scrub and backup")
            path: ""

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: ScheduledResultsService.refresh()
            }
        }
    }

    // ================= BOOT JOURNAL =================
    SettingsGroup {
        title: I18n.tr("Boot journal")
        visible: BootJournalService.count > 0 || BootJournalService.previous > 0

        SettingRow {
            label: I18n.tr("Errors and warnings")
            description: BootJournalService.count + " " + I18n.tr("this boot") + " · " + BootJournalService.previous + " " + I18n.tr("previous boot")

            leading: Text {
                text: BootJournalService.count > 0 ? "󰅚" : "󰄬"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: BootJournalService.count > 0 ? Config.warningColor : Config.successColor
            }

            ActionButton {
                icon: "󰒓"
                text: I18n.tr("Open")
                onClicked: BootJournalService.open()
            }

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Refresh")
                onClicked: BootJournalService.refresh()
            }
        }

        Repeater {
            model: BootJournalService.lines.slice(0, 4)

            Text {
                required property string modelData

                Layout.fillWidth: true
                text: modelData
                elide: Text.ElideRight
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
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
